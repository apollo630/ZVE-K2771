/* The emulator in real time with three threads: CPU, a "KES" that uses the memory, and a program that gives commands to the debugger.
 * usage: threads ROM   (test/threads.asm) */
#define _GNU_SOURCE
#include "../src/a7100.h"
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

static struct a7100 m;
static uint8_t mem[0x100000] __attribute__((aligned(4096))), rom[32768];
static struct { int64_t t, clk; } mark[2];
static double low[2] = { 1e9, 1e9 }, high[2];   /* clock in MHz: lowest and highest of each half */
static int loops, blocks_done, kes_errors, finished;

static int64_t now(void *x)
{
    struct timespec t;
    (void)x;
    clock_gettime(CLOCK_MONOTONIC_RAW, &t);
    return t.tv_sec * 1000000000LL + t.tv_nsec;
}
static void wait(void *x, int64_t until) { while (now(x) < until) ; }
static void idle(void *x) { (void)x; usleep(50); }

static int io_read(void *x, uint16_t p, int w, uint16_t *v) { (void)p; (void)w; wait(x, now(x) + 1000); *v = 0; return LINK_OK; }
static int io_write(void *x, uint16_t p, int w, uint16_t v)
{
    (void)w;
    wait(x, now(x) + 1000);
    if (p == 0x100) __atomic_fetch_add(&blocks_done, 1, __ATOMIC_RELEASE);
    if (p == 0x300 && v == 3) __atomic_store_n(&finished, 1, __ATOMIC_RELEASE);
    else if (p == 0x300) {
        mark[v - 1].t = now(x);
        mark[v - 1].clk = m.cpu.clk;
        if (v == 2) {
            double f = (mark[1].clk - mark[0].clk) * 1000.0 / (mark[1].t - mark[0].t - 1000);
            int half = loops++ / 20;
            if (f < low[half]) low[half] = f;
            if (f > high[half]) high[half] = f;
        }
    }
    return LINK_OK;
}
static int mem_read(void *x, uint32_t a, int w, uint16_t *v) { (void)x; (void)a; (void)w; *v = 0; return LINK_OK; }
static int intack(void *x, uint8_t *v) { (void)x; (void)v; return LINK_NO_REQUEST; }
static void nothing(void *x) { (void)x; }
static unsigned levels(void *x) { (void)x; return 0; }
static void clear(void *x, unsigned b) { (void)x; (void)b; }
static const struct link the_link = { io_read, io_write, mem_read, intack, nothing, nothing, levels, clear };
static const struct host the_host = { .now = now, .wait = wait, .idle = idle };

static void *cpu(void *x) { a7100_run(&m); return x; }

static void *kes(void *x)
{
    for (int n = 1; n <= 2000; n++) {
        while (__atomic_load_n(&blocks_done, __ATOMIC_ACQUIRE) < n) if (m.quit) return x;
        for (int i = 0; i < 64; i++) if (a7100_kes_read(&m, 0x20000 + 2 * i) != (uint16_t)(n + 7 * i)) kes_errors++;
        for (int i = 0; i < 64; i++) {
            uint16_t v = ~(n + 7 * i);
            if (i & 1) a7100_kes_write(&m, 0x20101 + 2 * i, v, 1);
            else { a7100_kes_write(&m, 0x20101 + 2 * i, v & 0xFF, 0); a7100_kes_write(&m, 0x20102 + 2 * i, v >> 8, 0); }
        }
        a7100_kes_write(&m, 0x20200, n, 1);
    }
    return x;
}

static int bad;
static void check(const char *what, int ok) { printf("%-60s %s\n", what, ok ? "good" : "BAD"); bad |= !ok; }

static const char *debug(const char *command)
{
    static char answer[4096];
    while (!a7100_debug_command(&m, command)) usleep(10);
    while (!a7100_debug_answer(&m, answer, sizeof answer)) usleep(10);
    return answer;
}

int main(int argc, char **argv)
{
    pthread_t t[2];
    char text[100];
    FILE *f = argc == 2 ? fopen(argv[1], "rb") : 0;
    if (!f || fread(rom, 1, sizeof rom, f) != sizeof rom) { puts("usage: threads ROM"); return 2; }
    struct settings s = { .cpu = CPU_V30, .slow = 4.9152, .fast = 50, .ram = 768, .rom_file = rom, .wait_slow = 1 };
    a7100_init(&m, mem, &s, &the_link, &the_host, 0);
    pthread_create(&t[0], 0, kes, 0);
    pthread_create(&t[1], 0, cpu, 0);
    for (int i = 0; i < 2000 && !__atomic_load_n(&finished, __ATOMIC_ACQUIRE); i++) usleep(10000);
    snprintf(text, sizeof text, "brake, slow clock 4.9152 MHz: %.3f to %.3f MHz", low[0], high[0]);
    check(text, high[0] < 4.9152 * 1.01);                               /* never faster; slower if Linux takes the processor away */
    snprintf(text, sizeof text, "brake, fast clock 50 MHz: %.2f to %.2f MHz", low[1], high[1]);
    check(text, high[1] < 50 * 1.03);
    snprintf(text, sizeof text, "2000 blocks between CPU and KES, errors %d and %d", kes_errors, mem[0x20300] | mem[0x20301] << 8);
    check(text, finished && !kes_errors && !mem[0x20300] && mem[0x20302] == 0x0D);
    check("KES above the RAM reads FF, writes are lost", a7100_kes_read(&m, 0xC0000) == 0xFFFF && (a7100_kes_write(&m, 0xBFFFF, 0x1234, 1), mem[0xBFFFF] != 0x34));

    debug("h");
    usleep(1000);
    uint16_t n = a7100_kes_read(&m, 0x20304);
    uint32_t alive = m.alive;
    usleep(20000);
    check("debugger: stop", n == a7100_kes_read(&m, 0x20304) && m.dbg.mode == STOPPED);
    check("the sign of life goes on", m.alive != alive);
    debug("s 3");
    usleep(2000);
    check("one round of the loop with 3 steps", (uint16_t)(n + 1) == a7100_kes_read(&m, 0x20304) && m.dbg.mode == STOPPED);
    debug("r AX=1234");
    check("registers", strstr(debug("r"), "AX=1234") && strstr(debug("r"), "stopped"));
    debug("e 2000:304 FF FF");
    debug("w DS:304 2");
    debug("g");
    usleep(2000);
    check("bytes written, stop after a write", m.dbg.mode == STOPPED && a7100_kes_read(&m, 0x20304) == 0 && !strncmp(debug("d DS:304 2"), "20304  00 00", 12));
    debug("c");
    char brk[20];
    snprintf(brk, sizeof brk, "b F800:%04X", m.cpu.ip);
    debug(brk);
    debug("t 1");
    uint16_t ip = m.cpu.ip;
    debug("g");
    usleep(2000);
    check("breakpoint", m.dbg.mode == STOPPED && m.cpu.ip == ip && a7100_kes_read(&m, 0x20304) == 1);
    check("trace", strlen(debug("t")) == 3 * 10);
    debug("t 0");
    debug("c");
    debug("g");
    usleep(2000);
    check("go on without breakpoints", a7100_kes_read(&m, 0x20304) > 2 && !(m.cpu.attn & CPU_DEBUG));
    m.quit = 1;
    pthread_join(t[0], 0);
    pthread_join(t[1], 0);
    return bad;
}
