/* The emulator in a simulated A7100: src/ with the cards of emu.c. A port cycle takes the time of a real one, the time is virtual.
 * Own options come first, then "--" and the options of emu.c; its --rom is the contents of the EPROMs */
#include "../src/a7100.h"
#include "cards.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define CYCLE 1100                      /* ns of a port cycle from the order to the answer */

static struct a7100 m;
static struct settings set = { .cpu = CPU_V30, .slow = 4.9152, .fast = 100, .ram = 992, .wait_slow = 1 };
static uint8_t eprom[32768], file[32768];
static int reset_seen, quiet, auto_v11 = 1;
static const char *web, *real, *commands[32];   /* keys from the browser and from the keyboard; commands for the debugger */
static int command_n, command_i;
static double web_at, real_at, web_break = -1, command_at;
static unsigned polls, halts, led_fetches;
static int64_t off_at;                   /* the images are closed 50 ms after the command OFF */

/* ---- link */
static int io_read(void *x, uint16_t p, int word, uint16_t *v)
{
    int t;
    (void)x;
    cards_go(cards_now() + CYCLE);
    *v = cards_in(p, word, &t);
    return t ? LINK_TIMEOUT : LINK_OK;
}

static int io_write(void *x, uint16_t p, int word, uint16_t v)
{
    int t;
    (void)x;
    cards_go(cards_now() + CYCLE);
    cards_out(p, v, word, &t);
    return t ? LINK_TIMEOUT : LINK_OK;
}

static int mem_read(void *x, uint32_t a, int word, uint16_t *v)
{
    (void)x; (void)word;
    led_fetches += a == 0xFFFF0 && m.led_halt;
    cards_go(cards_now() + CYCLE);
    *v = eprom[a & 0x7FFF] | eprom[(a + 1) & 0x7FFF] << 8;
    return LINK_OK;
}

static int intack(void *x, uint8_t *v)
{
    (void)x;
    cards_go(cards_now() + 2 * CYCLE);
    int n = cards_inta();
    *v = n;
    return n < 0 ? LINK_NO_REQUEST : LINK_OK;
}

static void halt(void *x) { (void)x; halts++; }
static void init(void *x) { (void)x; cards_init(); reset_seen = 1; }
static unsigned levels(void *x)
{
    (void)x;
    if (!(++polls & 0xFFF)) cards_check();
    if (cards_stopped()) m.quit = 1;
    return cards_intr() * LINK_INTR | cards_nmi() * LINK_NMI | reset_seen * LINK_RESET_SEEN;
}
static void clear(void *x, unsigned b) { (void)x; if (b & LINK_NMI) cards_nmi_taken(); if (b & LINK_RESET_SEEN) reset_seen = 0; }

/* ---- host */
static void debugger(void)
{
    static char answer[4096];
    if (a7100_debug_answer(&m, answer, sizeof answer)) fputs(answer, stdout);
    if (command_i < command_n && cards_now() >= command_at * 1e9 && a7100_debug_command(&m, commands[command_i])) {
        printf("debug> %s\n", commands[command_i++]);
        command_at = cards_now() / 1e9 + 0.001;
    }
}

static int64_t now(void *x) { (void)x; return cards_now(); }
static void wait(void *x, int64_t t)
{
    (void)x;
    cards_go(t);
    if (web && *web && t > web_at * 1e9) {                              /* _ = RETURN */
        if (a7100_key(&m, *web == '_' ? 13 : *web)) web++;
    }
    if (real && *real && t > real_at * 1e9) { cards_key(*real++); real_at += 0.005; }
    if (web_break >= 0 && t > web_break * 1e9) { web_break = -1; a7100_break(&m); }
    if (off_at && t > off_at) { off_at = 0; a7100_power_off_ready(&m); }
    if (command_n) debugger();
}

static void idle(void *x)
{
    int64_t n = cards_now(), t = cards_next();
    if (t == INT64_MAX && m.cpu.halted && !m.in.brk) { cards_stop("HALT for ever"); m.quit = 1; }
    wait(x, t < n + 100 ? n + 100 : t > n + 20000 ? n + 20000 : t);
}

static uint16_t ide_in(void *x, uint16_t p, int word) { (void)x; return cards_ide_in(p, word); }
static void ide_out(void *x, uint16_t p, uint16_t v, int word) { (void)x; cards_ide_out(p, v, word); }
static void ide_reset(void *x) { (void)x; cards_ide_reset(); }
static int power_off(void *x) { (void)x; off_at = cards_now() + 50000000; return 0; }
static uint32_t seconds(void *x) { (void)x; return 0x12345678; }
static void log_text(void *x, const char *t) { (void)x; if (!quiet) printf("%8.3f s | (emulator: %s)\n", cards_now() / 1e9, t); }

static const struct link the_link = { io_read, io_write, mem_read, intack, halt, init, levels, clear };
static const struct host the_host = { now, wait, idle, ide_in, ide_out, ide_reset, 0, power_off, seconds, log_text };

void cards_run(void)
{
    memcpy(eprom, cards_mem + CPU_ROM, sizeof eprom);
    if (set.rom == ROM_FILE && !set.rom_file) set.rom_file = eprom;
    if (auto_v11 && a7100_is_v11(set.rom == ROM_FILE ? set.rom_file : eprom)) a7100_v11(&set);
    a7100_init(&m, cards_mem, &set, &the_link, &the_host, 0);
    a7100_run(&m);
    if (!quiet) printf("--- emulator: %.1f clocks per instruction, %u HALT, %u fetches for the LED after HALT\n", (double)m.cpu.clk / m.cpu.insns, halts, led_fetches);
    cards_state(m.cpu.s[CS], m.cpu.ip, m.cpu.insns, m.fast);
}

static void usage(void)
{
    puts("usage: machine [options] -- --rom IMAGE [options of emu.c]\n"
         "  --cpu 8086|v30     --slow MHZ  --fast MHZ     --clock program|slow|fast\n"
         "  --wait SLOW,FAST   wait states of the memory (default 1,0)\n"
         "  --ram K            size of the RAM (default 992)\n"
         "  --parity           emulated parity error registers\n"
         "  --file ROM         ROM from a file, otherwise that of --rom\n"
         "  --eprom            read the ROM over the bus\n"
         "  --no-v11           no own values for ROM V1.1\n"
         "  --web S TEXT       keys from the browser from this second on, _ = RETURN\n"
         "  --real S TEXT      keys of the real keyboard, one every 5 ms\n"
         "  --web-break S      BREAK from the browser\n"
         "  --debug S COMMAND  command for the debugger at this second; more of them follow without the time: --debug + COMMAND");
    exit(1);
}

int main(int argc, char **argv)
{
    int i = 1;
    for (; i < argc && strcmp(argv[i], "--"); i++) {
        const char *a = argv[i], *v = i + 1 < argc ? argv[i + 1] : "";
        if (!strcmp(a, "--parity")) set.parity = 1;
        else if (!strcmp(a, "--eprom")) set.rom = ROM_EPROM;
        else if (!strcmp(a, "--no-v11")) auto_v11 = 0;
        else if (!strcmp(a, "--quiet")) quiet = 1;
        else {
            i++;
            if (!strcmp(a, "--cpu")) set.cpu = strcmp(v, "8086") ? CPU_V30 : CPU_8086;
            else if (!strcmp(a, "--slow")) set.slow = atof(v);
            else if (!strcmp(a, "--fast")) set.fast = atof(v);
            else if (!strcmp(a, "--clock")) set.clock = *v == 's' ? CLOCK_SLOW : *v == 'f' ? CLOCK_FAST : CLOCK_PROGRAM;
            else if (!strcmp(a, "--wait")) { if (sscanf(v, "%d,%d", &set.wait_slow, &set.wait_fast) != 2) usage(); }
            else if (!strcmp(a, "--ram")) set.ram = atoi(v);
            else if (!strcmp(a, "--file")) {
                FILE *f = fopen(v, "rb");
                if (!f || fread(file, 1, sizeof file, f) != sizeof file) { perror(v); return 1; }
                fclose(f);
                set.rom_file = file;
            }
            else if (!strcmp(a, "--web-break")) web_break = atof(v);
            else if (i + 1 < argc && !strcmp(a, "--web")) { web_at = atof(v); web = argv[++i]; }
            else if (i + 1 < argc && !strcmp(a, "--real")) { real_at = atof(v); real = argv[++i]; }
            else if (i + 1 < argc && !strcmp(a, "--debug") && command_n < 32) { if (*v != '+') command_at = atof(v); commands[command_n++] = argv[++i]; }
            else usage();
        }
    }
    if (i >= argc) usage();
    return cards_main(argc - i, argv + i);
}
