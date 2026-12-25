/* emu.c - fast simulation of an A7100 with the modified CPU card A7100_V30IDE

   Runs a ROM image and programs from floppy images in a fraction of the real time. The gates of the board are not simulated
   here (that is original/sim), only what a program sees: registers of the chips, times, interrupts.

   CPU: NEC V30 or Intel 8086, one instruction after the other, with clock counts, prefetch queue and wait states.
   V30 clocks: data sheet of the uPD70116, words at even addresses; jumps adjusted to measurements on the machine, see jump().
   8086: rough values, LOOP as the timer test of the ACT expects it.
   Wait states: results of run_mem.py and run_local.py (this folder).
   Other parts: PPI with the clock switch of the piggyback board, PIT, PIC, USART with keyboard K7637 or K7672, terminal card
   KGS, disk controller KES with floppy images, IDE interface with two devices, SRAM card with 992 KByte or memory cards OPS
   with parity, dual port memory ZPS, serial and parallel interface card ASP, test plugs. Cards can be missing or have faults.

   Times are counted in picoseconds, because the clock of the CPU changes while the timers go on.
   Usage: see usage() at the end. Build: cc -O2 -o build/emu emu.c */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef uint8_t u8;
typedef uint16_t u16;
typedef uint32_t u32;
typedef int64_t i64;

#define MS 1000000000LL                 /* picoseconds */
#define US 1000000LL
#define NEVER INT64_MAX

/* ------------------------------------------------------------------ options */
static struct {
    int v30, ide, quiet, kes_log, io_log, idle_stop, busy_ff, kes_forget;
    double slow, fast;                  /* clocks in MHz */
    double seconds;                     /* limit */
    double pit_noise, pit_bit_p;            /* see --pit-noise, --pit-bit */
    double kes_start, kes_first, kes_busy, kes_int, kes_op, kes_sector, kes_poll;   /* ms, see usage() */
    double kes_pulse;                   /* shortest reset pulse in ns */
    double ide_ready[2], kgs_start;
    int rom_waits, ram_waits;           /* wait states, ram_waits < 0: as on the card, depending on the clock */
    int rom_slow, ram_slow;             /* faults: every n-th read of the EPROM or RAM at the fast clock is wrong */
    int ops, per[4];                    /* number of OPS cards, 0 = SRAM card; PER of each card: 0 to 3 = port 00, 02, 40, 42 */
    int kes_bad;                        /* fault: the diagnostic function of the KES reports an error */
    int bad_parity;                     /* fault: this OPS (from 1 on) does not report parity errors */
    long ram_fault, ide_bad;            /* faults: bit 0 of this RAM address is always 1; this sector cannot be read */
    int ram_line, fast_only;            /* fault: address line of the RAM that is always 0; both RAM faults only with the fast clock */
    int zps, asp, plugs;                /* ZPS and ASP fitted; test plugs at the printer connector of the ZVE and at the ASP */
    int bad_asp;                        /* fault: 1 to 4 = channel of the CTC, 5 and 6 = channel of the SIO, 7 = PIO */
    int kes, kgs, pit_dead, pit_lost[3], pit_slip, pit_slip_at, pit_bit[2], irq_dead, keyboard, tx_irq;     /* cards fitted; counter that does not run; broken interrupt line; see usage() */
    int fd_bad, fd_bad_cyl;             /* fault: this drive cannot read from this cylinder on */
    i64 break_at;                       /* time when the BREAK key is pressed */
    int tone_log, restart;
    const char *keys, *dump;
} opt = {                               /* kes_start, kes_first, kes_busy, ide_ready: as measured on the machine of Jens, 2026-12-23 */
    .v30 = 1, .ide = 1, .idle_stop = 12, .slow = 3.6864, .fast = 15, .seconds = 120,
    .kes_start = 0.62, .kes_first = 0.48, .kes_busy = 0.017, .kes_int = 0.045, .kes_op = 0.6, .kes_sector = 1.2, .kes_poll = 0.3, .kes_pulse = 800,
    .ide_ready = { 1.5, 1.5 }, .kgs_start = 9000, .rom_waits = 1, .ram_waits = -1,
    .per = { 0, 1, 2, 3 }, .ram_fault = -1, .ide_bad = -1, .kes = 1, .kgs = 1, .pit_dead = -1, .pit_lost = { -1 }, .pit_slip = -1, .pit_bit = { -1 }, .irq_dead = -1, .fd_bad = -1, .break_at = NEVER, .keys = "",
};

/* ------------------------------------------------------------------ CPU state */
static u8 mem[0x100000];
static u32 ram_top = 0xF8000;           /* EPROM from here on */
static union { u16 w[8]; u8 b[16]; } r; /* AX CX DX BX SP BP SI DI (little-endian host) */
static u16 s[4], ip;                    /* ES CS SS DS */
static int cf, pf, af, zf, sf, tf, iflag, df, of;
static int shadow, halted, stopped;
static const char *why = "";
static i64 insns;

enum { AX, CX, DX, BX, SP, BP, SI, DI };
enum { ES, CS, SS, DS };
#define B(n) r.b[((n) & 3) * 2 + ((n) >> 2 & 1)]
#define W(n) r.w[n]
#define AL r.b[0]
#define AH r.b[1]
#define CL r.b[2]

/* ------------------------------------------------------------------ time */
static i64 clk, base_clk;               /* CPU clocks */
static i64 base_ps, next_ev;
static double period;                   /* of the CPU clock in ps */
static int fast;

static i64 now(void) { return base_ps + (i64)((clk - base_clk) * period); }

static void set_clock(int f)
{
    if (f == fast)
        return;
    base_ps = now();
    base_clk = clk;
    fast = f;
    period = 1e6 / (f ? opt.fast : opt.slow);
}

static void skip_to(i64 ps)             /* CPU waits until this time */
{
    if (ps > now())
        clk = base_clk + (i64)((ps - base_ps) / period) + 1;
}

static void event_at(i64 ps) { if (ps < next_ev) next_ev = ps; }

static void stop(const char *reason) { stopped = 1; why = reason; }

/* ------------------------------------------------------------------ bus */
static u8 in8(u16 p);
static void out8(u16 p, u8 v);
static u16 ide_data(int write, u16 v);

static i64 q[6], room, busfree;         /* prefetch queue: time when each byte arrived */
static int qh, qn, mc;                  /* mc: data cycles of this instruction, as in the clock tables */
static i64 opcode;                      /* time when the CPU took the first byte of the instruction */
static u16 qip;
static unsigned toggle, reads_rom, reads_ram;

static int waits(u32 a)
{
    if (a >= ram_top)
        return opt.rom_waits;
    if (opt.ram_waits >= 0)
        return opt.ram_waits;
    double f = fast ? opt.fast : opt.slow;
    if (opt.zps && a < 0x20000)         /* local bus */
        return f < 5 ? 1 : 6;
    if (opt.ops)                        /* 466 to 490 ns */
        return f < 5 ? 3 : 10;
    return f < 5 ? 1 : f < 12.5 ? 2 : f < 14 ? 3 : 3 + (toggle++ & 1);
}

static void fetch(i64 at)
{
    u32 a = ((s[CS] << 4) + qip) & 0xFFFFF;
    i64 t = busfree > at ? busfree : at;
    busfree = t += 4 + waits(a);
    for (int n = qip & 1 ? 1 : 2; n; n--, qn++, qip++)
        q[(qh + qn) % 6] = t;
}

static void prefetch(void) { while (qn <= 4 && busfree < clk && room < clk) fetch(room); }

/* OPS cards. A cell keeps the parity mode with which it was written; reading it in the other mode sets the parity error
   register (PER) of the card and requests an NMI until the PER is read or written (manual of the OPS K3571, sections 2.2.4, 3.7) */
static struct { u8 inv[4], err[4], irq[4]; } ops;
/* ZPS: 00000 to 1FFFF, the OPS cards follow. Its control byte is a cell of the memory, 00400: bit 0 even parity, 1 and 2 errors to
   port A of the PPI, 3 NMI. It always reads words. The error is kept until bits 1 to 3 are 0 */
static struct { u8 ctl, err; } zps;
static u8 parity[0x100000];
static int nmi, nmi_level, nmi_off = 1; /* request stored in the CPU, level of its input, PC7 = 0 */
static int plain = 1;                   /* SRAM card without faults */

static int ops_card(u32 a) { return a < 0x20000 && opt.zps ? -1 : (int)((a - (opt.zps ? 0x20000 : 0)) >> 18); }

static void nmi_line(void)
{
    int level = !nmi_off && ((zps.ctl & 8 && zps.err) | ops.irq[0] | ops.irq[1] | ops.irq[2] | ops.irq[3]);
    if (level && !nmi_level)
        nmi = 1;
    nmi_level = level;
}

static u32 ram_cell(u32 a)              /* address that the RAM sees */
{
    return opt.ram_line && (fast || !opt.fast_only) ? a & ~(1u << opt.ram_line) : a;
}

static int ram_there(u32 a) { return !opt.ops || a < ((u32)opt.ops << 18) + (opt.zps ? 0x20000 : 0); }

static void ram_parity(u32 a, int word) /* one bus cycle */
{
    if (!opt.ops)
        return;
    int c = ops_card(a);
    if (c < 0) {
        a &= ~1u;
        if (zps.ctl & 14) zps.err |= (parity[a] != (zps.ctl & 1)) | (parity[a + 1] != (zps.ctl & 1)) << 1;
        nmi_line();
        return;
    }
    int wrong = parity[a] != ops.inv[c];
    if (a & 1)
        wrong <<= 1;
    else if (word && parity[a | 1] != ops.inv[c])
        wrong |= 2;
    if (wrong && !ops.irq[c] && c + 1 != opt.bad_parity) {
        ops.err[c] = (a >> 17 & 1) << 2 | wrong;
        ops.irq[c] = 1;
        nmi_line();
    }
}

static u16 ram_read(u32 a, int word)    /* one bus cycle, address below ram_top */
{
    a = ram_cell(a);
    if (!ram_there(a)) {
        skip_to(now() + 10 * MS);       /* bus time-out */
        return 0xFFFF;
    }
    ram_parity(a, word);
    u16 v = mem[a] | (word ? mem[a | 1] << 8 : 0);
    if (opt.ram_fault >= 0 && (fast || !opt.fast_only)) {
        if (a == (u32)opt.ram_fault) v |= 1;
        if (word && (a | 1) == (u32)opt.ram_fault) v |= 0x100;
    }
    return v;
}

static void ram_write(u32 a, u16 v, int word)
{
    a = ram_cell(a);
    if (!ram_there(a)) {
        skip_to(now() + 10 * MS);
        return;
    }
    mem[a] = v;
    if (word) mem[a | 1] = v >> 8;
    if (opt.ops) {
        int c = ops_card(a);
        parity[a] = c < 0 ? zps.ctl & 1 : ops.inv[c];
        if (word) parity[a | 1] = parity[a];
        if (c < 0 && a == 0x400) {
            zps.ctl = v & 15;
            if (!(v & 14)) zps.err = 0;
            nmi_line();
        }
    }
}

static void dma_write(u32 a, u8 v)      /* the KES writes bytes */
{
    a &= 0xFFFFF;
    if (a < ram_top && ram_there(a))
        ram_write(a, v, 0);
}

static u8 bad(u32 a, u8 v)              /* fault: wrong data at the fast clock */
{
    if (fast && a >= ram_top && opt.rom_slow && ++reads_rom % opt.rom_slow == 0)
        return v ^ 0x10;
    if (fast && a >= 0x10000 && a < ram_top && opt.ram_slow && ++reads_ram % opt.ram_slow == 0)
        return v ^ 0x01;
    return v;
}

static u8 code(void)
{
    prefetch();
    if (!qn)
        fetch(clk);
    if (q[qh] > clk)
        clk = q[qh];
    qh = (qh + 1) % 6;
    if (--qn == 4)
        room = clk;
    return mem[((s[CS] << 4) + ip++) & 0xFFFFF];
}

static u16 code16(void) { u16 v = code(); return v | code() << 8; }

static void flush(void) { qn = 0; qip = ip; room = clk; }

static void cycle(int w)
{
    prefetch();
    if (busfree > clk)
        clk = busfree;
    busfree = clk += 4 + w;
}

static u8 rd8(u16 seg, u16 off)
{
    u32 a = ((seg << 4) + off) & 0xFFFFF;
    cycle(waits(a));
    mc++;
    return bad(a, plain || a >= ram_top ? mem[a] : ram_read(a, 0));
}

static u16 rd16(u16 seg, u16 off)
{
    u32 a = ((seg << 4) + off) & 0xFFFFF, b = ((seg << 4) + (u16)(off + 1)) & 0xFFFFF;
    cycle(waits(a));
    if (a & 1)
        cycle(waits(b));
    mc++;
    if (!plain && a < ram_top) {
        u16 v = ram_read(a, !(a & 1));
        if (a & 1) v = (v & 0xFF) | (b < ram_top ? ram_read(b, 0) : mem[b]) << 8;
        return bad(a, v) | (v & 0xFF00);
    }
    return bad(a, mem[a]) | mem[b] << 8;
}

static void wr8(u16 seg, u16 off, u8 v)
{
    u32 a = ((seg << 4) + off) & 0xFFFFF;
    cycle(waits(a));
    mc++;
    if (a >= ram_top)
        return;
    if (plain) mem[a] = v; else ram_write(a, v, 0);
}

static void wr16(u16 seg, u16 off, u16 v)
{
    u32 a = ((seg << 4) + off) & 0xFFFFF, b = ((seg << 4) + (u16)(off + 1)) & 0xFFFFF;
    cycle(waits(a));
    if (a & 1)
        cycle(waits(b));
    mc++;
    if (!plain && !(a & 1) && a < ram_top) { ram_write(a, v, 1); return; }
    if (a < ram_top) { if (plain) mem[a] = v; else ram_write(a, v, 0); }
    if (b < ram_top) { if (plain) mem[b] = v >> 8; else ram_write(b, v >> 8, 0); }
}

static void push(u16 v) { W(SP) -= 2; wr16(s[SS], W(SP), v); }
static u16 pop(void) { u16 v = rd16(s[SS], W(SP)); W(SP) += 2; return v; }

/* ------------------------------------------------------------------ flags and arithmetic */
static u16 get_flags(void)
{
    return cf | 2 | pf << 2 | af << 4 | zf << 6 | sf << 7 | tf << 8 | iflag << 9 | df << 10 | of << 11 | 0xF000;
}

static void set_flags(u16 f)
{
    cf = f & 1; pf = f >> 2 & 1; af = f >> 4 & 1; zf = f >> 6 & 1; sf = f >> 7 & 1;
    tf = f >> 8 & 1; iflag = f >> 9 & 1; df = f >> 10 & 1; of = f >> 11 & 1;
}

static u32 szp(u32 v, int w)
{
    v &= w ? 0xFFFF : 0xFF;
    zf = !v;
    sf = v >> (w ? 15 : 7) & 1;
    pf = !(__builtin_popcount(v & 0xFF) & 1);
    return v;
}

static u32 alu(int op, u32 a, u32 b, int w)
{
    u32 h = w ? 0x8000 : 0x80, m = w ? 0xFFFF : 0xFF, c = 0, v;
    switch (op) {
    case 1: v = a | b; goto logic;
    case 4: v = a & b; goto logic;
    case 6: v = a ^ b;
    logic:
        cf = of = af = 0;
        return szp(v, w);
    case 2: c = cf;                     /* fall through */
    case 0:
        v = a + b + c;
        cf = v > m;
        of = ((a ^ v) & (b ^ v) & h) != 0;
        break;
    case 3: c = cf;                     /* fall through */
    default:
        v = a - b - c;
        cf = a < b + c;
        of = ((a ^ b) & (a ^ v) & h) != 0;
    }
    af = (a ^ b ^ v) >> 4 & 1;
    return szp(v, w);
}

static u32 shift(int op, u32 v, int n, int w)
{
    u32 h = w ? 0x8000 : 0x80, m = w ? 0xFFFF : 0xFF, old = v, c;
    if (!n)
        return v;
    for (; n; n--) {
        old = v;
        switch (op) {
        case 0: cf = (v & h) != 0; v = v << 1 | cf; break;
        case 1: cf = v & 1; v = v >> 1 | (cf ? h : 0); break;
        case 2: c = cf; cf = (v & h) != 0; v = v << 1 | c; break;
        case 3: c = cf; cf = v & 1; v = v >> 1 | (c ? h : 0); break;
        case 5: cf = v & 1; v >>= 1; break;
        case 7: cf = v & 1; v = v >> 1 | (v & h); break;
        default: cf = (v & h) != 0; v <<= 1;
        }
        v &= m;
    }
    of = op == 0 || op == 2 || op == 4 || op == 6 ? ((v & h) != 0) ^ cf : op == 7 ? 0 : ((v ^ old) & h) != 0;
    if (op == 1 || op == 3)
        of = ((v ^ v << 1) & h) != 0;
    if (op >= 4)
        szp(v, w);
    return v;
}

/* ------------------------------------------------------------------ operands */
static int mod, reg, rm, seg_over;
static u16 eseg, eoff;

static void modrm(void)
{
    int m = code();
    mod = m >> 6; reg = m >> 3 & 7; rm = m & 7;
    if (mod == 3)
        return;
    static const int first[] = { BX, BX, BP, BP, SI, DI, BP, BX }, second[] = { SI, DI, SI, DI, -1, -1, -1, -1 };
    int def = rm == 2 || rm == 3 || (rm == 6 && mod) ? SS : DS;
    if (rm == 6 && !mod)
        eoff = code16();
    else {
        eoff = W(first[rm]) + (second[rm] >= 0 ? W(second[rm]) : 0);
        if (mod == 1)
            eoff += (int8_t)code();
        else if (mod == 2)
            eoff += code16();
    }
    eseg = s[seg_over >= 0 ? seg_over : def];
}

static u32 get(int w) { return mod == 3 ? (w ? W(rm) : B(rm)) : w ? rd16(eseg, eoff) : rd8(eseg, eoff); }
static void put(int w, u32 v)
{
    if (mod == 3) { if (w) W(rm) = v; else B(rm) = v; }
    else if (w) wr16(eseg, eoff, v);
    else wr8(eseg, eoff, v);
}

static void interrupt(int n)
{
    push(get_flags());
    push(s[CS]);
    push(ip);
    iflag = tf = 0;
    ip = rd16(0, n * 4);
    s[CS] = rd16(0, n * 4 + 2);
    clk += 26;
    flush();
}

/* ------------------------------------------------------------------ tone and the LEDs RUN and HALT, for errors without a screen */
static struct { int beeps, halts; i64 first, last, halt_first; } led;

static void tone_end(void)              /* a series of beeps is over */
{
    if (opt.tone_log && led.beeps) printf("%8.3f s | (tone: %d beeps until %.3f s)\n", led.first / 1e12, led.beeps, led.last / 1e12);
    led.beeps = 0;
}

static void tone(void)
{
    if (led.beeps && now() - led.last > 500 * MS) tone_end();
    if (!led.beeps++) led.first = now();
    led.last = now();
}

/* ------------------------------------------------------------------ instructions */
#define N(nec, intel) (n = opt.v30 ? (nec) : (intel))
#define MEM(rv, mv) (mod == 3 ? (rv) : (mv))

/* A jump that is taken. clocks: with the fetch at the new address (4), as in the data sheet.
   Measured with LOOP on the card (measure-floppy): a prefetch that has begun is finished, and then the fetch at the new address needs
   six clocks to begin. So LOOP takes 16 clocks per turn with one wait state, and 21 with three or four. */
static void jump(u16 to, int clocks)
{
    if (opt.v30) {
        if (clk <= opcode)
            clk = opcode + 1;
        prefetch();
        clk += clocks > 4 * mc + 10 ? clocks - 4 * mc - 10 : 0;
        clk = (busfree > clk ? busfree : clk) + 6;
    } else
        clk += clocks - 4 * mc - 4;
    ip = to;
    flush();
}

static void divide(int w, int sign)
{
    u32 d = get(w);
    if (!sign) {
        u32 a = w ? (u32)W(DX) << 16 | W(AX) : W(AX);
        if (!d || a / d > (w ? 0xFFFF : 0xFF)) { interrupt(0); return; }
        if (w) { W(AX) = a / d; W(DX) = a % d; } else { u8 rest = a % d; AL = a / d; AH = rest; }
    } else {
        i64 a = w ? (int32_t)((u32)W(DX) << 16 | W(AX)) : (int16_t)W(AX), b = w ? (int16_t)d : (int8_t)d;
        i64 lim = w ? 32767 : 127;
        if (!b || a / b > lim || a / b < -lim - 1) { interrupt(0); return; }
        if (w) { W(AX) = a / b; W(DX) = a % b; } else { u8 rest = a % b; AL = a / b; AH = rest; }
    }
}

static int string_op(int op, int w)     /* one step; returns the clocks per step with REP */
{
    int d = (df ? -1 : 1) << w;
    u16 src = s[seg_over >= 0 ? seg_over : DS];
    switch (op & 0xFE) {
    case 0xA4: if (w) wr16(s[ES], W(DI), rd16(src, W(SI))); else wr8(s[ES], W(DI), rd8(src, W(SI))); W(SI) += d; W(DI) += d; return 8;
    case 0xA6: { u32 a = w ? rd16(src, W(SI)) : rd8(src, W(SI)), b = w ? rd16(s[ES], W(DI)) : rd8(s[ES], W(DI)); alu(7, a, b, w); }
        W(SI) += d; W(DI) += d; return 14;
    case 0xAA: if (w) wr16(s[ES], W(DI), W(AX)); else wr8(s[ES], W(DI), AL); W(DI) += d; return 4;
    case 0xAC: if (w) W(AX) = rd16(src, W(SI)); else AL = rd8(src, W(SI)); W(SI) += d; return 9;
    case 0xAE: alu(7, w ? W(AX) : AL, w ? rd16(s[ES], W(DI)) : rd8(s[ES], W(DI)), w); W(DI) += d; return 10;
    case 0x6C:
        if (w) { cycle(1); mc++; u16 v = (W(DX) & 0xFF3F) == 0xE010 ? ide_data(0, 0) : (in8(W(DX)) | in8(W(DX) + 1) << 8); wr16(s[ES], W(DI), v); }
        else { cycle(1); mc++; wr8(s[ES], W(DI), in8(W(DX))); }
        W(DI) += d; return 8;
    default:
        if (w) { u16 v = rd16(src, W(SI)); cycle(1); mc++; if ((W(DX) & 0xFF3F) == 0xE010) ide_data(1, v); else { out8(W(DX), v); out8(W(DX) + 1, v >> 8); } }
        else { u8 v = rd8(src, W(SI)); cycle(1); mc++; out8(W(DX), v); }
        W(SI) += d; return 8;
    }
}

static u16 in16(u16 p) { return (p & 0xFF3F) == 0xE010 ? ide_data(0, 0) : (in8(p) | in8(p + 1) << 8); }
static void out16(u16 p, u16 v) { if ((p & 0xFF3F) == 0xE010) ide_data(1, v); else { out8(p, v); out8(p + 1, v >> 8); } }

static void step(void)
{
    u16 start = ip;
    int rep = 0, n = 0, trap = tf, op, w;
    u32 a, b;
    i64 t;
    insns++;
    mc = 0;
    seg_over = -1;
    shadow = 0;
again:
    op = code();
    opcode = clk;
    w = op & 1;
    if (op < 0x40 && (op & 7) < 6) {                                    /* arithmetic */
        int f = op >> 3;
        if ((op & 7) < 4) {
            modrm();
            a = get(w);
            b = w ? W(reg) : B(reg);
            if (op & 2) {
                a = alu(f, b, a, w);
                if (f != 7) { if (w) W(reg) = a; else B(reg) = a; }
                N(MEM(2, 11), MEM(3, 15));
            } else {
                a = alu(f, a, b, w);
                if (f != 7)
                    put(w, a);
                N(MEM(2, f == 7 ? 11 : 16), MEM(3, f == 7 ? 15 : 22));
            }
        } else {
            b = w ? code16() : code();
            a = alu(f, w ? W(AX) : AL, b, w);
            if (f != 7) { if (w) W(AX) = a; else AL = a; }
            N(4, 4);
        }
        goto done;
    }
    if (op >= 0x70 && op < 0x80) {
        int8_t d = code();
        int c = 0;
        switch (op >> 1 & 7) {
        case 0: c = of; break;
        case 1: c = cf; break;
        case 2: c = zf; break;
        case 3: c = cf | zf; break;
        case 4: c = sf; break;
        case 5: c = pf; break;
        case 6: c = sf ^ of; break;
        case 7: c = (sf ^ of) | zf; break;
        }
        if (c ^ (op & 1)) { jump(ip + d, opt.v30 ? 14 : 16); return; }
        N(4, 4);
        goto done;
    }
    switch (op) {
    case 0x06: case 0x0E: case 0x16: case 0x1E: push(s[op >> 3]); N(8, 10); break;
    case 0x07: case 0x17: case 0x1F: s[op >> 3] = pop(); shadow = op == 0x17; N(8, 8); break;
    case 0x26: case 0x2E: case 0x36: case 0x3E: seg_over = op >> 3 & 3; clk += 2; goto again;
    case 0x27: case 0x2F: {
        u8 old = AL; int c = cf;
        cf = 0;
        if ((AL & 15) > 9 || af) { cf = c | (op == 0x27 ? AL > 0xF9 : AL < 6); AL += op == 0x27 ? 6 : -6; af = 1; } else af = 0;
        if (old > 0x99 || c) { AL += op == 0x27 ? 0x60 : -0x60; cf = 1; }
        szp(AL, 0); N(3, 4); break; }
    case 0x37: case 0x3F:
        if ((AL & 15) > 9 || af) { if (op == 0x37) { AL += 6; AH++; } else { AL -= 6; AH--; } af = cf = 1; } else af = cf = 0;
        AL &= 15; N(3, 8); break;
    case 0x40: case 0x41: case 0x42: case 0x43: case 0x44: case 0x45: case 0x46: case 0x47:
        t = cf; W(op & 7) = alu(0, W(op & 7), 1, 1); cf = t; N(2, 2); break;
    case 0x48: case 0x49: case 0x4A: case 0x4B: case 0x4C: case 0x4D: case 0x4E: case 0x4F:
        t = cf; W(op & 7) = alu(5, W(op & 7), 1, 1); cf = t; N(2, 2); break;
    case 0x50: case 0x51: case 0x52: case 0x53: case 0x55: case 0x56: case 0x57: push(W(op & 7)); N(8, 11); break;
    case 0x54: push(W(SP) - 2); N(8, 11); break;                        /* 8086 and V30: the new SP */
    case 0x58: case 0x59: case 0x5A: case 0x5B: case 0x5C: case 0x5D: case 0x5E: case 0x5F: W(op & 7) = pop(); N(8, 8); break;
    case 0x60: a = W(SP); for (int i = 0; i < 8; i++) push(i == SP ? a : W(i)); N(35, 35); break;
    case 0x61: for (int i = 7; i >= 0; i--) { u16 v = pop(); if (i != SP) W(i) = v; } N(43, 43); break;
    case 0x68: push(code16()); N(8, 8); break;
    case 0x6A: push((int8_t)code()); N(7, 7); break;
    case 0x69: case 0x6B: {
        modrm(); int32_t x = (int16_t)get(1); x *= op == 0x69 ? (int16_t)code16() : (int8_t)code();
        W(reg) = x; cf = of = x != (int16_t)x; N(MEM(36, 46), 40); break; }
    case 0x80: case 0x81: case 0x82: case 0x83:
        modrm(); a = get(w); b = op == 0x81 ? code16() : op == 0x83 ? (u16)(int8_t)code() : code();
        a = alu(reg, a, b, w);
        if (reg != 7) put(w, a);
        N(MEM(4, reg == 7 ? 13 : 18), MEM(4, reg == 7 ? 16 : 23)); break;
    case 0x84: case 0x85: modrm(); alu(4, get(w), w ? W(reg) : B(reg), w); N(MEM(2, 10), MEM(3, 15)); break;
    case 0x86: case 0x87: modrm(); a = get(w); put(w, w ? W(reg) : B(reg)); if (w) W(reg) = a; else B(reg) = a; N(MEM(3, 16), MEM(4, 23)); break;
    case 0x88: case 0x89: modrm(); put(w, w ? W(reg) : B(reg)); N(MEM(2, 9), MEM(2, 15)); break;
    case 0x8A: case 0x8B: modrm(); a = get(w); if (w) W(reg) = a; else B(reg) = a; N(MEM(2, 11), MEM(2, 14)); break;
    case 0x8C: modrm(); put(1, s[reg & 3]); N(MEM(2, 10), MEM(2, 15)); break;
    case 0x8D: modrm(); W(reg) = eoff; N(4, 8); break;
    case 0x8E: modrm(); s[reg & 3] = get(1); shadow = (reg & 3) == SS; N(MEM(2, 11), MEM(2, 14)); break;
    case 0x8F: modrm(); put(1, pop()); N(MEM(8, 17), 23); break;
    case 0x90: N(3, 3); break;
    case 0x91: case 0x92: case 0x93: case 0x94: case 0x95: case 0x96: case 0x97: a = W(AX); W(AX) = W(op & 7); W(op & 7) = a; N(3, 3); break;
    case 0x98: W(AX) = (int8_t)AL; N(2, 2); break;
    case 0x99: W(DX) = W(AX) & 0x8000 ? 0xFFFF : 0; N(4, 5); break;
    case 0x9A: a = code16(); b = code16(); push(s[CS]); push(ip); s[CS] = b; jump(a, opt.v30 ? 21 : 28); return;
    case 0x9B: N(3, 3); break;
    case 0x9C: push(get_flags()); N(8, 10); break;
    case 0x9D: set_flags(pop()); shadow = 1; N(8, 8); break;
    case 0x9E: set_flags((get_flags() & 0xFF00) | AH); N(3, 4); break;
    case 0x9F: AH = get_flags(); N(2, 4); break;
    case 0xA0: case 0xA1: a = code16(); b = s[seg_over >= 0 ? seg_over : DS]; if (w) W(AX) = rd16(b, a); else AL = rd8(b, a); N(10, 10); break;
    case 0xA2: case 0xA3: a = code16(); b = s[seg_over >= 0 ? seg_over : DS]; if (w) wr16(b, a, W(AX)); else wr8(b, a, AL); N(9, 10); break;
    case 0xA4: case 0xA5: case 0xA6: case 0xA7: case 0xAA: case 0xAB: case 0xAC: case 0xAD: case 0xAE: case 0xAF:
    case 0x6C: case 0x6D: case 0x6E: case 0x6F:
        if (!rep) { n = string_op(op, w) + 3; break; }
        if (!W(CX)) { N(7, 9); break; }
        for (int first = 1;; first = 0) {
            mc = 0;
            n = string_op(op, w) + (first ? 9 : 0);
            clk += n > 4 * mc ? n - 4 * mc : 0;
            W(CX)--;
            if (!W(CX) || (((op & 0xFE) == 0xA6 || (op & 0xFE) == 0xAE) && zf != (rep == 0xF3)))
                break;
            if (now() >= next_ev || stopped) { ip = start; flush(); return; }      /* go on after the interrupt */
        }
        return;
    case 0xA8: case 0xA9: alu(4, w ? W(AX) : AL, w ? code16() : code(), w); N(4, 4); break;
    case 0xB0: case 0xB1: case 0xB2: case 0xB3: case 0xB4: case 0xB5: case 0xB6: case 0xB7: B(op & 7) = code(); N(4, 4); break;
    case 0xB8: case 0xB9: case 0xBA: case 0xBB: case 0xBC: case 0xBD: case 0xBE: case 0xBF: W(op & 7) = code16(); N(4, 4); break;
    case 0xC0: case 0xC1: case 0xD0: case 0xD1: case 0xD2: case 0xD3:
        modrm(); a = get(w); b = op < 0xD0 ? code() : op < 0xD2 ? 1 : CL;
        put(w, shift(reg, a, b, w));
        if (op == 0xD0 || op == 0xD1) N(MEM(2, 16), MEM(2, 21)); else N(MEM(7, 19) + b, MEM(8, 26) + 4 * b);
        break;
    case 0xC2: a = code16(); b = pop(); W(SP) += a; jump(b, opt.v30 ? 20 : 20); return;
    case 0xC3: jump(pop(), opt.v30 ? 15 : 16); return;
    case 0xC4: case 0xC5: modrm(); a = rd16(eseg, eoff); s[op == 0xC4 ? ES : DS] = rd16(eseg, eoff + 2); W(reg) = a; N(18, 22); break;
    case 0xC6: case 0xC7: modrm(); put(w, w ? code16() : code()); N(MEM(4, 11), MEM(4, 16)); break;
    case 0xC8: { u16 size = code16(); int level = code() & 31; push(W(BP)); a = W(SP);
        if (level) { for (int i = 1; i < level; i++) { W(BP) -= 2; push(rd16(s[SS], W(BP))); } push(a); }
        W(BP) = a; W(SP) -= size; N(12, 15); break; }
    case 0xC9: W(SP) = W(BP); W(BP) = pop(); N(6, 8); break;
    case 0xCA: case 0xCB: a = op == 0xCA ? code16() : 0; b = pop(); s[CS] = pop(); W(SP) += a; jump(b, opt.v30 ? 21 : 26); return;
    case 0xCC: interrupt(3); return;
    case 0xCD: a = code(); interrupt(a); return;
    case 0xCE: if (of) { interrupt(4); return; } N(3, 4); break;
    case 0xCF: a = pop(); s[CS] = pop(); set_flags(pop()); shadow = 1; jump(a, opt.v30 ? 27 : 32); return;
    case 0xD4: a = code(); if (!a) { interrupt(0); return; } AH = AL / a; AL %= a; szp(AL, 0); N(15, 83); break;
    case 0xD5: a = code(); AL += AH * a; AH = 0; szp(AL, 0); N(7, 60); break;
    case 0xD7: AL = rd8(s[seg_over >= 0 ? seg_over : DS], W(BX) + AL); N(9, 11); break;
    case 0xD8: case 0xD9: case 0xDA: case 0xDB: case 0xDC: case 0xDD: case 0xDE: case 0xDF:
        modrm(); if (mod != 3) rd16(eseg, eoff); N(MEM(2, 11), MEM(2, 14)); break;      /* no 8087 */
    case 0xE0: case 0xE1: case 0xE2: a = (int8_t)code(); W(CX)--;
        if (W(CX) && (op == 0xE2 || zf == (op == 0xE1))) { jump(ip + a, opt.v30 ? 14 : 19); return; }
        N(5, 5); break;
    case 0xE3: a = (int8_t)code(); if (!W(CX)) { jump(ip + a, opt.v30 ? 13 : 18); return; } N(5, 6); break;
    case 0xE4: case 0xE5: a = code(); goto input;
    case 0xEC: case 0xED: a = W(DX);
    input:
        cycle(1); mc++; if (w) W(AX) = in16(a); else AL = in8(a); N(op < 0xE8 ? 9 : 8, op < 0xE8 ? 10 : 8); break;
    case 0xE6: case 0xE7: a = code(); goto output;
    case 0xEE: case 0xEF: a = W(DX);
    output:
        cycle(1); mc++; if (w) out16(a, W(AX)); else out8(a, AL); N(8, op < 0xE8 ? 10 : 8); break;
    case 0xE8: a = code16(); push(ip); jump(ip + a, opt.v30 ? 16 : 19); return;
    case 0xE9: a = code16(); jump(ip + a, opt.v30 ? 13 : 15); return;
    case 0xEA: a = code16(); s[CS] = code16(); jump(a, opt.v30 ? 15 : 15); return;
    case 0xEB: a = (int8_t)code(); jump(ip + a, opt.v30 ? 12 : 15); return;
    case 0xF0: goto again;
    case 0xF2: case 0xF3: rep = op; clk += 2; goto again;
    case 0xF4: halted = 1; if (!led.halts++) led.halt_first = now(); N(2, 2); break;
    case 0xF5: cf ^= 1; N(2, 2); break;
    case 0xF6: case 0xF7: modrm();
        switch (reg) {
        case 0: case 1: alu(4, get(w), w ? code16() : code(), w); N(MEM(4, 11), MEM(5, 17)); break;
        case 2: put(w, ~get(w)); N(MEM(2, 16), MEM(3, 22)); break;
        case 3: put(w, alu(5, 0, get(w), w)); N(MEM(2, 16), MEM(3, 22)); break;
        case 4: case 5: {
            u32 m = get(w); i64 p;
            if (reg == 4) p = (i64)(w ? W(AX) : AL) * m; else p = w ? (i64)(int16_t)W(AX) * (int16_t)m : (i64)(int8_t)AL * (int8_t)m;
            if (w) { W(AX) = p; W(DX) = p >> 16; cf = of = reg == 4 ? W(DX) != 0 : p != (int16_t)p; }
            else { W(AX) = p; cf = of = reg == 4 ? AH != 0 : p != (int8_t)p; }
            if (!opt.v30) zf = p == 0;                                  /* the V30 leaves ZF alone */
            N(MEM(w ? 30 : 22, w ? 36 : 28), w ? 125 : 73); break; }
        case 6: divide(w, 0); N(w ? 25 : 19, w ? 150 : 85); break;
        case 7: divide(w, 1); N(w ? 43 : 34, w ? 170 : 105); break;
        } break;
    case 0xF8: cf = 0; N(2, 2); break;
    case 0xF9: cf = 1; N(2, 2); break;
    case 0xFA: iflag = 0; N(2, 2); break;
    case 0xFB: shadow = !iflag; iflag = 1; N(2, 2); break;
    case 0xFC: df = 0; N(2, 2); break;
    case 0xFD: df = 1; N(2, 2); break;
    case 0xFE: case 0xFF: modrm();
        switch (reg) {
        case 0: case 1: t = cf; put(w, alu(reg ? 5 : 0, get(w), 1, w)); cf = t; N(MEM(2, 16), MEM(3, 21)); break;
        case 2: a = get(1); push(ip); jump(a, MEM(14, 23)); return;
        case 3: a = rd16(eseg, eoff); b = rd16(eseg, eoff + 2); push(s[CS]); push(ip); s[CS] = b; jump(a, 31); return;
        case 4: jump(get(1), MEM(11, 20)); return;
        case 5: a = rd16(eseg, eoff); s[CS] = rd16(eseg, eoff + 2); jump(a, 27); return;
        case 6: push(get(1)); N(MEM(8, 18), 16); break;
        default: stop("unknown instruction FF /7");
        } break;
    case 0x0F: {                                                        /* NEC: TEST1, CLR1, SET1, NOT1, ROL4, ROR4 */
        int f = code();
        if (!opt.v30 || (f & 0xF0 && f >> 4 != 1 && f != 0x28 && f != 0x2A) || !(f & 0xF0)) { stop("unknown instruction 0F"); break; }
        modrm();
        w = f & 1;
        if (f == 0x28) { a = get(0); put(0, (a << 4 | (AL & 15)) & 0xFF); AL = (AL & 0xF0) | a >> 4; }
        else if (f == 0x2A) { a = get(0); put(0, a >> 4 | (AL & 15) << 4); AL = (AL & 0xF0) | (a & 15); }
        else {
            a = get(w);
            b = 1 << ((f & 8 ? code() : CL) & (w ? 15 : 7));
            switch (f >> 1 & 3) {
            case 0: zf = !(a & b); cf = of = 0; break;
            case 1: put(w, a & ~b); break;
            case 2: put(w, a | b); break;
            default: put(w, a ^ b);
            }
        }
        N(13, 13);
        break;
    }
    default: stop("unknown instruction");
    }
done:
    if (n > 4 * mc)
        clk += n - 4 * mc;
    if (trap && !shadow)
        interrupt(1);
}

/* ------------------------------------------------------------------ PIC 8259A */
static struct { u8 irr, isr, imr, lines, icw2, icw3, icw4, read_isr; int init; } pic;

static void irq(int n, int level)
{
    u8 m = 1 << n;
    if (n == opt.irq_dead) return;
    if (level && !(pic.lines & m)) pic.irr |= m;                        /* edge triggered */
    if (!level) pic.irr &= ~m;
    pic.lines = level ? pic.lines | m : pic.lines & ~m;
}

static int pic_request(void)            /* level that interrupts now, or -1 */
{
    for (int i = 0; i < 8; i++) {
        if (pic.isr >> i & 1) return -1;
        if (pic.irr >> i & 1 && !(pic.imr >> i & 1)) return i;
    }
    return -1;
}

static void pic_out(int a, u8 v)
{
    if (!a && v & 0x10) { pic.irr = pic.isr = pic.imr = pic.icw3 = pic.icw4 = pic.read_isr = 0; pic.init = 0x10 | (v & 1 ? 2 : 0) | (v & 2 ? 0 : 4); }
    else if (!a && v & 8) { if (v & 2) pic.read_isr = v & 1; }
    else if (!a) { if (v & 0x20) { if (v & 0x40) pic.isr &= ~(1 << (v & 7)); else pic.isr &= pic.isr - 1; } }
    else if (pic.init & 0x10) { pic.icw2 = v & 0xF8; pic.init &= 6; }
    else if (pic.init & 4) { pic.icw3 = v; pic.init &= 2; }             /* levels with an interrupt source that gives its own vector */
    else if (pic.init) { pic.icw4 = v; pic.init = 0; }
    else pic.imr = v;
}

/* ------------------------------------------------------------------ PIT 8253 */
static struct { u8 mode, rw, latched, ff, wff; u16 init, latch; i64 start; } pit[3];
static const double pit_ps[3] = { 1e6 / 1.2288, 1e6 / 0.1536, 1e6 / 1.2288 };
static i64 pit_due = NEVER;

static i64 ticks(int c)
{
    if (c == opt.pit_dead) return 0;
    double t = now(), from = opt.pit_slip_at * 1e12;
    if (c == opt.pit_slip && t > from) t = from + 0.99 * (t - from);
    return (i64)(t / pit_ps[c]);
}
static u16 pit_value(int c)
{
    if (pit[c].start < 0) return pit[c].init;
    i64 n = ticks(c) - pit[c].start;
    int mode = pit[c].mode & 3, all = pit[c].init ? pit[c].init : 65536;
    if (mode < 2 || n < 0) return pit[c].init - n;
    return all - (mode == 3 ? 2 * n : n) % all;     /* mode 2 and 3 start again, mode 3 (square wave) counts by two */
}

static int pit_loads[3];                /* values that were loaded at the fast clock, see --pit-lost */

static int pit_noise(void) { return opt.pit_noise && fast && drand48() < opt.pit_noise; }

static void pit_out(int c, u8 v)
{
    if (pit_noise()) {                  /* fault: half of the bad writes do not arrive, the others have a wrong bit */
        if (drand48() < 0.5) return;
        v ^= 1 << (int)(drand48() * 8);
    }
    if (c == 3) {
        c = v >> 6;
        if (c == 3) return;
        if (!(v & 0x30)) { if (!pit[c].latched) { pit[c].latch = pit_value(c); pit[c].latched = 1; if (c == opt.pit_bit[0] && drand48() < opt.pit_bit_p) pit[c].latch ^= 1 << opt.pit_bit[1]; } return; }
        pit[c].mode = v >> 1 & 7; pit[c].rw = v >> 4 & 3; pit[c].ff = pit[c].wff = pit[c].latched = 0; pit[c].start = -1;
        if (!c) { pit_due = NEVER; irq(2, pit[c].mode != 0); }
        return;
    }
    if (c == opt.pit_lost[0] && fast) {     /* fault: the byte does not arrive. All values are loaded with 2 bytes */
        int load = pit_loads[c]++ / 2 + 1;
        if (load >= opt.pit_lost[1] && load - opt.pit_lost[1] < opt.pit_lost[2]) return;
    }
    if (pit[c].rw == 3) {
        if (!pit[c].wff) { pit[c].init = (pit[c].init & 0xFF00) | v; pit[c].wff = 1; if (!pit[c].mode) pit[c].start = -1; return; }
        pit[c].init = (pit[c].init & 0xFF) | v << 8; pit[c].wff = 0;
    } else pit[c].init = pit[c].rw == 1 ? v : v << 8;
    pit[c].start = c == opt.pit_dead ? 0 : ticks(c) + 1;
    if (!c) {
        if (!pit[c].mode) irq(2, 0);
        pit_due = opt.pit_dead ? (i64)((pit[c].start + (pit[c].init ? pit[c].init : 65536)) * pit_ps[0]) : NEVER;
        event_at(pit_due);
    }
}

static u8 pit_read(int c);

static u8 pit_in(int c)
{
    if (!pit_noise()) return pit_read(c);
    if (drand48() < 0.3) return 0xFF;   /* fault: the PIT does not see this read */
    return pit_read(c) ^ 1 << (int)(drand48() * 8);
}

static u8 pit_read(int c)
{
    if (c == 3) return 0xFF;
    u16 v = pit[c].latched ? pit[c].latch : pit_value(c);
    if (pit[c].rw != 3) { pit[c].latched = 0; return pit[c].rw == 1 ? v : v >> 8; }
    pit[c].ff ^= 1;
    if (pit[c].ff) return v;
    pit[c].latched = 0;
    return v >> 8;
}

/* ------------------------------------------------------------------ PPI 8255A with the clock switch at PA4 */
static struct { u8 mode, a, b, c, obf, intr; } ppi = { .mode = 0x9B, .obf = 2 };     /* port B in mode 1: /OBF = PC1, INTR = PC0 */

static int restart;                     /* 1: soft reset requested */
static void port_a(void)                /* port A as output drives the clock switch and the soft reset */
{
    if (ppi.mode & 0x10) return;
    if (ppi.a & 0x20) { if (opt.restart) restart = 1; else stop("soft reset (PA5 = 1)"); return; }
    set_clock(!(ppi.a & 0x10));
}

static void port_c(int old)             /* PC5: SET-DC-OFF, PC6: tone, PC7: NMI on */
{
    if (ppi.c & ~old & 0x20) stop("computer switched off (PC5 = 1)");
    if (ppi.c & ~old & 0x40) tone();
    nmi_off = !(ppi.c & 0x80);
    nmi_line();
    if (opt.plugs && ppi.c & ~old & 8) ppi.obf = 2;                     /* the plug connects /STROBE (PC3) with /ACK */
    ppi.intr = ppi.mode & 4 && ppi.obf && ppi.c & 4 && !(ppi.c & 8);    /* PC2 as output: INTE */
    irq(4, ppi.intr);
}

static void ppi_out(int p, u8 v)
{
    int old = ppi.c;
    switch (p) {
    case 0: ppi.a = v; port_a(); break;
    case 1: ppi.b = v; if (ppi.mode & 4) { ppi.obf = ppi.intr = 0; irq(4, 0); } break;
    case 2: ppi.c = v; port_c(old); break;
    default:
        if (v & 0x80) { ppi.mode = v; ppi.a = ppi.b = ppi.c = 0; ppi.obf = 2; port_a(); }
        else if (v & 1) ppi.c |= 1 << (v >> 1 & 7);
        else ppi.c &= ~(1 << (v >> 1 & 7));
        port_c(old);
    }
}

static u8 ppi_in(int p)
{
    switch (p) {
    case 0:
        if (!(ppi.mode & 0x10)) return ppi.a;
        return (opt.plugs ? (ppi.b & 1) | (ppi.b >> 1 & 2) | (ppi.b >> 2 & 4) | (ppi.b >> 3 & 8) : 15) | (fast ? 0 : 0x10)
            | (zps.ctl & 2 && zps.ctl & 4 ? (zps.err & 1 ? 0 : 0x80) | (zps.err & 2 ? 0 : 0x40) : 0xC0);
    case 1: return ppi.b;
    case 2: return ppi.mode & 4 ? (ppi.c & 0xFC) | ppi.obf | ppi.intr : ppi.c;
    default: return 0xFF;
    }
}

/* ------------------------------------------------------------------ USART 8251A and keyboard */
enum { K7637, K7672, K7672_BAD, NO_KEYBOARD };
static struct { u8 cmd, data, rdy, brk, loop; int phase; i64 tx_end; } us;
static struct { u8 c[256], got[4]; int n; i64 next, brk_end; } kb = { .brk_end = NEVER };
static const char *keys;
static struct { const char *text, *keys; int seen; } on[64];            /* --on: keys that are typed after a text has appeared */
static int on_n, on_i;
static i64 last_output;                 /* time of the last character on the screen */

/* IR6. Wiring for the K7637.9x: only RxRDY; for the K7672: RxRDY or TxRDY, which is High as long as the transmitter is on */
static void usart_irq(int edge)
{
    int tx = opt.tx_irq && us.cmd & 1;
    if (edge && !tx) irq(6, 0);
    irq(6, us.rdy || tx);
}

static void kb_send(const u8 *p, int n, i64 delay)
{
    while (n--) kb.c[kb.n++] = *p++;
    if (kb.next < now() + delay) kb.next = now() + delay;
    event_at(kb.next);
}

/* K7637.9x: counts the edges on its line. The end of the test loop is one edge = command 00 = reset; it answers FF 11.
   K7672: has a receiver, ESC c starts its self test, ESC [5n asks for the status. See original/docs/a7100-system.md */
static void kb_command(u8 v)
{
    if (opt.keyboard == K7637 && v == 0x52) kb_send((const u8 *)"\xff\x1b[0n", 5, 3 * MS);
    if (opt.keyboard != K7672 && opt.keyboard != K7672_BAD) return;
    memmove(kb.got, kb.got + 1, 3);
    kb.got[3] = v;
    if (kb.got[2] == 0x1B && v == 'c') kb_send((const u8 *)"\x11", 1, 300 * MS);
    if (!memcmp(kb.got, "\x1b[5n", 4)) kb_send((const u8 *)(opt.keyboard == K7672 ? "\x1b[0n" : "\x1b[3n"), 4, 3 * MS);
}

static void break_key(int on)           /* the line stays Low: a character 00, then BRKDET = IR1 */
{
    us.brk = on && us.cmd & 4;
    if (us.brk) { us.data = 0; us.rdy = 1; usart_irq(1); }
    irq(1, us.brk);
}

static void usart_out(int ctl, u8 v)
{
    if (!ctl) {
        if (us.cmd & 0x20) { us.data = v; us.rdy = 0; us.loop = 1; event_at(now() + 1146 * US); }       /* test loop: comes back */
        else kb_command(v);
        us.tx_end = now() + 1146 * US;
        return;
    }
    if (us.phase == 0) { us.phase = 1; return; }                        /* mode */
    int reset = v & 0x40;                                               /* internal reset, switches all outputs off */
    if (reset) us.phase = us.rdy = us.loop = v = 0;
    if (us.cmd & 0x20 && !(v & 0x20) && opt.keyboard == K7637) kb_send((const u8 *)"\xff\x11", 2, 3 * MS);
    us.cmd = v;
    usart_irq(0);
}

static u8 usart_in(int ctl)
{
    if (!ctl) { us.rdy = 0; usart_irq(0); return us.data; }
    return (now() >= us.tx_end ? 5 : 1) | us.rdy << 1 | us.brk << 6 | 0x80;
}

static void kb_run(void)
{
    if (us.loop) {
        if (now() < us.tx_end) event_at(us.tx_end);
        else { us.loop = 0; if (us.cmd & 4 && us.cmd & 0x20) { us.rdy = 1; usart_irq(1); } }
    }
    if (now() >= opt.break_at) { opt.break_at = NEVER; kb.brk_end = now() + 300 * MS; break_key(1); }
    if (now() >= kb.brk_end) { kb.brk_end = NEVER; break_key(0); }
    event_at(opt.break_at < kb.brk_end ? opt.break_at : kb.brk_end);
    if (kb.n && now() >= kb.next) {
        if (us.cmd & 4) { us.data = kb.c[0]; us.rdy = 1; usart_irq(1); }
        memmove(kb.c, kb.c + 1, --kb.n);
        kb.next = now() + 1500 * US;
    }
    if (kb.n) event_at(kb.next);
}

/* ------------------------------------------------------------------ terminal card KGS (same start dialogue as the ABS) */
static struct { int step, in, ibf, obf, irq, err, last; i64 due, next; const char *answer; } kgs = { .in = -1, .ibf = 1, .obf = 1, .last = 0xFF, .answer = "" };
static char line[256], page[25][81], said[256];
static int col, row, esc, said_n;

static void heard(int c)                /* compares the text on the screen with the next --on */
{
    if (on_i >= on_n || on[on_i].seen) return;
    if (said_n == sizeof said) memmove(said, said + 1, --said_n);
    said[said_n++] = c;
    int n = strlen(on[on_i].text);
    if (said_n >= n && !memcmp(said + said_n - n, on[on_i].text, n)) { on[on_i].seen = 1; said_n = 0; }
}

static void screen(int c)
{
    if (esc) {                                                          /* control sequences are skipped */
        if (esc == 2 && c == 'c') { kgs.answer = "\33[?2;1c"; kgs.next = now() + 2 * MS; event_at(kgs.next); }    /* identification, last digit assumed */
        if (esc == 2 ? c >= '@' : c != '[') esc = 0; else esc = 2;
        return;
    }
    if (c == 27) esc = 1;
    else if (c == 13) col = 0;
    else if (c == 8) col -= col > 0;
    else if (c == 10) {
        if (!opt.quiet) { memcpy(line, page[row], 80); line[80] = 0; for (int i = 79; i >= 0 && line[i] == ' '; i--) line[i] = 0; printf("%8.3f s | %s\n", now() / 1e12, line); fflush(stdout); }
        if (row == 24) { memmove(page[0], page[1], 24 * 81); memset(page[24], ' ', 80); } else row++;
    } else if (c >= 32) { heard(c); page[row][col] = c; if (col < 79) col++; else printf("!!! line longer than 80 characters\n"); }
}

static void kgs_int(int on, int err) { kgs.irq = on; kgs.err = err; irq(7, on); }

static void kgs_run(void)
{
    if (!opt.kgs) return;
    if (*kgs.answer) {
        if (!kgs.obf && now() >= kgs.next) { kgs.last = *kgs.answer++; kgs.obf = 1; kgs_int(1, 0); kgs.next = now() + 1 * MS; }
        event_at(kgs.next > now() ? kgs.next : now() + 100 * US);
    }
    if (!kgs.due || now() < kgs.due) { if (kgs.due) event_at(kgs.due); return; }
    kgs.due = 0;
    kgs.ibf = 0;
    int v = kgs.in;
    kgs.in = -1;
    switch (kgs.step) {
    case 0: kgs.step = 1; break;
    case 1: if (v == 0xAA) { kgs.last = 0x55; kgs.obf = 1; kgs.step = 2; } break;
    case 2: if (v == 0x55) { kgs_int(1, 1); kgs.step = 3; } break;
    case 4: kgs.last = 0; kgs.obf = 1; kgs.step = 5; last_output = now(); break;             /* error byte: no error */
    case 5: if (v >= 0) { screen(v & 0x7F); kgs_int(1, 0); last_output = now(); } break;
    }
}

static void kgs_out(int data, u8 v)
{
    if (!data) {
        kgs_int(0, 0);
        if (kgs.step == 3) { kgs.step = 4; kgs.due = now() + 20 * US; event_at(kgs.due); }
        return;
    }
    if (kgs.ibf) printf("!!! terminal: character %02X while IBF = 1\n", v);
    kgs.in = v;
    kgs.ibf = 1;
    kgs.due = now() + (kgs.step == 5 ? 300 * US : 20 * US);
    event_at(kgs.due);
}

static u8 kgs_in(int data)
{
    if (data) { kgs.obf = 0; return kgs.last; }
    return kgs.obf | kgs.ibf << 1 | kgs.irq << 2 | kgs.err << 7;
}

/* ------------------------------------------------------------------ KES K5170 with 5.25" drives (KES manual, section 3) */
static struct floppy { u8 *d; long n; } fd[4], fd_change;
static struct {
    int phase, ca, ready, reset, ok, first;     /* phase: 0 idle, 1 start-up, 2 command runs, 3 BUSY, 4 interrupt, 5 drives, 6 first start */
    i64 due, reset_at;
    u32 ccb, cib;
    u8 status, mod, err[12], sram[0x10000], par[4][8], pos[4][2];
    int lost;
} kes = { .reset = 1 };

static u16 m16(u32 a) { return mem[a & 0xFFFFF] | mem[(a + 1) & 0xFFFFF] << 8; }
static u32 far_ptr(u32 a) { return m16(a) + (m16(a + 2) << 4); }
static void kes_at(double ms) { kes.due = now() + (i64)(ms * MS); event_at(kes.due); }

static int kes_move(u32 iopb, int unit, u32 buf, u32 count, int write)  /* sectors; returns the error word (hard errors) */
{
    int cyl = m16(iopb + 14), head = mem[iopb + 16], sec = mem[iopb + 17];
    u8 *p = kes.par[unit];
    int per = p[4], size = p[5] | p[6] << 8, mfm = p[7] & 1;
    if (!fd[unit].d) return 0x4000;
    if (!per) return 0x4000;                                            /* not initialised */
    if (unit == opt.fd_bad && cyl >= opt.fd_bad_cyl) return 0x1000;
    int track = (fd[unit].n - 2048) / 159, sector = track == 4096 ? 256 : 1024;     /* bytes, except for track 0, side 0 */
    if (!cyl && kes.mod & 0x80) { size = head ? 256 : 128; mfm = head; }            /* modifier bit 7: fixed format of cylinder 0 */
    while (count) {
        int t0 = !cyl && !head;                                         /* track 0, side 0: 16 * 128 FM, others MFM */
        if (size != (t0 ? 128 : sector) || mfm == t0 || sec < 1 || sec > (t0 ? 16 : track / sector) || head > 1 || cyl > 79) return 0x1000;
        long at = (t0 ? 0 : 2048 + (cyl * 2 + head - 1L) * track) + (sec - 1) * size;
        for (int i = 0; i < size && count; i++, count--, buf++) {
            u32 a = buf & 0xFFFFF;
            if (at + i >= fd[unit].n) continue;
            if (write) fd[unit].d[at + i] = mem[a]; else dma_write(a, fd[unit].d[at + i]);
        }
        if (++sec > per) { sec = 1; if (++head >= p[3]) { head = 0; cyl++; } }
    }
    return 0;
}

static void kes_program(u16 pc)
{
    u8 a = 0, *m = kes.sram;
    for (int n = 0; n < 1000; n++) {
        u8 op = m[pc++];
        if (op == 0x3E) a = m[pc++];                                    /* LD A,n */
        else if (op == 0x2F) a = ~a;                                    /* CPL */
        else if (op == 0x32) { m[m[pc] | m[(u16)(pc + 1)] << 8] = a; pc += 2; }         /* LD (nn),A */
        else if (op == 0x3A) { a = m[m[pc] | m[(u16)(pc + 1)] << 8]; pc += 2; }         /* LD A,(nn) */
        else if (op == 0xC9) return;                                    /* RET */
        else if (op) { printf("!!! KES: instruction %02X at %04X is not simulated\n", op, pc - 1); return; }
    }
}

static void kes_command(void)
{
    kes.cib = far_ptr(kes.ccb + 2) - 4;
    u32 iopb = far_ptr(kes.cib + 8), buf = far_ptr(iopb + 18), count = m16(iopb + 22), done = 0;
    int unit = mem[iopb + 10], func = mem[iopb + 11], u = unit & 3, dev = mem[iopb + 8], error = 0;
    double ms = opt.kes_op;
    kes.mod = mem[iopb + 12];
    if (opt.busy_ff) dma_write(kes.ccb + 1, 0xFF);
    if (opt.kes_log)
        printf("%8.3f s KES: function %02X unit %02X device %02X modifier %04X cylinder %d head %d sector %d count %u to %05X\n", now() / 1e12, func, unit, dev,
               m16(iopb + 12), m16(iopb + 14), mem[iopb + 16], mem[iopb + 17], count, buf);
    if (dev != 0 && dev != 1 && dev != 3) error = 0x0800;
    else switch (func) {
    case 0x00:
        for (int i = 0; i < 8; i++) kes.par[u][i] = mem[(buf + i) & 0xFFFFF];
        done = 8;
        if (dev != 3 || !fd[u].d) { error = 0x4000; kes.par[u][4] = 0; }
        ms += 5;
        break;
    case 0x01: for (int i = 0; i < 12; i++) dma_write(buf + i, kes.err[i]); done = 12; break;
    case 0x03:                                                          /* sector ID at the present position */
        if (!fd[u].d) error = 0x4000;
        else if (!kes.pos[u][0] && !(kes.mod & 0x80) == !kes.pos[u][1]) error = 0x1000;
        else {
            u8 id[5] = { kes.pos[u][0], 0, 1, kes.pos[u][1], !kes.pos[u][0] && !kes.pos[u][1] ? 0 : fd[u].n == 653312 ? 0x10 : 0x30 };
            for (int i = 0; i < 5; i++) dma_write(buf + i, id[i]);
            done = 5;
        }
        break;
    case 0x04: case 0x06:
        error = dev != 3 ? 0x4000 : kes_move(iopb, u, buf, count, func == 6);
        done = error ? 0 : count;
        ms += opt.kes_sector * (count / 128 + 1);
        break;
    case 0x05: break;                                                   /* read without a transfer */
    case 0x08:                                                          /* seek */
        kes.pos[u][0] = m16(iopb + 14);
        kes.pos[u][1] = mem[iopb + 16];
        if (!fd[u].d) error = 0x4000;
        break;
    case 0x0E:                                                          /* buffer 2100 to 37CF: limits that the test of the LACS floppy expects */
        if (!count || m16(iopb + 14) < 0x2100 || m16(iopb + 14) + count > 0x37D0) { error = 0x0800; break; }
        for (u32 i = 0; i < count; i++) {
            u32 a = (m16(iopb + 14) + i) & 0xFFFF;
            if (mem[iopb + 16]) kes.sram[a] = mem[(buf + i) & 0xFFFFF]; else dma_write(buf + i, kes.sram[a]);
        }
        done = count;
        break;
    case 0x0C:                                                          /* program for the UA 880: only a few instructions are known */
        if (m16(iopb + 28) || m16(iopb + 26) < 0x2100 || m16(iopb + 26) > 0x333F) error = 0x0800;
        else kes_program(m16(iopb + 26));
        break;
    case 0x0F: ms += 20; error = opt.kes_bad ? 0x0008 : 0; break;
    default: error = 0x0800;
    }
    if (func != 1) { memset(kes.err, 0, 12); kes.err[0] = error; kes.err[1] = error >> 8; }
    for (int i = 0; i < 4; i++) dma_write(iopb + 4 + i, done >> 8 * i);
    kes.status = (func == 8 ? 3 : 1) | (dev ? 8 : 0) | u << 4 | (error ? 0xC0 : 0);
    kes.phase = 2;
    kes_at(ms);
}

static void kes_run(void)
{
    if (!kes.phase && kes.ca && kes.ready && !kes.reset) {
        kes.ca = 0;
        if (kes.first) {                                                /* first start after a reset: only the block addresses */
            kes.first = 0;
            kes.mod = 0;
            kes.phase = 6;
            kes_at(opt.kes_first);
        } else if (kes.ccb) kes_command();
    }
    if (!kes.phase || now() < kes.due) { if (kes.phase) event_at(kes.due); return; }
    switch (kes.phase) {
    case 1: kes.ready = 1; kes.phase = 0; break;
    case 2:
        if (mem[kes.cib + 3]) { kes_at(0.01); return; }                 /* waits for the semaphore */
        dma_write(kes.cib + 1, kes.status);
        dma_write(kes.cib + 3, 0xFF);
        kes.phase = 3;
        kes_at(opt.kes_busy);
        return;
    case 3: dma_write(kes.ccb + 1, 0); kes.phase = 4; kes_at(opt.kes_int - opt.kes_busy); return;
    case 4: if (!(kes.mod & 1)) { irq(5, 0); irq(5, 1); } kes.phase = 5; kes_at(opt.kes_poll); return;     /* asks the drives */
    case 5: kes.phase = 0; break;
    case 6:
        kes.ccb = mem[0x1000] == 1 ? far_ptr(0x1002) : 0;
        if (kes.ccb) dma_write(kes.ccb + 1, 0);
        kes.phase = 4;
        kes_at(0.02);
        return;
    }
    if (kes.ca) kes_run();
}

static void kes_out(u8 v)
{
    if (v == 2) {
        if (!kes.reset) kes.reset_at = now();
        kes.reset = 1; kes.phase = kes.ca = kes.ready = 0;
        irq(5, 0);
    }
    else if (v == 0) {
        irq(5, 0);
        if (!kes.reset) return;
        kes.reset = 0;
        kes.first = 1;
        kes.ok = now() - kes.reset_at >= (i64)(opt.kes_pulse * 1000);
        if (!kes.ok) { printf("!!! KES: reset pulse of %.0f ns is too short\n", (now() - kes.reset_at) / 1e3); return; }
        kes.phase = 1;
        kes_at(opt.kes_start);
    } else if (v == 1 && !kes.reset) {
        if (kes.ca || (opt.kes_forget && kes.phase)) kes.lost++;
        if (!opt.kes_forget || !kes.phase) kes.ca = 1;
        kes_run();
    }
}

/* ------------------------------------------------------------------ IDE interface, registers at E010 to E01E and E02C */
static struct { u8 *d; long n; int fitted; char name[41]; } hd[2] = { { 0, 0, 1, "KINGSTON-SIM MASTER 128MB" }, { 0, 0, 1, "CF CARD-SIM SLAVE 512MB" } };
static struct { u8 feat, count, sec, cl, ch, dh, status[2], error[2]; u16 buf[256]; int pos, left, srst; u32 lba; i64 ready[2]; } ide;

/* Faulty CF cards as device 1 (--cf). As on the machine of Jens device 0 answers for a missing device 1 only with the status 00, the other
 * registers are open and keep the last value on the lines. The status 00 also covers the one of a card that device 0 does not know:
 * hangs (busy for ever), memory (memory mode), unseen (works, but is recognised only after a second hardware reset), mute (never recognised) */
enum { CF_OK, CF_OPEN, CF_FF, CF_MEMORY, CF_BUSY, CF_ABORT, CF_NODATA, CF_SAME, CF_NOLBA, CF_SLOWREG, CF_SLOWDATA, CF_HANGS, CF_UNSEEN, CF_MUTE };
static const char *const cf_types[] = { "ok", "open", "ff", "memory", "busy", "abort", "nodata", "same", "nolba", "slowreg", "slowdata", "hangs", "unseen", "mute" };
static struct { int type; i64 in, out; long n; u8 bus; } card = { .out = NEVER };

static int ide_fitted(int u) { return hd[u].fitted && (!u || (now() >= card.in && now() < card.out)); }
static int cf_known = 1;                /* device 0 has seen the card at the last hardware reset */
static int cf_is(int u, int type) { return u && card.type == type && ide_fitted(1); }

static void ide_reset(void)
{
    ide.count = ide.sec = ide.error[0] = ide.error[1] = 1;
    ide.cl = ide.ch = ide.dh = 0;
    ide.pos = 256;
    ide.left = 0;
    ide.status[0] = ide.status[1] = 0x50;
    for (int i = 0; i < 2; i++) ide.ready[i] = now() + (i64)(opt.ide_ready[i] * MS);
}

static void ide_sector(int u)           /* next sector to the buffer */
{
    if (ide.lba == opt.ide_bad) { ide.status[u] = 0x51; ide.error[u] = 0x40; ide.pos = 256; ide.left = 0; return; }
    ide.status[u] = 0x58;
    for (int i = 0; i < 256; i++) {
        long at = (long)ide.lba * 512 + 2 * i;
        ide.buf[i] = hd[u].d && at + 1 < hd[u].n ? hd[u].d[at] | hd[u].d[at + 1] << 8 : 0;
    }
    ide.lba++;
    ide.pos = 0;
}

static void ide_out(int n, u8 v)
{
    int u = ide.dh >> 4 & 1;
    card.bus = v;
    if (n < 6 && (cf_is(u, CF_MEMORY) || cf_is(u, CF_HANGS) || (cf_is(u, CF_SLOWREG) && fast && ++card.n % 3 == 0))) return;
    if (n == 7 && (cf_is(u, CF_MEMORY) || cf_is(u, CF_HANGS) || cf_is(u, CF_OPEN) || cf_is(u, CF_FF) || cf_is(u, CF_BUSY))) return;
    switch (n) {
    case 1: ide.feat = v; break;
    case 2: ide.count = v; break;
    case 3: ide.sec = v; break;
    case 4: ide.cl = v; break;
    case 5: ide.ch = v; break;
    case 6: ide.dh = v; break;
    case 7:
        if (!ide_fitted(u)) break;
        if (now() < ide.ready[u] || ide.srst) { printf("!!! IDE: command %02X while BSY = 1\n", v); break; }
        ide.status[u] = 0x50;
        ide.error[u] = 0;
        ide.ready[u] = now() + 300 * US;
        if (v == 0x90) {                                                /* diagnostic: both devices, 01 = good */
            ide.dh = 0;
            ide.error[0] = ide.error[1] = 1;
            ide.status[0] = ide.status[1] = 0x50;
            ide.ready[0] = ide.ready[1] = now() + 300 * US;
        } else if (v == 0xEC && cf_is(u, CF_NODATA)) {
            ide.pos = 256;                                              /* ready, but no data */
        } else if (v == 0xEC && !cf_is(u, CF_ABORT)) {
            const char *name = hd[cf_is(u, CF_SAME) ? 0 : u].name;
            static const int size[2] = { 253952, 1000944 };
            memset(ide.buf, 0, 512);
            ide.buf[0] = 0x848A; ide.buf[1] = 1000; ide.buf[3] = 16; ide.buf[6] = 63;
            for (int i = 0; i < 20; i++) {
                int k = 2 * i, len = strlen(name);
                ide.buf[27 + i] = (k < len ? name[k] : ' ') << 8 | (k + 1 < len ? name[k + 1] : ' ');
            }
            ide.buf[49] = cf_is(u, CF_NOLBA) ? 0 : 0x200;
            u32 total = hd[u].d ? hd[u].n / 512 : size[cf_is(u, CF_SAME) ? 0 : u];
            ide.buf[60] = total;
            ide.buf[61] = total >> 16;
            ide.pos = ide.left = 0;
            ide.status[u] = 0x58;
        } else if ((v == 0x20 || v == 0x21) && !(ide.dh & 0x40 && cf_is(u, CF_NOLBA))) {
            ide.lba = ide.dh & 0x40 ? ide.sec | ide.cl << 8 | ide.ch << 16 | (ide.dh & 15) << 24
                                    : ((ide.cl | ide.ch << 8) * 16 + (ide.dh & 15)) * 63 + ide.sec - 1;
            ide.left = (ide.count ? ide.count : 256) - 1;
            ide_sector(u);
        } else { ide.status[u] = 0x51; ide.error[u] = 4; }
        break;
    case 14:
        if (v & 4) ide.srst = 1;
        else if (ide.srst) { ide.srst = 0; ide_reset(); }
        break;
    }
}

static u8 ide_get(int n)
{
    int u = ide.dh >> 4 & 1;
    if (!hd[0].fitted && !ide_fitted(1)) return 0xFF;
    if (cf_is(u, CF_OPEN)) return card.bus;                               /* nobody drives the lines, they keep the last value */
    if (cf_is(u, CF_FF)) return 0xFF;
    if (cf_is(u, CF_MEMORY)) { static const u8 v[8] = { 0, 1, 1, 1, 0, 0, 0xA0, 0 }; return n == 14 ? 0 : v[n]; }
    if (cf_is(u, CF_HANGS)) return n == 7 || n == 14 ? 0 : 0x80;
    if (cf_is(u, CF_BUSY) && (n == 7 || n == 14)) return 0x80;
    if (n == 7 || n == 14) {
        if (!ide_fitted(u) || (u && !cf_known)) return 0;
        return ide.srst || now() < ide.ready[u] ? 0x80 : ide.status[u];
    }
    if (u && !ide_fitted(1)) return card.bus;
    switch (n) {
    case 1: return ide.error[u];
    case 2: return ide.count;
    case 3: return ide.sec;
    case 4: return ide.cl;
    case 5: return ide.ch;
    case 6: return ide.dh;
    }
    return 0xFF;
}

static u8 ide_in(int n) { return card.bus = ide_get(n); }

static u16 ide_data(int write, u16 v)
{
    int u = ide.dh >> 4 & 1;
    (void)v;
    if (!opt.ide) { skip_to(now() + 10 * MS); return 0xFFFF; }
    if (write || ide.pos > 255) return 0xFFFF;
    v = ide.buf[ide.pos++];
    if (cf_is(u, CF_SLOWDATA) && fast && ++card.n % 100 == 0) v ^= 0x0100;
    if (ide.pos == 256) {
        ide.status[u] = 0x50;
        if (ide.left) { ide.left--; ide.ready[u] = now() + 100 * US; ide_sector(u); }
    }
    return v;
}

/* ------------------------------------------------------------------ ASP K8071: serial and parallel interfaces (manual of the ASP)
   0300 and 0302: end of the interrupt lock (EI, RETI), 0304 test register, 0306 S1 to S5 of the IFSP, 0308 to 030E PIO,
   0310 to 0316 CTC, 0318 to 031E SIO: data and control of channel A (V.24) and B (IFSS). Clock 2.4576 MHz.
   Only what the hardware test uses: CTC as timer, SIO asynchronous without interrupts, PIO with A as bit port. */
static struct {
    struct { u8 ctl, tc, next, run, pend; i64 start, due; } ctc[4];
    struct { u8 reg[8], ptr, rx, full, tx, busy; i64 due; } sio[2];
    struct { u8 vec, mode, iomask, out, ie, mask, follow, ctl, pend, was; } pio[2];
    u8 te, s, vec, open;
} asp;

static double asp_ctc_ps(int n) { return (asp.ctc[n].ctl & 0x20 ? 256 : 16) * (asp.ctc[n].tc ? asp.ctc[n].tc : 256) * (1e6 / 2.4576); }

static u8 asp_pio_a(void)               /* with the plug: A0-S0-D0-D4, A1-S1-D1-D5, A2-S2-D2-D6, A3-S3-D3-D7, A4-S4-SC-DP0, AC-S5 */
{
    u8 b = asp.pio[1].out, a7 = asp.pio[0].out & 0x80, p = !__builtin_parity(b);
    if (opt.bad_asp == 7) b |= 1;
    if (!opt.plugs) return a7 | p << 6;
    return a7 | p << 6 | (p | (asp.s >> 4 & 1)) << 4 | (((b | b >> 4 | (asp.s & 14)) & 15) | !a7);
}

static void asp_run(void)
{
    int pend = 0;
    for (int n = 0; n < 4; n++) {
        if (asp.ctc[n].run && asp.ctc[n].ctl & 0x80 && now() >= asp.ctc[n].due) {
            asp.ctc[n].pend = 1;
            while (asp.ctc[n].due <= now()) asp.ctc[n].due += (i64)asp_ctc_ps(n);
        }
        if (asp.ctc[n].run && asp.ctc[n].ctl & 0x80) event_at(asp.ctc[n].due);
        pend |= asp.ctc[n].pend;
    }
    for (int c = 0; c < 2; c++) {
        if (!asp.sio[c].busy) continue;
        if (now() < asp.sio[c].due) { event_at(asp.sio[c].due); continue; }
        asp.sio[c].busy = 0;
        if ((asp.te & 1 || opt.plugs) && asp.sio[c].reg[3] & 1 && opt.bad_asp != 5 + c) { asp.sio[c].rx = asp.sio[c].tx; asp.sio[c].full = 1; }
    }
    u8 a = asp_pio_a() & ~asp.pio[0].mask & ~0x80;
    if (asp.pio[0].ie && a && !asp.pio[0].was) asp.pio[0].pend = 1;
    asp.pio[0].was = !!a;
    pend |= asp.pio[0].pend;
    irq(3, 0);
    if (pend && asp.open) irq(3, 1);
}

static int asp_vector(void)             /* the card shifts the vector by two bits; bits 7 and 6 are jumpers: 01 */
{
    int v = 0xFF;
    for (int n = 3; n >= 0; n--) if (asp.ctc[n].pend) v = (asp.vec & 0xF8) | n << 1;
    if (v == 0xFF && asp.pio[0].pend) v = asp.pio[0].vec;
    for (int n = 0; n < 4; n++) if (asp.ctc[n].pend) { asp.ctc[n].pend = 0; goto found; }
    asp.pio[0].pend = 0;
found:
    asp.open = 0;
    return v >> 2 | 0x40;
}

static void asp_out(int r, u8 v)
{
    int n = r & 3, c = r & 1;
    if (r < 2) asp.open = 1;                                            /* EI, RETI */
    else if (r == 2) asp.te = v;
    else if (r == 3) asp.s = v & 0x3E;
    else if (r < 6) asp.pio[c].out = v;
    else if (r < 8) {
        if (asp.pio[c].follow == 1) { asp.pio[c].iomask = v; asp.pio[c].follow = 0; }
        else if (asp.pio[c].follow == 2) { asp.pio[c].mask = v; asp.pio[c].follow = 0; }
        else if (!(v & 1)) asp.pio[c].vec = v;
        else if ((v & 15) == 15) { asp.pio[c].mode = v >> 6; asp.pio[c].follow = v >> 6 == 3; }
        else if ((v & 15) == 7) { asp.pio[c].ie = v >> 7; asp.pio[c].follow = v & 0x10 ? 2 : 0; asp.pio[c].was = 0; }
        else if ((v & 15) == 3) asp.pio[c].ie = v >> 7;
    } else if (r < 12) {
        if (asp.ctc[n].next) {
            asp.ctc[n].next = 0; asp.ctc[n].tc = v; asp.ctc[n].run = opt.bad_asp != n + 1;
            asp.ctc[n].start = now(); asp.ctc[n].due = now() + (i64)asp_ctc_ps(n);
        } else if (!(v & 1)) { if (!n) asp.vec = v; }
        else {
            asp.ctc[n].ctl = v; asp.ctc[n].next = v >> 2 & 1;
            if (v & 2) asp.ctc[n].run = asp.ctc[n].pend = 0;
        }
    } else if (r < 14) {
        if (asp.sio[c].reg[5] & 8) {
            asp.sio[c].tx = v; asp.sio[c].busy = 1;
            asp.sio[c].due = now() + (i64)(asp_ctc_ps(1 + c) * 16 * 11);
        }
    } else {
        u8 p = asp.sio[c].ptr;
        asp.sio[c].ptr = 0;
        if (!p) {
            asp.sio[c].ptr = v & 7;
            if ((v & 0x38) == 0x18) { memset(asp.sio[c].reg, 0, 8); asp.sio[c].full = asp.sio[c].busy = 0; }
        } else asp.sio[c].reg[p] = v;
    }
    asp_run();
}

static u8 asp_in(int r)
{
    int n = r & 3, c = r & 1;
    asp_run();
    if (r == 4) return asp_pio_a();
    if (r == 5) return asp.pio[1].out;
    if (r >= 8 && r < 12) {
        u8 tc = asp.ctc[n].tc;
        if (!asp.ctc[n].run) return tc;
        i64 t = (i64)((now() - asp.ctc[n].start) / (asp_ctc_ps(n) / (tc ? tc : 256)));
        return tc - t % (tc ? tc : 256);
    }
    if (r == 12 || r == 13) { asp.sio[c].full = 0; return asp.sio[c].rx; }
    if (r >= 14) {
        u8 p = asp.sio[c].ptr;
        asp.sio[c].ptr = 0;
        return p == 1 ? !asp.sio[c].busy : p == 2 ? asp.sio[1].reg[2] : asp.sio[c].full | (asp.sio[c].busy ? 0 : 4) | 0x28;
    }
    return 0xFF;
}

/* ------------------------------------------------------------------ I/O addresses */
static void io_trace(const char *k, u16 p, u8 v)
{
    if (opt.io_log && p != 0xDA && p != 0x200 && p != 0x202 && now() / 1e12 >= opt.io_log - 1)
        printf("%12.6f ms %04X:%04X %s %04X = %02X\n", now() / 1e9, s[CS], ip, k, p, v);
}

static int per_card(u16 p, int card)    /* is p the PER of this card (from 1 on), or of any card? */
{
    static const u8 port[4] = { 0x00, 0x02, 0x40, 0x42 };
    for (int c = 0; c < opt.ops; c++) if ((!card || card == c + 1) && p == port[opt.per[c]]) return 1;
    return 0;
}

static void out8(u16 p, u8 v)
{
    io_trace("out", p, v);
    if (p >= 0xC0 && p < 0xE0 && !(p & 1)) {
        int n = p >> 1 & 3;
        switch (p >> 3 & 3) {
        case 0: pic_out(n & 1, v); break;
        case 1: ppi_out(n, v); break;
        case 2: pit_out(n, v); break;
        default: usart_out(n & 1, v);
        }
        return;
    }
    if ((p == 0x100 || p == 0x101) && opt.kes) {                        /* 0101: channel 2, only its reset has an effect */
        clk += fast ? 4 : 1;
        if (p == 0x100 || v != 1) kes_out(v);
        return;
    }
    if ((p == 0x200 || p == 0x202) && opt.kgs) { kgs_out(p >> 1 & 1, v); return; }
    if (per_card(p, 0)) {                                               /* odd value: normal parity; clears the error */
        for (int c = 0; c < opt.ops; c++) if (per_card(p, c + 1)) { ops.inv[c] = ~v & 1; ops.err[c] = ops.irq[c] = 0; }
        nmi_line();
        return;
    }
    if (opt.asp && p >= 0x300 && p < 0x320) { if (!(p & 1)) asp_out((p - 0x300) >> 1, v); return; }
    if (opt.ide && p >= 0xE010 && p < 0xE030 && !(p & 1)) { ide_out((p - 0xE010) >> 1, v); return; }
    skip_to(now() + 10 * MS);                                           /* bus time-out */
}

static u8 in_port(u16 p)
{
    if (p >= 0xC0 && p < 0xE0 && !(p & 1)) {
        int n = p >> 1 & 3;
        switch (p >> 3 & 3) {
        case 0: return n & 1 ? pic.imr : pic.read_isr ? pic.isr : pic.irr;
        case 1: return ppi_in(n);
        case 2: return pit_in(n);
        default: return usart_in(n & 1);
        }
    }
    if ((p == 0x200 || p == 0x202) && opt.kgs) return kgs_in(p >> 1 & 1);
    if (per_card(p, 0)) {                                               /* 0F: no error; two cards at one address pull lines to 0 */
        u8 v = 0x0F;
        for (int c = 0; c < opt.ops; c++) if (per_card(p, c + 1)) { v &= ~ops.err[c]; ops.irq[c] = 0; }
        nmi_line();
        return v;
    }
    if (opt.asp && p >= 0x300 && p < 0x320) return p & 1 ? 0 : asp_in((p - 0x300) >> 1);
    if (opt.ide && p >= 0xE010 && p < 0xE030 && !(p & 1)) return ide_in((p - 0xE010) >> 1);
    skip_to(now() + 10 * MS);
    return 0xFF;
}

static u8 in8(u16 p) { u8 v = in_port(p); io_trace("in ", p, v); return v; }

/* ------------------------------------------------------------------ run */
static void events(void)
{
    next_ev = NEVER;
    if (now() >= pit_due) {
        irq(2, 0);
        irq(2, 1);
        pit_due = pit[0].mode ? pit_due + (i64)((pit[0].init ? pit[0].init : 65536) * pit_ps[0]) : NEVER;
    }
    event_at(pit_due);
    kb_run();
    kgs_run();
    kes_run();
    if (opt.asp) asp_run();
    if (on_i < on_n && on[on_i].seen && !(keys && *keys)) keys = on[on_i++].keys;
    if (keys && *keys && kgs.step == 5 && !kb.n && now() - last_output > 400 * MS && now() - kb.next > 400 * MS) {
        u8 c = *keys++;                                                 /* types when the screen is quiet; _ = RETURN, ~ = wait, ^ = other floppy, ! = BREAK */
        if (c == '_') c = 13;
        if (c == '!') { opt.break_at = now(); kb_run(); last_output = now(); }
        else if (c == '^') { fd[3] = fd_change; printf("%8.3f s | (other floppy in F3)\n", now() / 1e12); }
        else if (c == '~') last_output = now() + 2000 * MS;
        else kb_send(&c, 1, 10 * MS);
    }
    if ((keys && *keys) || on_i < on_n) event_at(now() + 50 * MS);
}

static void cpu_reset(void)
{
    s[CS] = 0xFFFF;
    s[DS] = s[ES] = s[SS] = ip = 0;
    set_flags(0);
    fast = 1;
    set_clock(0);
    flush();
}

/* Soft reset of the whole computer. The chips and cards get the state after power-on */
static void soft_reset(int save)
{
    static struct { char pic[sizeof pic], pit[sizeof pit], ppi[sizeof ppi], us[sizeof us], kb[sizeof kb], kgs[sizeof kgs], kes[sizeof kes]; } start;
    void *part[] = { &pic, pit, &ppi, &us, &kb, &kgs, &kes }, *copy[] = { start.pic, start.pit, start.ppi, start.us, start.kb, start.kgs, start.kes };
    size_t size[] = { sizeof pic, sizeof pit, sizeof ppi, sizeof us, sizeof kb, sizeof kgs, sizeof kes };
    for (int i = 0; i < 7; i++) if (save) memcpy(copy[i], part[i], size[i]); else memcpy(part[i], copy[i], size[i]);
    if (save) { cf_known = card.type < CF_UNSEEN; return; }
    printf("%8.3f s | (soft reset)\n", now() / 1e12);
    restart = halted = nmi = 0;
    pit_due = NEVER;
    kgs.due = now() + (i64)(opt.kgs_start * MS);
    cf_known = card.type < CF_MUTE;
    ide_reset();
    memset(&asp, 0, sizeof asp);
    cpu_reset();
    next_ev = 0;
}

static void run(void)
{
    while (!stopped) {
        if (restart) soft_reset(0);
        if (now() >= next_ev) events();
        if (halted) {
            if (nmi || (pic_request() >= 0 && iflag)) halted = 0;
            else if (next_ev == NEVER) { stop("HALT for ever"); break; }
            else { skip_to(next_ev); continue; }
        }
        if (nmi && !shadow) { nmi = 0; clk += 12; interrupt(2); }
        else if (iflag && !shadow && pic_request() >= 0) {
            int n = pic_request();
            pic.irr &= ~(1 << n);
            if (!(pic.icw4 & 2)) pic.isr |= 1 << n;
            clk += 12;
            interrupt(pic.icw3 >> n & 1 ? (n == 3 && opt.asp ? asp_vector() : 0xFF) : pic.icw2 | n);
        }
        step();
        if (now() > (i64)(opt.seconds * 1e12)) stop("time limit");
        if (opt.idle_stop && (insns & 0xFFF) == 0 && kgs.step == 5 && !(keys && *keys) && last_output && now() - last_output > opt.idle_stop * 1000 * MS && !kb.n) stop("nothing printed any more");
    }
}

/* ------------------------------------------------------------------ interface for the comparison with another CPU simulator (test_cpu.py) */
u8 *emu_mem(void) { return mem; }
void emu_test(u16 *x)                   /* AX..DI, ES CS SS DS, IP, flags: runs one instruction */
{
    memcpy(r.w, x, 16); memcpy(s, x + 8, 8); ip = x[12]; set_flags(x[13]);
    period = 1e6 / opt.slow; ram_top = 0x100000; stopped = 0; next_ev = NEVER; clk = busfree = 0;
    flush();
    step();
    memcpy(x, r.w, 16); memcpy(x + 8, s, 8); x[12] = ip; x[13] = get_flags(); x[14] = stopped;
}

static void load(const char *name, u8 **d, long *n)
{
    FILE *f = fopen(name, "rb");
    if (!f) { perror(name); exit(1); }
    fseek(f, 0, SEEK_END);
    *n = ftell(f);
    rewind(f);
    *d = malloc(*n + 1);
    if (fread(*d, 1, *n, f) != (size_t)*n) { perror(name); exit(1); }
    fclose(f);
}

static void usage(void)
{
    puts("usage: emu --rom IMAGE [options]\n"
         "  --fd0 .. --fd3 FILE    floppy image: track 0 side 0 = 16 * 128 FM, the other 159 tracks MFM with equal lengths\n"
         "                         (653312 bytes: 16 * 256, SCP and MUTOS; 816128 bytes: 5120 per track, CP/K)\n"
         "  --hd0 --hd1 FILE|none  IDE device: image, or not fitted; default: a device without data\n"
         "  --no-ide               no piggyback IDE interface: accesses end with the bus time-out\n"
         "  --keys TEXT            keys typed when the screen is quiet; _ = RETURN, ~ = wait 2 s, ^ = change the floppy in F3,\n"
         "                         ! = BREAK\n"
         "  --on TEXT KEYS         keys typed after TEXT has appeared on the screen; can be repeated, in this order\n"
         "  --break S              BREAK key at this time\n"
         "  --change FILE|none     the other floppy for F3, or an empty drive\n"
         "  --keyboard TYPE        k7637 (default), k7672, k7672-bad (reports an error) or none\n"
         "  --k7672-wiring         IR6 = receiver or transmitter of the USART, as the manual wires it for the K7672\n"
         "  --ops N                1 to 3 cards OPS with 256 KByte each instead of the SRAM card\n"
         "  --per N,N,N            their parity error registers: 0, 1, 2, 3 = port 00, 02, 40, 42 (default 0,1,2)\n"
         "  --zps                  dual port memory ZPS from 00000 to 1FFFF, the OPS cards follow; only with --ops\n"
         "  --asp                  interface card ASP\n"
         "  --plugs                test plugs at the printer connector of the ZVE and at the interfaces of the ASP\n"
         "  --bad-asp N            fault: 1 to 4 = channel of the CTC, 5 and 6 = channel of the SIO, 7 = PIO\n"
         "  --bad-kes              fault: the diagnostic function of the KES reports an error\n"
         "  --no-kgs --no-kes      no terminal card, no disk controller\n"
         "  --8086                 Intel 8086 instead of the V30 (flags of MUL, rough clock counts)\n"
         "  --slow --fast MHZ      CPU clocks\n"
         "  --seconds N            end of the run\n"
         "  --idle N               stop N s after the last output (default 12, 0 = off)\n"
         "  --kes-start MS         time of the KES from the end of the reset until it accepts a command\n"
         "  --kes-first MS         time of the first command after a reset, in which the KES reads the wake-up block\n"
         "  --kes-busy MS          time from the status semaphore to BUSY = 0; --kes-int MS: to the interrupt\n"
         "  --kes-op --kes-sector --kes-poll MS   time of a command, per 128 bytes, and of the drive check behind it\n"
         "  --kes-pulse NS         shortest reset pulse that the KES accepts\n"
         "  --busy-ff              the KES sets BUSY = FF at the start of a command\n"
         "  --kes-forget           start commands that come while the KES is busy are lost\n"
         "  --ide-ready0 --ide-ready1 MS   time from the end of the IDE reset to BSY = 0\n"
         "  --kgs-start MS         self test of the terminal card\n"
         "  --ram-waits N          wait states of the RAM (default: as measured and simulated for the clock)\n"
         "  --rom-slow --ram-slow N   fault: every N-th read at the fast clock gives wrong data\n"
         "  --ram-fault ADDRESS    fault: bit 0 of this byte is always 1; --ram-line N: address line N is always 0\n"
         "  --fast-only            these two faults only with the fast clock\n"
         "  --bad-parity N         fault: the N-th OPS reports no parity errors\n"
         "  --pit-dead N           fault: this counter of the PIT does not run; --irq-dead N: this interrupt line is broken\n"
         "  --pit-lost C,N,M       fault: at the fast clock counter C does not get the values number N to N + M - 1 that are loaded\n"
         "  --pit-bit C,B,P        fault: with the probability P bit B is wrong when the value of counter C is latched\n"
         "  --pit-slip C,S         fault: counter C loses 1 of 100 clocks from S seconds after the start on\n"
         "  --pit-noise P,SEED     fault: at the fast clock every access to the PIT fails with the probability P\n"
         "  --fd-bad N[,C]         fault: floppy drive N cannot read from cylinder C on\n"
         "  --ide-bad N            fault: this sector cannot be read\n"
         "  --cf TYPE              fault: device 1 is ok, open, ff, memory, busy, abort, nodata, same, nolba, slowreg,\n"
         "                         slowdata, hangs, unseen or mute\n"
         "  --restart              the soft reset (PA5) starts the computer again instead of ending the simulation\n"
         "  --cf-in S, --cf-out S  device 1 is inserted and removed at these times (s)\n"
         "  --log-kes, --log-io N (from second N - 1 on), --log-tone, --quiet\n"
         "  --dump FILE            write the memory (1 MiB) at the end");
    exit(1);
}

int main(int argc, char **argv)
{
    long n = 0;
    u8 *rom = 0;
    double break_s = -1, cf_in = 0, cf_out = -1;
    setvbuf(stdout, 0, _IOLBF, 0);
    for (int i = 1; i < argc; i++) {
        const char *a = argv[i], *v = i + 1 < argc ? argv[i + 1] : "";
        struct { const char *name; double *to; } num[] = {
            { "--slow", &opt.slow }, { "--fast", &opt.fast }, { "--seconds", &opt.seconds }, { "--kes-start", &opt.kes_start }, { "--kes-first", &opt.kes_first },
            { "--kes-busy", &opt.kes_busy },
            { "--kes-int", &opt.kes_int }, { "--kes-op", &opt.kes_op }, { "--kes-sector", &opt.kes_sector }, { "--kes-poll", &opt.kes_poll }, { "--kes-pulse", &opt.kes_pulse },
            { "--ide-ready0", &opt.ide_ready[0] }, { "--ide-ready1", &opt.ide_ready[1] }, { "--kgs-start", &opt.kgs_start }, { "--break", &break_s },
            { "--cf-in", &cf_in }, { "--cf-out", &cf_out } };
        unsigned k;
        for (k = 0; k < sizeof num / sizeof *num; k++)
            if (!strcmp(a, num[k].name)) { *num[k].to = atof(v); i++; break; }
        if (k < sizeof num / sizeof *num) continue;
        if (!strcmp(a, "--rom")) { load(v, &rom, &n); i++; }
        else if (!strncmp(a, "--fd", 4) && a[4] >= '0' && a[4] < '4') { load(v, &fd[a[4] - '0'].d, &fd[a[4] - '0'].n); i++; }
        else if (!strncmp(a, "--hd", 4) && (a[4] == '0' || a[4] == '1')) { if (!strcmp(v, "none")) hd[a[4] - '0'].fitted = 0; else load(v, &hd[a[4] - '0'].d, &hd[a[4] - '0'].n); i++; }
        else if (!strcmp(a, "--change")) { if (strcmp(v, "none")) load(v, &fd_change.d, &fd_change.n); i++; }
        else if (!strcmp(a, "--keys")) { keys = v; i++; }
        else if (!strcmp(a, "--on") && i + 2 < argc && on_n < 64) { on[on_n].text = v; on[on_n++].keys = argv[i + 2]; i += 2; }
        else if (!strcmp(a, "--keyboard")) {
            static const char *const type[] = { "k7637", "k7672", "k7672-bad", "none" };
            for (opt.keyboard = 0; opt.keyboard < 4 && strcmp(v, type[opt.keyboard]); opt.keyboard++) ;
            if (opt.keyboard > 3) usage();
            i++;
        }
        else if (!strcmp(a, "--ops")) { opt.ops = atoi(v); i++; if (opt.ops < 0 || opt.ops > 3) usage(); }
        else if (!strcmp(a, "--per")) { sscanf(v, "%d,%d,%d", &opt.per[0], &opt.per[1], &opt.per[2]); for (int c = 0; c < 3; c++) opt.per[c] &= 3; i++; }
        else if (!strcmp(a, "--bad-parity")) { opt.bad_parity = atoi(v); i++; }
        else if (!strcmp(a, "--ram-fault")) { opt.ram_fault = strtol(v, 0, 0); i++; }
        else if (!strcmp(a, "--ram-line")) { opt.ram_line = atoi(v); i++; }
        else if (!strcmp(a, "--pit-dead")) { opt.pit_dead = atoi(v); i++; }
        else if (!strcmp(a, "--pit-bit")) { if (sscanf(v, "%d,%d,%lf", opt.pit_bit, opt.pit_bit + 1, &opt.pit_bit_p) != 3) usage(); i++; }
        else if (!strcmp(a, "--pit-slip")) { if (sscanf(v, "%d,%d", &opt.pit_slip, &opt.pit_slip_at) != 2) usage(); i++; }
        else if (!strcmp(a, "--pit-noise")) { long seed = 1; sscanf(v, "%lf,%ld", &opt.pit_noise, &seed); srand48(seed); i++; }
        else if (!strcmp(a, "--pit-lost")) { if (sscanf(v, "%d,%d,%d", opt.pit_lost, opt.pit_lost + 1, opt.pit_lost + 2) != 3) usage(); i++; }
        else if (!strcmp(a, "--irq-dead")) { opt.irq_dead = atoi(v); i++; }
        else if (!strcmp(a, "--fd-bad")) { sscanf(v, "%d,%d", &opt.fd_bad, &opt.fd_bad_cyl); i++; }
        else if (!strcmp(a, "--ide-bad")) { opt.ide_bad = atol(v); i++; }
        else if (!strcmp(a, "--cf")) {
            for (card.type = CF_OK; card.type <= CF_MUTE && strcmp(v, cf_types[card.type]); card.type++) ;
            if (card.type > CF_MUTE) usage();
            i++;
        }
        else if (!strcmp(a, "--restart")) opt.restart = 1;
        else if (!strcmp(a, "--fast-only")) opt.fast_only = 1;
        else if (!strcmp(a, "--k7672-wiring")) opt.tx_irq = 1;
        else if (!strcmp(a, "--zps")) opt.zps = 1;
        else if (!strcmp(a, "--asp")) opt.asp = 1;
        else if (!strcmp(a, "--plugs")) opt.plugs = 1;
        else if (!strcmp(a, "--bad-kes")) opt.kes_bad = 1;
        else if (!strcmp(a, "--bad-asp")) { opt.bad_asp = atoi(v); i++; }
        else if (!strcmp(a, "--no-kgs")) opt.kgs = 0;
        else if (!strcmp(a, "--no-kes")) opt.kes = 0;
        else if (!strcmp(a, "--log-tone")) opt.tone_log = 1;
        else if (!strcmp(a, "--idle")) { opt.idle_stop = atoi(v); i++; }
        else if (!strcmp(a, "--rom-slow")) { opt.rom_slow = atoi(v); i++; }
        else if (!strcmp(a, "--ram-slow")) { opt.ram_slow = atoi(v); i++; }
        else if (!strcmp(a, "--ram-waits")) { opt.ram_waits = atoi(v); i++; }
        else if (!strcmp(a, "--log-io")) { opt.io_log = atoi(v); i++; }
        else if (!strcmp(a, "--dump")) { opt.dump = v; i++; }
        else if (!strcmp(a, "--no-ide")) opt.ide = 0;
        else if (!strcmp(a, "--8086")) opt.v30 = 0;
        else if (!strcmp(a, "--busy-ff")) opt.busy_ff = 1;
        else if (!strcmp(a, "--kes-forget")) opt.kes_forget = 1;
        else if (!strcmp(a, "--log-kes")) opt.kes_log = 1;
        else if (!strcmp(a, "--quiet")) opt.quiet = 1;
        else usage();
    }
    if (!rom || n != 32768 || (opt.zps && !opt.ops)) usage();
    memcpy(mem + 0xF8000, rom, n);
    for (u32 i = 0; i < ram_top; i++) { mem[i] = i * 7 + 3; parity[i] = (i * 2654435761u) >> 31; }     /* random contents after power-on */
    plain = !opt.ops && opt.ram_fault < 0 && !opt.ram_line;
    card.in = cf_in * 1e12;
    if (cf_out >= 0) card.out = cf_out * 1e12;
    if (break_s >= 0) opt.break_at = break_s * 1e12;
    for (int i = 0; i < 25; i++) { memset(page[i], ' ', 80); page[i][80] = 0; }
    kgs.due = (i64)(opt.kgs_start * MS);
    soft_reset(1);
    ide_reset();
    cpu_reset();
    next_ev = 0;
    run();
    tone_end();
    if (opt.tone_log && led.halts) printf("%8.3f s | (HALT: %d times, every %.0f ms)\n", led.halt_first / 1e12, led.halts, (now() - led.halt_first) / 1e9 / led.halts);
    if (on_i < on_n) printf("--- this text has not appeared: %s\n", on[on_i].text);
    printf("--- stopped at %.3f s: %s, %04X:%04X, %lld instructions, %s clock, commands lost by the KES: %d\n", now() / 1e12, why, s[CS], ip, (long long)insns,
           fast ? "fast" : "slow", kes.lost);
    for (int i = 0; i <= row; i++) printf("|%s|\n", page[i]);
    if (opt.dump) {
        FILE *f = fopen(opt.dump, "wb");
        if (!f || fwrite(mem, 1, 0x100000, f) != 0x100000) { perror(opt.dump); return 1; }
        fclose(f);
    }
    return 0;
}
