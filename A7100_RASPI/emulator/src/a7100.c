/* The A7100 around the emulated CPU, see a7100.h. The rules are those of A7100_RASPI/interfaces.md */
#include "a7100.h"
#include <stdio.h>
#include <stdarg.h>
#include <string.h>

#define US 1000                         /* ns */
#define MS 1000000
#define MAX_DEBT (200 * US)             /* time that the CPU may catch up if Linux has held it up */
#define TIMEOUT_MS 10
#define KES_PULSE (1 * US)
#define KEY_TIME (1500 * US)            /* one character of the keyboard at 9600 baud, rounded up */
#define BREAK_TIME (300 * (int64_t)MS)

static void note(struct a7100 *m, const char *format, ...)
{
    char text[160];
    va_list v;
    if (!m->host->log) return;
    va_start(v, format);
    vsnprintf(text, sizeof text, format, v);
    va_end(v);
    m->host->log(m->ctx, text);
}

/* ------------------------------------------------------------------ time
   The CPU is never faster than its clock: clk may not run ahead of the real time. After a real port cycle both begin at the same moment, so a
   delay loop between two ports is never shorter than on a real CPU */
static double ahead(struct a7100 *m, int64_t now) { return m->base + (m->cpu.clk - m->base_clk) * m->period - now; }

static void align(struct a7100 *m, int64_t now) { m->base = now; m->base_clk = m->cpu.clk; }

static void brake(struct a7100 *m)
{
    int64_t now = m->host->now(m->ctx);
    double d = ahead(m, now);
    if (d >= 1) {
        m->waited += (int64_t)d;
        m->host->wait(m->ctx, now + (int64_t)d);
    } else if (d < -MAX_DEBT)
        align(m, now - MAX_DEBT);
}

static void set_clock(struct a7100 *m)
{
    int f = m->set.clock == CLOCK_PROGRAM ? m->fast : m->set.clock == CLOCK_FAST;
    double mhz = f ? m->set.fast : m->set.slow;
    brake(m);
    align(m, m->host->now(m->ctx));
    m->period = 1000 / mhz;
    m->step_clocks = mhz < 1 ? 1 : (int)mhz;                            /* look at the interrupts after about 1 us */
    m->cpu.timeout = (int64_t)(TIMEOUT_MS * 1000 * mhz);
    m->cpu.w_ram = m->cpu.w_rom = f ? m->set.wait_fast : m->set.wait_slow;
}

/* ------------------------------------------------------------------ orders to the FPGA */
static void stop_for_reset(struct a7100 *m) { m->reset = 1; cpu_raise(&m->cpu, CPU_STOP); }

static int begin(struct a7100 *m)       /* 0: no cycle any more, a reset comes */
{
    if (m->reset) return 0;
    brake(m);
    __atomic_thread_fence(__ATOMIC_SEQ_CST);                            /* A3, rule 6: the KES sees everything that the CPU wrote before */
    return 1;
}

static void end(struct a7100 *m, int result)
{
    align(m, m->host->now(m->ctx));
    m->led_halt = 0;
    if (result == LINK_RESET) stop_for_reset(m);
}

static uint16_t real_in(struct a7100 *m, uint16_t p, int word)
{
    uint16_t v = 0;
    if (!begin(m)) return 0;
    int r = m->link->io_read(m->ctx, p, word, &v);
    end(m, r);
    return r == LINK_OK ? v : 0;
}

static void real_out(struct a7100 *m, uint16_t p, uint16_t v, int word)
{
    if (begin(m)) end(m, m->link->io_write(m->ctx, p, word, v));
}

/* ------------------------------------------------------------------ parity error registers of three OPS cards, for ROM V1.1
   A cell keeps the parity mode with which it was written. Reading it in the other mode is an error: register and NMI. The bits are only followed
   while a cell with the wrong mode can exist, otherwise the memory is as fast as without them */
void a7100_slow(struct a7100 *m) { m->cpu.slow = m->par.wrong > 0 || m->par.inv[0] | m->par.inv[1] | m->par.inv[2] || m->dbg.watches; }

static void parity_nmi(struct a7100 *m)
{
    int level = m->ppi.c & 0x80 && m->par.irq[0] | m->par.irq[1] | m->par.irq[2];
    if (level && !m->par.level) cpu_raise(&m->cpu, CPU_NMI);
    m->par.level = level;
}

static int card(uint16_t p) { return p == 0x00 ? 0 : p == 0x02 ? 1 : p == 0x40 ? 2 : -1; }

static uint16_t parity_in(struct a7100 *m, int c)
{
    uint16_t v = 0x0F & ~m->par.err[c];
    m->par.irq[c] = 0;
    parity_nmi(m);
    return v;
}

static void parity_out(struct a7100 *m, int c, uint8_t v)
{
    m->par.inv[c] = ~v & 1;
    m->par.err[c] = m->par.irq[c] = 0;
    parity_nmi(m);
    a7100_slow(m);
}

static void parity_store(struct a7100 *m, uint32_t a)
{
    uint8_t b = 1 << (a & 7), *p = &m->par.bad[a >> 3];
    int inv = m->par.inv[a >> 18];
    if (inv == ((*p & b) != 0)) return;
    *p ^= b;
    m->par.wrong += inv ? 1 : -1;
}

static int parity_differs(struct a7100 *m, uint32_t a) { return (m->par.bad[a >> 3] >> (a & 7) & 1) != m->par.inv[a >> 18]; }

static uint16_t slow_read(void *ctx, uint32_t a, int word)
{
    struct a7100 *m = ctx;
    struct cpu *c = &m->cpu;
    if (a < CPU_ROM && a >= c->ram_top) { c->clk += c->timeout; return 0; }
    if (a < CPU_ROM && m->set.parity) {
        int k = a >> 18, wrong = parity_differs(m, a) << (a & 1);
        if (word) wrong |= parity_differs(m, a + 1) << 1;
        if (wrong && !m->par.irq[k]) {
            m->par.err[k] = (a >> 17 & 1) << 2 | wrong;
            m->par.irq[k] = 1;
            parity_nmi(m);
        }
    }
    return c->mem[a] | (word ? c->mem[a + 1] << 8 : 0);
}

static void slow_write(void *ctx, uint32_t a, uint16_t v, int word)
{
    struct a7100 *m = ctx;
    struct cpu *c = &m->cpu;
    for (int i = 0; i < m->dbg.watches; i++)
        if (a + word >= m->dbg.watch[i].a && a < m->dbg.watch[i].a + m->dbg.watch[i].n) { m->dbg.hit = 1; cpu_raise(c, CPU_DEBUG); }
    if (a >= CPU_ROM) return;
    if (a >= c->ram_top) { c->clk += c->timeout; return; }
    c->mem[a] = v;
    if (word) c->mem[a + 1] = v >> 8;
    if (m->set.parity) {
        parity_store(m, a);
        if (word) parity_store(m, a + 1);
        if (!m->par.wrong) a7100_slow(m);
    }
}

/* ------------------------------------------------------------------ PIC: copy of its registers, and keys as additional interrupts
   The real PIC does not know about a key in service. So that it does not interrupt with the same or a lower priority, these levels are masked there
   until the EOI. The program always sees its own mask */
enum { KEY_LEVEL = 6, BREAK_LEVEL = 1 };

static uint8_t lower(uint8_t service) { return service ? (uint8_t)-(service & -service) : 0; }          /* levels from the highest one in service on */
static uint8_t extra_mask(struct a7100 *m) { return lower(m->in.service); }

static void pic_mask(struct a7100 *m, uint8_t before)
{
    if (extra_mask(m) != before) real_out(m, 0xC2, m->pic.mask | extra_mask(m), 0);
}

static void pic_out(struct a7100 *m, int a, uint8_t v)
{
    if (!a && v & 0x10) {               /* ICW1 */
        m->pic.mask = m->pic.isr = m->pic.read_isr = m->pic.icw3 = m->pic.icw4 = m->in.service = 0;
        m->pic.init = 0x10 | (v & 1 ? 2 : 0) | (v & 2 ? 0 : 4);
    } else if (!a && v & 8) {           /* OCW3 */
        if (v & 2) m->pic.read_isr = v & 1;
    } else if (!a) {                    /* OCW2 */
        if (v & 0x20) {
            uint8_t all = m->pic.isr | m->in.service, done = v & 0x40 ? 1 << (v & 7) : all & -all, before = extra_mask(m);
            if (m->in.service & done && !(m->pic.isr & done)) {         /* belongs to a key: the PIC does not see it */
                m->in.service &= ~done;
                pic_mask(m, before);
                return;
            }
            m->pic.isr &= ~done;
        }
    } else if (m->pic.init & 0x10) { m->pic.icw2 = v & 0xF8; m->pic.init &= 6; }
    else if (m->pic.init & 4) { m->pic.icw3 = v; m->pic.init &= 2; }
    else if (m->pic.init) { m->pic.icw4 = v; m->pic.init = 0; }
    else { m->pic.mask = v; v |= extra_mask(m); }
    real_out(m, a ? 0xC2 : 0xC0, v, 0);
}

static uint16_t pic_in(struct a7100 *m, int a, int word)
{
    uint16_t v = real_in(m, a ? 0xC2 : 0xC0, word);
    if (a) return (v & 0xFF00) | (m->in.service ? m->pic.mask : v & 0xFF);
    if (m->pic.read_isr) return v | m->in.service;
    return v | m->in.request << KEY_LEVEL | m->in.brk_request << BREAK_LEVEL;
}

static int may_interrupt(struct a7100 *m, int level)
{
    return !(m->pic.mask >> level & 1) && !((m->pic.isr | m->in.service) & ((2 << level) - 1));
}

static int key_request(struct a7100 *m) /* level, or -1 */
{
    if (m->in.brk_request && may_interrupt(m, BREAK_LEVEL)) return BREAK_LEVEL;
    if (m->in.request && may_interrupt(m, KEY_LEVEL)) return KEY_LEVEL;
    return -1;
}

static int intack(void *ctx)
{
    struct a7100 *m = ctx;
    uint8_t v = 0;
    if (m->link->levels(m->ctx) & LINK_INTR && begin(m)) {
        int r = m->link->intack(m->ctx, &v);
        end(m, r);
        if (r == LINK_OK) {             /* another vector than that of the PIC: a slave at IR3 */
            if (!(m->pic.icw4 & 2)) m->pic.isr |= (v & 0xF8) == m->pic.icw2 ? 1 << (v & 7) : 8;
            return v;
        }
    }
    int n = key_request(m);
    if (n < 0) return -1;
    if (n == KEY_LEVEL) m->in.request = 0; else m->in.brk_request = 0;
    if (!(m->pic.icw4 & 2)) {
        uint8_t before = extra_mask(m);
        m->in.service |= 1 << n;
        pic_mask(m, before);
    }
    return m->pic.icw2 | n;
}

/* ------------------------------------------------------------------ USART of the keyboard */
static void keys(struct a7100 *m, int64_t now)
{
    int on = (m->usart.cmd & 0x24) == 4;                                /* receiver on, not in the test loop */
    if (m->in.brk) {
        if (now >= m->in.brk_end) m->in.brk = m->in.brk_request = 0;
    } else if (on && m->break_get != m->break_put) {
        m->break_get++;
        m->in.brk = m->in.brk_request = 1;
        m->in.brk_end = now + BREAK_TIME;
    }
    if (m->in.ready || m->key_get == m->key_put || !on || now < m->in.next) return;
    if (real_in(m, 0xDA, 0) & 2) { m->in.next = now + KEY_TIME; return; }       /* a real character waits */
    m->in.data = m->key[m->key_get++ % sizeof m->key];
    m->in.ready = m->in.request = 1;
}

static uint16_t usart_in(struct a7100 *m, int control, int word)
{
    if (control) return real_in(m, 0xDA, word) | m->in.ready << 1 | m->in.brk << 6;
    if (!m->in.ready || (!(m->in.service >> KEY_LEVEL & 1) && real_in(m, 0xDA, 0) & 2)) return real_in(m, 0xD8, word);  /* a real character came in between */
    m->in.ready = m->in.request = 0;
    m->in.next = m->host->now(m->ctx) + KEY_TIME;
    return m->in.data | (word ? 0xFF00 : 0);
}

static void usart_out(struct a7100 *m, int control, uint8_t v)
{
    if (control) {
        if (!m->usart.phase) { m->usart.phase = 1; m->usart.sync = v & 3 ? 0 : v & 0x80 ? 1 : 2; }
        else if (m->usart.sync) m->usart.sync--;
        else {
            m->usart.cmd = v;
            if (v & 0x40) m->usart.phase = m->usart.cmd = 0;
        }
    }
    real_out(m, control ? 0xDA : 0xD8, v, 0);
}

/* ------------------------------------------------------------------ PPI */
static void port_a(struct a7100 *m)     /* port A as output: clock switch and soft reset */
{
    if (m->ppi.mode & 0x10) return;
    if (m->ppi.a & 0x20) {
        note(m, "soft reset (PA5)");
        m->link->init(m->ctx);
        stop_for_reset(m);
        return;
    }
    int f = !(m->ppi.a & 0x10);
    if (f != m->fast) { m->fast = f; set_clock(m); }
}

static void switch_off(struct a7100 *m)
{
    if (m->off) return;
    note(m, "power off: closing the images");
    m->off = !m->host->power_off || m->host->power_off(m->ctx) ? 2 : 1;
}

static void ppi_out(struct a7100 *m, int p, uint8_t v)
{
    switch (p) {
    case 0: m->ppi.a = v; port_a(m); return;                            /* never reaches the chip */
    case 1: real_out(m, 0xCA, v, 0); return;
    case 2:
        real_out(m, 0xCC, v & ~0x20, 0);
        m->ppi.c = v & ~0x20;
        if (v & 0x20) switch_off(m);
        break;
    default:
        if (v & 0x80) {
            m->ppi.mode = v;
            m->ppi.a = m->ppi.c = 0;
            real_out(m, 0xCE, v | 0x10, 0);
            port_a(m);
        } else if ((v & 0x0F) == 0x0B) switch_off(m);
        else {
            uint8_t b = 1 << (v >> 1 & 7);
            m->ppi.c = v & 1 ? m->ppi.c | b : m->ppi.c & ~b;
            real_out(m, 0xCE, v, 0);
        }
    }
    parity_nmi(m);
}

static uint16_t ppi_in(struct a7100 *m, int p, int word)
{
    uint16_t v;
    switch (p) {
    case 0:
        if (!(m->ppi.mode & 0x10)) return m->ppi.a | (word ? 0xFF00 : 0);
        v = real_in(m, 0xC8, word);
        return (v & ~0x30) | (m->set.clock == CLOCK_SLOW || (m->set.clock == CLOCK_PROGRAM && !m->fast) ? 0x10 : 0);
    case 2: v = real_in(m, 0xCC, word); return m->off ? v | 0x20 : v;
    default: return real_in(m, 0xC8 + 2 * p, word);
    }
}

/* ------------------------------------------------------------------ own functions, E130 to E13F */
static uint8_t own_in(struct a7100 *m, uint16_t p)
{
    static const uint8_t shift[] = { 16, 24, 0, 8 };                    /* a long of MUTOS */
    switch (p) {
    case 0xE130: return 0xA7;
    case 0xE132: return 0x5A;
    case 0xE134: return 0x01;
    case 0xE136: return m->time >> shift[m->time_n++ & 3];
    case 0xE138: return m->status & 7;
    default: return 0xFF;
    }
}

static void own_out(struct a7100 *m, uint16_t p)
{
    if (p == 0xE136) { m->time = m->host->seconds ? m->host->seconds(m->ctx) : 0; m->time_n = 0; }
}

/* ------------------------------------------------------------------ all ports */
static uint16_t port_in(void *ctx, uint16_t p, int word)
{
    struct a7100 *m = ctx;
    if (p >> 12 == 0xE) {
        uint16_t high = word ? 0xFF00 : 0;
        if ((p & 0xFFF0) == 0xE130) return own_in(m, p) | high;
        if (p < 0xE010 || p >= 0xE030 || p & 1 || !m->host->ide_in) return 0xFF | high;
        if (p == 0xE010) return m->host->ide_in(m->ctx, p, word);
        return (m->host->ide_in(m->ctx, p, 0) & 0xFF) | high;
    }
    if (p >= 0xC0 && p < 0xE0) {
        if (p & 1) return 0xFF;
        int n = p >> 1 & 3;
        switch (p >> 3 & 3) {
        case 0: if (n < 2) return pic_in(m, n, word); break;
        case 1: return ppi_in(m, n, word);
        case 3: if (n < 2) return usart_in(m, n, word);
        }
        return real_in(m, p, word);
    }
    if (m->set.parity && card(p) >= 0) return parity_in(m, card(p));
    return real_in(m, p, word);
}

static void port_out(void *ctx, uint16_t p, uint16_t v, int word)
{
    struct a7100 *m = ctx;
    if (p >> 12 == 0xE) {
        if ((p & 0xFFF0) == 0xE130) own_out(m, p);
        else if (p >= 0xE010 && p < 0xE030 && !(p & 1) && m->host->ide_out) m->host->ide_out(m->ctx, p, v, word && p == 0xE010);
        return;
    }
    if (p >= 0xC0 && p < 0xE0) {
        if (p & 1) return;
        int n = p >> 1 & 3;
        switch (p >> 3 & 3) {
        case 0: if (n < 2) { pic_out(m, n, v); return; } break;
        case 1: ppi_out(m, n, v); return;
        case 3: if (n < 2) { usart_out(m, n, v); return; }
        }
        real_out(m, p, v, word);
        return;
    }
    if (m->set.parity && card(p) >= 0) { parity_out(m, card(p), v); return; }
    if (p == 0x100 || p == 0x101) {     /* the KES needs its reset for at least 1 us */
        if ((v & 0xFF) == 2) m->kes_reset = -1;
        else if (!(v & 0xFF) && m->kes_reset >= 0 && m->host->now(m->ctx) < m->kes_reset + KES_PULSE) m->host->wait(m->ctx, m->kes_reset + KES_PULSE);
        real_out(m, p, v, word);
        m->kes_reset = (v & 0xFF) == 2 ? m->host->now(m->ctx) : -1;
        return;
    }
    real_out(m, p, v, word);
    if (p == 0x202 && m->host->console) m->host->console(m->ctx, v);
}

/* ------------------------------------------------------------------ between the instructions */
int a7100_reset_due(struct a7100 *m)
{
    if (!m->quit && !(m->link->levels(m->ctx) & (LINK_RESET_ON | LINK_RESET_SEEN))) return 0;
    stop_for_reset(m);
    return 1;
}

void a7100_resume(struct a7100 *m) { align(m, m->host->now(m->ctx)); }

static void poll(void *ctx)
{
    struct a7100 *m = ctx;
    struct cpu *c = &m->cpu;
    m->alive++;
    if (c->halted) {                    /* its clock goes on */
        m->host->idle(m->ctx);
        int64_t now = m->host->now(m->ctx);
        double d = ahead(m, now);
        if (d < 0) c->clk += (int64_t)(-d / m->period);
    } else
        brake(m);
    if (a7100_reset_due(m)) return;
    unsigned l = m->link->levels(m->ctx);
    if (m->off == 2) {                  /* the very last access */
        m->off = 3;
        real_out(m, 0xCE, 0x0B, 0);
        note(m, "power off");
    }
    keys(m, m->host->now(m->ctx));
    if (l & LINK_NMI) { m->link->clear(m->ctx, LINK_NMI); cpu_raise(c, CPU_NMI); }
    if (l & LINK_INTR || key_request(m) >= 0) cpu_raise(c, CPU_INTR); else cpu_clear(c, CPU_INTR);
    if (m->led_halt && !c->halted && begin(m)) {                        /* RUN becomes green with a fetch, if no cycle came by itself */
        uint16_t v;
        end(m, m->link->mem_read(m->ctx, 0xFFFF0, 1, &v));
    }
    debug_poll(m);
    c->limit = c->clk + m->step_clocks;
}

static void halt(void *ctx, int on)
{
    struct a7100 *m = ctx;
    if (!on || !begin(m)) return;
    m->link->halt(m->ctx);
    m->led_halt = 1;
}

static void undefined(void *ctx, int op)
{
    struct a7100 *m = ctx;
    note(m, "instruction %04X before %04X:%04X is not emulated", op, m->cpu.s[CS], m->cpu.ip);
}

static void instruction(void *ctx) { debug_instruction(ctx); }

static const struct cpu_bus bus = { port_in, port_out, intack, poll, halt, undefined, instruction, slow_read, slow_write };

/* ------------------------------------------------------------------ reset and run */
static void restart(struct a7100 *m)
{
    struct cpu *c = &m->cpu;
    while (m->link->levels(m->ctx) & LINK_RESET_ON && !m->quit) { m->alive++; m->host->idle(m->ctx); }
    m->link->clear(m->ctx, LINK_RESET_SEEN | LINK_NMI);
    m->reset = 0;
    m->set = m->wanted;
    memset(&m->pic, 0, sizeof m->pic);
    memset(&m->usart, 0, sizeof m->usart);
    memset(&m->in, 0, sizeof m->in);
    memset(&m->par, 0, sizeof m->par);
    m->key_get = m->key_put;
    m->break_get = m->break_put;
    m->ppi.mode = 0x9B;
    m->ppi.a = m->ppi.c = 0;
    m->kes_reset = -1;
    m->led_halt = 0;
    m->fast = 0;
    c->type = m->set.cpu;
    cpu_set_ram(c, m->set.ram * 1024);
    a7100_slow(m);
    align(m, m->host->now(m->ctx));
    set_clock(m);
    if (m->set.rom == ROM_EPROM)
        for (uint32_t a = CPU_ROM; a < 0x100000; a += 2) {
            uint16_t v = 0xFFFF;
            if (m->link->mem_read(m->ctx, a, 1, &v) == LINK_RESET) break;
            c->mem[a] = v;
            c->mem[a + 1] = v >> 8;
        }
    else
        memcpy(c->mem + CPU_ROM, m->set.rom_file, 0x100000 - CPU_ROM);
    if (m->host->ide_reset) m->host->ide_reset(m->ctx);
    cpu_clear(c, CPU_STOP | CPU_INTR);
    cpu_reset(c);
    align(m, m->host->now(m->ctx));
    debug_update(m);
}

void a7100_init(struct a7100 *m, uint8_t *mem, const struct settings *s, const struct link *l, const struct host *h, void *ctx)
{
    memset(m, 0, sizeof *m);
    m->set = m->wanted = *s;
    m->link = l;
    m->host = h;
    m->ctx = ctx;
    m->period = 1000 / s->slow;
    cpu_init(&m->cpu, s->cpu, mem, &bus, m);
    m->base = h->now(ctx);
}

void a7100_run(struct a7100 *m)
{
    m->reset = 1;
    while (!m->quit) {
        if (m->reset) restart(m);
        if (m->link->levels(m->ctx) & (LINK_RESET_ON | LINK_RESET_SEEN)) { m->reset = 1; continue; }
        cpu_run(&m->cpu);
        if (!m->reset) cpu_clear(&m->cpu, CPU_STOP);
    }
}

/* ------------------------------------------------------------------ for other threads */
int a7100_key(struct a7100 *m, uint8_t c)
{
    if (m->key_put - m->key_get >= sizeof m->key) return 0;
    m->key[m->key_put % sizeof m->key] = c;
    __atomic_thread_fence(__ATOMIC_RELEASE);
    m->key_put++;
    return 1;
}

void a7100_break(struct a7100 *m) { m->break_put++; }
void a7100_power_off_ready(struct a7100 *m) { if (m->off == 1) m->off = 2; }

/* The KES gets an answer at every address: above the end of the RAM FF, writes are lost */
static uint8_t kes_byte(struct a7100 *m, uint32_t a)
{
    a &= 0xFFFFF;
    return a >= m->cpu.ram_top && a < CPU_ROM ? 0xFF : __atomic_load_n(m->cpu.mem + a, __ATOMIC_RELAXED);
}

uint16_t a7100_kes_read(struct a7100 *m, uint32_t a)
{
    a &= 0xFFFFF;
    if (!(a & 1) && a < m->cpu.ram_top) return __atomic_load_n((uint16_t *)(m->cpu.mem + a), __ATOMIC_ACQUIRE);
    return kes_byte(m, a) | kes_byte(m, a + 1) << 8;
}

void a7100_kes_write(struct a7100 *m, uint32_t a, uint16_t v, int word)
{
    a &= 0xFFFFF;
    if (a + word >= m->cpu.ram_top) {
        if (m->ram_log++ < 10) note(m, "the KES writes to %05X, above the end of the RAM", a);
        return;
    }
    if (word && !(a & 1)) __atomic_store_n((uint16_t *)(m->cpu.mem + a), v, __ATOMIC_RELEASE);
    else {
        __atomic_store_n(m->cpu.mem + a, (uint8_t)v, __ATOMIC_RELEASE);
        if (word) __atomic_store_n(m->cpu.mem + a + 1, (uint8_t)(v >> 8), __ATOMIC_RELEASE);
    }
    if (m->set.parity && m->cpu.slow) { parity_store(m, a); if (word) parity_store(m, a + 1); }
}

/* ------------------------------------------------------------------ ROM V1.1 */
int a7100_is_v11(const uint8_t *rom)
{
    uint32_t crc = ~0u;
    for (int i = 0; i < 32768; i++) {
        crc ^= rom[i];
        for (int k = 0; k < 8; k++) crc = crc >> 1 ^ (crc & 1 ? 0xEDB88320 : 0);
    }
    return ~crc == V11_CRC;
}

void a7100_v11(struct settings *s)
{
    s->cpu = CPU_8086;
    s->slow = 4.9152;
    s->clock = CLOCK_SLOW;
    s->ram = 768;
    s->parity = 1;
}
