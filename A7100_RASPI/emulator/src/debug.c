/* Debugger of the emulated CPU. Another thread hands over one command as text; the CPU thread answers it between two instructions.
 * Numbers are hexadecimal, an address is SEGMENT:OFFSET (also with the names of registers) or linear.
 *
 *   h              stop                         r              registers
 *   g              go on                        r NAME=VALUE   set a register (only while stopped); FL = flags
 *   s [N]          N instructions, then stop    d ADDRESS [N]  N bytes of the memory
 *   b [ADDRESS]    breakpoint, or list them     e ADDRESS B..  write bytes to the RAM
 *   w ADDRESS [N]  stop after a write to one of N bytes
 *   c              clear all breakpoints and watches
 *   t 0|1          trace off, on                t              the last instructions of the trace, CS:IP
 *
 * Without breakpoints, watches and trace the debugger costs no time. A watch makes all memory accesses slower. */
#include "a7100.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>

static const char *const names[] = { "AX", "CX", "DX", "BX", "SP", "BP", "SI", "DI", "ES", "CS", "SS", "DS", "IP", "FL" };

static uint32_t linear(uint16_t s, uint16_t o) { return ((s << 4) + o) & 0xFFFFF; }

static uint16_t *reg(struct cpu *c, int n) { return n < 8 ? &c->r.w[n] : n < 12 ? &c->s[n - 8] : &c->ip; }

static int name(const char *t)
{
    for (int i = 0; i < 14; i++) if (!strncasecmp(t, names[i], 2)) return i;
    return -1;
}

static uint32_t value(struct cpu *c, char **t)  /* number or register */
{
    int n = name(*t);
    if (n < 0) return strtoul(*t, t, 16);
    *t += 2;
    return n == 13 ? cpu_flags(c) : *reg(c, n);
}

static int address(struct cpu *c, char **t, uint32_t *a)
{
    while (**t == ' ') ++*t;
    char *start = *t;
    *a = value(c, t);
    if (**t == ':') { uint16_t s = *a; ++*t; *a = linear(s, value(c, t)); }
    return *t != start && *a < 0x100000;
}

void debug_update(struct a7100 *m)
{
    struct debugger *d = &m->dbg;
    if (d->mode != RUNNING || d->breaks || d->trace_on || d->hit) cpu_raise(&m->cpu, CPU_DEBUG); else cpu_clear(&m->cpu, CPU_DEBUG);
    a7100_slow(m);
}

static void run_command(struct a7100 *m)
{
    struct debugger *d = &m->dbg;
    struct cpu *c = &m->cpu;
    char *t = d->command + 1, *o = d->answer, *end = o + sizeof d->answer;
    uint32_t a, n;
    *o = 0;
#define OUT(...) o += snprintf(o, end - o, __VA_ARGS__)
#define ERROR(text) { OUT("error: " text "\n"); break; }
    switch (d->command[0]) {
    case 'h': d->mode = STOPPED; break;
    case 'g': d->mode = RUNNING; break;
    case 's': d->steps = strtoul(t, 0, 16); if (d->steps < 1) d->steps = 1; d->mode = STEPPING; break;
    case 'b':
        if (address(c, &t, &a)) { if (d->breaks == MAX_BREAKS) ERROR("too many"); d->brk[d->breaks++].a = a; }
        for (int i = 0; i < d->breaks; i++) OUT("break %05X\n", d->brk[i].a);
        for (int i = 0; i < d->watches; i++) OUT("watch %05X %X\n", d->watch[i].a, d->watch[i].n);
        break;
    case 'w':
        if (!address(c, &t, &a)) ERROR("address");
        if (d->watches == MAX_BREAKS) ERROR("too many");
        n = strtoul(t, 0, 16);
        d->watch[d->watches].a = a;
        d->watch[d->watches++].n = n ? n : 1;
        break;
    case 'c': d->breaks = d->watches = d->hit = 0; break;
    case 'r':
        while (*t == ' ') t++;
        if (*t) {
            int k = name(t);
            if (k < 0 || t[2] != '=') ERROR("register");
            if (d->mode != STOPPED) ERROR("the CPU is running");
            t += 3;
            n = value(c, &t);
            if (k == 13) cpu_set_flags(c, n); else *reg(c, k) = n;
        }
        for (int i = 0; i < 14; i++) OUT("%s=%04X%c", names[i], i == 13 ? cpu_flags(c) : *reg(c, i), i == 7 || i == 13 ? '\n' : ' ');
        OUT("%s, %s %.4g MHz, clock %lld\n", d->mode == STOPPED ? "stopped" : c->halted ? "HALT" : "running", c->type == CPU_V30 ? "V30" : "8086", 1000 / m->period, (long long)c->clk);
        break;
    case 'd':
        if (!address(c, &t, &a)) ERROR("address");
        n = strtoul(t, 0, 16);
        if (!n) n = 0x80;
        for (uint32_t i = 0; i < n && end - o > 64; i++, a = (a + 1) & 0xFFFFF) {
            if (!(i % 16)) OUT("%s%05X ", i ? "\n" : "", a);
            OUT(" %02X", c->mem[a]);
        }
        OUT("\n");
        break;
    case 'e':
        if (!address(c, &t, &a)) ERROR("address");
        for (;;) {
            char *s = t;
            n = strtoul(t, &t, 16);
            if (s == t) break;
            if (a >= c->ram_top) ERROR("not in the RAM");
            c->mem[a++] = n;
        }
        break;
    case 't':
        while (*t == ' ') t++;
        if (*t) { d->trace_on = *t != '0'; d->trace_n = 0; break; }
        n = d->trace_n < 256 ? d->trace_n : 256;
        for (uint32_t i = d->trace_n - n; i != d->trace_n; i++) OUT("%04X:%04X\n", d->trace[i % TRACE] >> 16, d->trace[i % TRACE] & 0xFFFF);
        break;
    default: OUT("error: unknown command\n");
    }
    debug_update(m);
}

static void commands(struct a7100 *m)
{
    if (__atomic_load_n(&m->dbg.state, __ATOMIC_ACQUIRE) != 1) return;
    run_command(m);
    __atomic_store_n(&m->dbg.state, 2, __ATOMIC_RELEASE);
}

static void hold(struct a7100 *m)       /* the CPU stands still, the rest of the computer goes on */
{
    if (m->dbg.mode != STOPPED) return;
    while (m->dbg.mode == STOPPED && !a7100_reset_due(m)) {
        m->alive++;
        commands(m);
        if (m->dbg.mode == STOPPED) m->host->idle(m->ctx);
    }
    a7100_resume(m);
}

void debug_poll(struct a7100 *m)
{
    commands(m);
    if (m->cpu.halted) hold(m);
}

void debug_instruction(struct a7100 *m)
{
    struct debugger *d = &m->dbg;
    struct cpu *c = &m->cpu;
    uint32_t a = linear(c->s[CS], c->ip);
    if (d->trace_on) d->trace[d->trace_n++ % TRACE] = (uint32_t)c->s[CS] << 16 | c->ip;
    if (d->mode == STEPPING && --d->steps <= 0) d->mode = STOPPED;
    for (int i = 0; i < d->breaks; i++) if (d->brk[i].a == a) d->mode = STOPPED;
    if (d->hit) { d->hit = 0; d->mode = STOPPED; }
    hold(m);
    debug_update(m);
}

int a7100_debug_command(struct a7100 *m, const char *command)
{
    if (__atomic_load_n(&m->dbg.state, __ATOMIC_ACQUIRE)) return 0;
    snprintf(m->dbg.command, sizeof m->dbg.command, "%s", command);
    __atomic_store_n(&m->dbg.state, 1, __ATOMIC_RELEASE);
    return 1;
}

int a7100_debug_answer(struct a7100 *m, char *answer, int size)
{
    if (__atomic_load_n(&m->dbg.state, __ATOMIC_ACQUIRE) != 2) return 0;
    snprintf(answer, size, "%s", m->dbg.answer);
    __atomic_store_n(&m->dbg.state, 0, __ATOMIC_RELEASE);
    return 1;
}
