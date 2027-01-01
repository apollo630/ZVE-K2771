/* Compares the core with recordings of a real CPU (SingleStepTests, MOO files): registers, flags, memory, every written byte.
 * usage: recorded 8086|v30 [options] FILE.MOO ...      (driver: recorded.py)
 *   --mask HEX    flags to compare, if the file has no mask of its own      --show N    print the first N differences of a file
 *   --clocks      print the mean of the clocks, recorded and counted        --pins      INTR and NMI from the recording (TIN files) */
#define _GNU_SOURCE
#include "../src/cpu.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static uint8_t mem[0x100000], file[1 << 28];
static struct cpu c;
static uint8_t written[0x100000];
static uint32_t wlist[1 << 17]; static int wn;
static int undefined;

static uint16_t p_in(void *x, uint16_t p, int w) { (void)x; (void)p; return w ? 0xFFFF : 0xFF; }
static void p_out(void *x, uint16_t p, uint16_t v, int w) { (void)x; (void)p; (void)v; (void)w; }
static int p_inta(void *x) { (void)x; cpu_clear(&c, CPU_INTR); return 0x20; }
static void p_poll(void *x) { (void)x; c.limit = INT64_MAX; }
static void p_halt(void *x, int on) { (void)x; (void)on; }
static void p_undef(void *x, int op) { (void)x; (void)op; undefined = 1; }
static void p_debug(void *x) { (void)x; }
static uint16_t p_read(void *x, uint32_t a, int w) { (void)x; return mem[a] | (w ? mem[a + 1] << 8 : 0); }
static void put(uint32_t a, uint8_t v) { mem[a] = v; if (!written[a]) { written[a] = 1; wlist[wn++] = a; } }
static void p_write(void *x, uint32_t a, uint16_t v, int w) { (void)x; put(a, v); if (w) put(a + 1, v >> 8); }
static const struct cpu_bus bus = { p_in, p_out, p_inta, p_poll, p_halt, p_undef, p_debug, p_read, p_write };

static uint32_t u32_(const uint8_t *p) { uint32_t v; memcpy(&v, p, 4); return v; }
static uint16_t u16_(const uint8_t *p) { return p[0] | p[1] << 8; }

struct state { uint16_t set, r[14]; const uint8_t *ram; uint32_t n; int q; uint16_t mask_set, mask[14]; };

static void regs(const uint8_t *p, uint16_t *set, uint16_t *r)
{
    *set = u16_(p); p += 2;
    for (int i = 0; i < 14; i++) if (*set >> i & 1) { r[i] = u16_(p); p += 2; }
}

static void state(const uint8_t *p, uint32_t len, struct state *s)
{
    for (const uint8_t *e = p + len; p < e; p += 8 + u32_(p + 4)) {
        if (!memcmp(p, "REGS", 4)) regs(p + 8, &s->set, s->r);
        else if (!memcmp(p, "RAM ", 4)) { s->n = u32_(p + 8); s->ram = p + 12; }
        else if (!memcmp(p, "QUEU", 4)) s->q = u32_(p + 8);
        else if (!memcmp(p, "RMSK", 4)) regs(p + 8, &s->mask_set, s->mask);
    }
}

static const char *const name[] = { "ax", "bx", "cx", "dx", "cs", "ss", "ds", "es", "sp", "bp", "si", "di", "ip", "flags" };
static uint16_t *place(int i)
{
    static const int gp[] = { AX, BX, CX, DX, -CS - 1, -SS - 1, -DS - 1, -ES - 1, SP, BP, SI, DI };
    return i == 12 ? &c.ip : gp[i] < 0 ? &c.s[-gp[i] - 1] : &c.r.w[gp[i]];
}

int main(int argc, char **argv)
{
    int type = argc > 1 && !strcmp(argv[1], "v30") ? CPU_V30 : CPU_8086, show = 3, clocks = 0, pins = 0;
    unsigned mask = 0xFFFF, total = 0, wrong = 0, skipped = 0;
    for (int i = 2; i < argc; i++) {
        if (!strcmp(argv[i], "--mask")) { mask = strtoul(argv[++i], 0, 16); continue; }
        if (!strcmp(argv[i], "--show")) { show = atoi(argv[++i]); continue; }
        if (!strcmp(argv[i], "--clocks")) { clocks = 1; continue; }
        if (!strcmp(argv[i], "--pins")) { pins = 1; continue; }
        char cmd[1024];
        snprintf(cmd, sizeof cmd, "gzip -dc '%s'", argv[i]);
        FILE *f = popen(cmd, "r");
        size_t len = fread(file, 1, sizeof file, f);
        pclose(f);
        if (len < 12 || memcmp(file, "MOO ", 4)) { fprintf(stderr, "%s: no MOO file\n", argv[i]); return 2; }
        unsigned tests = 0, bad = 0;
        double want_clk = 0, have_clk = 0, diff = 0;
        for (uint8_t *t = file + 8 + u32_(file + 4); t < file + len; t += 8 + u32_(t + 4)) {
            if (memcmp(t, "TEST", 4)) continue;
            struct state a = { 0 }, b = { 0 };
            const char *text = ""; int text_n = 0; const uint8_t *cyc = 0; uint32_t cycles = 0;
            for (uint8_t *p = t + 12, *e = t + 8 + u32_(t + 4); p < e; p += 8 + u32_(p + 4)) {
                if (!memcmp(p, "NAME", 4)) { text_n = u32_(p + 8); text = (char *)p + 12; }
                else if (!memcmp(p, "INIT", 4)) state(p + 8, u32_(p + 4), &a);
                else if (!memcmp(p, "FINA", 4)) state(p + 8, u32_(p + 4), &b);
                else if (!memcmp(p, "CYCL", 4)) { cycles = u32_(p + 8); cyc = p + 12; }
            }
            if (pins && text_n >= 6 && (memmem(text, text_n, "pop cs", 6) || memmem(text, text_n, "mov cs", 6))) { skipped++; continue; }  /* runs on with the old queue */
            tests++;
            uint16_t end[14];
            for (int k = 0; k < 14; k++) end[k] = b.set >> k & 1 ? b.r[k] : a.r[k];
            char what[2000] = "";
            unsigned fm = b.mask_set >> 13 & 1 ? b.mask[13] : mask;
            int special = ((type == CPU_8086 || 1) && end[13] != a.r[13] && !(end[13] & 0x200)) || pins;   /* flags may be on the stack */
            for (int slow = 0; slow < 2; slow++) {
                char *w = what + strlen(what);
                cpu_init(&c, type, mem, &bus, 0);
                cpu_set_ram(&c, 0x100000); c.w_ram = c.w_rom = 0; c.slow = slow; c.limit = INT64_MAX;
                undefined = wn = 0;
                for (uint32_t k = 0; k < a.n; k++) mem[u32_(a.ram + 5 * k)] = a.ram[5 * k + 4];
                for (int k = 0; k < 13; k++) *place(k) = a.r[k];
                cpu_set_flags(&c, a.r[13]);
                c.qn = a.q; c.qodd = (c.ip + a.q) & 1;
                if (pins && cyc) {      /* the instruction itself is executed before the interrupt */
                    uint8_t pin = 0;
                    for (uint32_t k = 0; k < cycles; k++) pin |= cyc[15 * k];
                    if (pin & 0x10) cpu_raise(&c, CPU_INTR);
                    if (pin & 0x20) cpu_raise(&c, CPU_NMI);
                    c.trap = c.tf;
                    c.shadow_all = 1;
                    cpu_raise(&c, CPU_SHADOW);
                    cpu_step(&c);
                    for (int k = 0; k < 6 && (c.ip != end[12] || c.s[CS] != end[4] || c.r.w[SP] != end[8]); k++) cpu_step(&c);
                } else for (int k = 0; !k || (k < 3 && c.ip != end[12]); k++) cpu_step(&c);       /* some have two instructions */
                int64_t clk = c.clk;
                if (!c.qn) clk = (c.busfree > clk ? c.busfree : clk) + 4; else if (c.qn <= c.qlast && c.busfree > clk) clk = c.busfree;
                for (int k = 0; k < 14; k++) {
                    unsigned h = k < 13 ? *place(k) : cpu_flags(&c), m = k < 13 ? 0xFFFF : fm;
                    if ((h ^ end[k]) & m) w += sprintf(w, " %s %04X, real %04X;", name[k], h, end[k]);
                }
                uint32_t sp = ((uint32_t)a.r[5] << 4) + (uint16_t)(a.r[8] - 2);
                for (uint32_t k = 0; k < b.n && w - what < 1500; k++) {
                    uint32_t ad = u32_(b.ram + 5 * k); uint8_t v = b.ram[5 * k + 4];
                    uint8_t m = special && (ad == (sp & 0xFFFFF) || ad == ((sp + 1) & 0xFFFFF)) ? ad == (sp & 0xFFFFF) ? fm : fm >> 8 : 0xFF;
                    if (special && (mem[ad] ^ v) & 0xFF && !((mem[ad] ^ v) & (fm & 0xFF)) && pins) m = fm;
                    if ((mem[ad] ^ v) & m) w += sprintf(w, " [%05X] %02X, real %02X;", ad, mem[ad], v);
                    written[ad] = 2;
                }
                for (int k = 0; k < wn && w - what < 1500; k++) {
                    if (written[wlist[k]] == 1) {
                        uint8_t old = 0; int known = 0;
                        for (uint32_t j = 0; j < a.n; j++) if (u32_(a.ram + 5 * j) == wlist[k]) { old = a.ram[5 * j + 4]; known = 1; }
                        if (!known || mem[wlist[k]] != old) w += sprintf(w, " [%05X] written;", wlist[k]);
                    }
                    written[wlist[k]] = 0;
                }
                for (uint32_t k = 0; k < b.n; k++) { written[u32_(b.ram + 5 * k)] = 0; mem[u32_(b.ram + 5 * k)] = 0; }
                for (uint32_t k = 0; k < a.n; k++) mem[u32_(a.ram + 5 * k)] = 0;
                if (!slow) { want_clk += cycles; have_clk += clk; diff += abs((int)(clk - cycles)); }
                if (undefined) w += sprintf(w, " undefined;");
                if (what[0]) break;
            }
            if (what[0] && bad++ < (unsigned)show)
                printf("  %s #%u %.*s [flags %04X cx %04X]:%s\n", strrchr(argv[i], '/') + 1, u32_(t + 8), text_n, text, a.r[13], a.r[2], what);
        }
        if (bad || clocks) {
            printf("%-12s %6u tests, %6u differ", strrchr(argv[i], '/') + 1, tests, bad);
            if (clocks) printf("   clocks: real %7.2f, counted %7.2f, mean difference %6.2f", want_clk / tests, have_clk / tests, diff / tests);
            putchar('\n');
        }
        total += tests; wrong += bad;
    }
    printf("%u tests, %u differ, %u skipped\n", total, wrong, skipped);
    return wrong != 0;
}
