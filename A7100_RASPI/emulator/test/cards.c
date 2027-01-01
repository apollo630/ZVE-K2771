/* See cards.h. emu.c becomes part of this file; its CPU is not used */
#define main cards_main
#define EMU_RUN cards_run
void cards_run(void);
#include "../../../A7100_V30IDE/sim/emu.c"
#include "cards.h"

uint8_t *cards_mem = mem;

static void clock_ns(void)              /* clk counts ns */
{
    opt.slow = opt.fast = 1000;
    opt.ide = 1;                        /* in the emulator, also with --original */
    fast = 1;
    set_clock(0);
}

int64_t cards_now(void) { if (period != 1000) clock_ns(); return now() / 1000; }

void cards_go(int64_t until)
{
    while (!stopped) {
        int64_t t = next_ev / 1000 + 1;
        if (next_ev == NEVER || t > until) break;
        int64_t n = cards_now();
        clk += t > n ? t - n : 100;     /* an event that stays due is looked at every 100 ns */
        events();
    }
    int64_t n = cards_now();
    if (until > n) clk += until - n;
}

int64_t cards_next(void) { return next_ev == NEVER ? INT64_MAX : next_ev / 1000 + 1; }
int cards_stopped(void) { return stopped; }
void cards_stop(const char *reason) { stop(reason); }

void cards_check(void)
{
    if (now() > (i64)(opt.seconds * 1e12)) stop("time limit");
    if (opt.idle_stop && kgs.step == 5 && !(keys && *keys) && last_output && now() - last_output > opt.idle_stop * 1000 * MS && !kb.n) stop("nothing printed any more");
}

uint16_t cards_in(uint16_t p, int word, int *timeout)
{
    int64_t t = now();
    uint16_t v = in8(p) | (word && p >= 0xC0 && p < 0xE0 ? 0xFF00 : 0);
    *timeout = now() - t > 9 * MS;
    cards_go(cards_now());
    return v;
}

void cards_out(uint16_t p, uint16_t v, int word, int *timeout)
{
    (void)word;
    int64_t t = now();
    out8(p, v);
    *timeout = now() - t > 9 * MS;
    cards_go(cards_now());
}

int cards_intr(void) { return pic_request() >= 0; }
int cards_nmi(void) { return nmi; }
void cards_nmi_taken(void) { nmi = 0; }

int cards_inta(void)
{
    int n = pic_request();
    if (n < 0) return -1;
    pic.irr &= ~(1 << n);
    if (!(pic.icw4 & 2)) pic.isr |= 1 << n;
    return pic.icw3 >> n & 1 ? (n == 3 && opt.asp ? asp_vector() : 0xFF) : pic.icw2 | n;
}

void cards_init(void)
{
    if (!opt.restart) { stop("soft reset (PA5 = 1)"); return; }
    cards_go(cards_now() + 10000000);
    soft_reset(0);
    clock_ns();
}

uint16_t cards_ide_in(uint16_t p, int word) { return word ? ide_data(0, 0) : ide_in((p - 0xE010) >> 1); }
void cards_ide_out(uint16_t p, uint16_t v, int word) { if (word) ide_data(1, v); else ide_out((p - 0xE010) >> 1, v); }
void cards_ide_reset(void) { ide_reset(); }
void cards_key(uint8_t c) { kb_send(&c, 1, 0); }
void cards_state(uint16_t cs, uint16_t i, int64_t n, int f) { s[CS] = cs; ip = i; insns = n; fast = f; }
