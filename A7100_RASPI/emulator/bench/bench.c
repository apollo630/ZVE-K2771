/* Measurements for the Raspberry Pi, one kind for each call. Normally called by measure.py. Times in ns */
#define _GNU_SOURCE
#include "../src/a7100.h"
#include <errno.h>
#include <fcntl.h>
#include <pthread.h>
#include <sched.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <time.h>
#include <unistd.h>

static int64_t now(void *x)
{
    struct timespec t;
    (void)x;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return t.tv_sec * 1000000000LL + t.tv_nsec;
}

static void die(const char *what) { perror(what); exit(1); }

static void place(int core, int fifo)   /* of this thread */
{
    cpu_set_t s;
    struct sched_param p = { .sched_priority = 50 };
    CPU_ZERO(&s);
    CPU_SET(core, &s);
    if (sched_setaffinity(0, sizeof s, &s)) die("core");
    if (fifo && sched_setscheduler(0, SCHED_FIFO, &p)) die("real-time priority (root needed)");
}

/* ---- pauses: how long is the program held up? */
#define STEPS 7
static const int64_t step[STEPS] = { 2000, 10000, 50000, 200000, 1000000, 4000000, 8000000 };
static const char *const step_name[STEPS] = { "2us", "10us", "50us", "200us", "1ms", "4ms", "8ms" };
struct pauses { int64_t n[STEPS], max, sum, t; };

static inline void pause_add(struct pauses *p, int64_t d)
{
    if (d < step[0]) return;
    for (int i = 0; i < STEPS && d >= step[i]; i++) p->n[i]++;
    p->sum += d;
    if (d > p->max) p->max = d;
}

static void pause_print(const struct pauses *p)
{
    printf("longest %.1f us, lost %.4f %%, longer than", p->max / 1e3, 100.0 * p->sum / p->t);
    for (int i = 0; i < STEPS; i++) printf(" %s: %lld", step_name[i], (long long)p->n[i]);
    puts("");
}

static void gaps(double seconds)
{
    struct pauses p = { .max = 0 };
    int64_t start = now(0), end = start + seconds * 1e9, t = start, u;
    while (t < end) { u = now(0); pause_add(&p, u - t); t = u; }
    p.t = t - start;
    pause_print(&p);
}

/* ---- GPIO registers. Only reads and writes of 0 to the set and clear registers, which change no pin */
static volatile uint32_t *gpio;
enum { SET0 = 0x1C / 4, CLR0 = 0x28 / 4, LEV0 = 0x34 / 4 };

static void gpio_open(int dummy)
{
    static uint32_t none[1024];
    if (dummy) { gpio = none; return; }
    int f = open("/dev/gpiomem", O_RDWR | O_SYNC);
    if (f < 0) die("/dev/gpiomem");
    gpio = mmap(0, 4096, PROT_READ | PROT_WRITE, MAP_SHARED, f, 0);
    if (gpio == MAP_FAILED) die("mmap");
}

static void gpio_times(double seconds)
{
    static const char *const name[] = { "read", "write", "read cycle (2 writes, read, write)", "write cycle (3 writes)", "read after read, each timed" };
    enum { N = 1000 };
    for (int k = 0; k < 5; k++) {
        int64_t end = now(0) + seconds / 5 * 1e9, t = now(0), u, best = INT64_MAX, worst = 0, sum = 0, n = 0;
        uint32_t x = 0;
        while (t < end) {
            switch (k) {
            case 0: for (int i = 0; i < N; i++) x += gpio[LEV0]; break;
            case 1: for (int i = 0; i < N; i++) gpio[SET0] = 0; x += gpio[LEV0]; break;     /* the read waits until the writes are done */
            case 2: for (int i = 0; i < N; i++) { gpio[SET0] = 0; gpio[CLR0] = 0; x += gpio[LEV0]; gpio[SET0] = 0; } break;
            case 3: for (int i = 0; i < N; i++) { gpio[SET0] = 0; gpio[CLR0] = 0; gpio[SET0] = 0; } x += gpio[LEV0]; break;
            case 4: {
                int64_t a = now(0), b;
                for (int i = 0; i < N; i++) { x += gpio[LEV0]; __asm__ volatile("" ::: "memory"); b = now(0); if (b - a > worst) worst = b - a; a = b; }
            } }
            u = now(0);
            if (u - t < best) best = u - t;
            sum += u - t;
            n++;
            t = u;
        }
        printf("%-36s average %.1f ns, best 1000: %.1f ns each", name[k], (double)sum / n / N, (double)best / N);
        if (k == 4) printf(", longest single one with the clock read %lld ns", (long long)worst);
        printf("%s\n", x == 1 ? " " : "");
    }
}

/* ---- an order from one core to another and the answer */
static struct { int a __attribute__((aligned(64))); int b __attribute__((aligned(64))); } hand;
static int hand_core, hand_fifo;

static void *hand_back(void *x)
{
    place(hand_core, hand_fifo);
    for (int i = 1, v; ; i++) {
        while ((v = __atomic_load_n(&hand.a, __ATOMIC_ACQUIRE)) != i) if (v < 0) return x;
        __atomic_store_n(&hand.b, i, __ATOMIC_RELEASE);
    }
}

static void handover(double seconds, int other, int fifo)
{
    pthread_t t;
    hand_core = other;
    hand_fifo = fifo;
    if (pthread_create(&t, 0, hand_back, 0)) die("thread");
    usleep(50000);
    int64_t start = now(0), end = start + seconds * 1e9;
    int i = 0;
    while (now(0) < end)
        for (int k = 0; k < 1000; k++) {
            __atomic_store_n(&hand.a, ++i, __ATOMIC_RELEASE);
            while (__atomic_load_n(&hand.b, __ATOMIC_ACQUIRE) != i) ;
        }
    printf("%.1f ns for the way there and back\n", (double)(now(0) - start) / i);
    __atomic_store_n(&hand.a, -1, __ATOMIC_RELEASE);
    pthread_join(t, 0);
}

/* ---- the emulator */
#define KINDS 8
static const char *const kind[KINDS] = { "", "copy blocks", "arithmetic", "multiply, divide", "calls of a compiler", "words in 512 KByte", "sort", "checksum, table" };
static struct a7100 m;
static uint8_t mem[0x100000] __attribute__((aligned(4096))), rom[32768];
static struct { int64_t t, clk; uint64_t insns; } sum[KINDS], from;
static int mark, braked;
static int64_t stop_at, polls, late_max, late_1ms;
static uint64_t first_insns;
static int64_t first_t, first_clk;
static struct pauses run_pauses;
static int64_t last_poll;

static void finish(void)
{
    m.quit = 1;
    if (!braked) {
        int64_t t = 0, clk = 0;
        uint64_t n = 0;
        printf("%-22s %14s %14s\n", "program", "million instr/s", "like a V30 MHz");
        for (int i = 1; i < KINDS; i++) {
            if (!sum[i].t) continue;
            if (i == 1) printf("%-22s %14s %14.0f\n", kind[i], "-", sum[i].clk * 1e3 / sum[i].t);      /* only a few, very long ones */
            else printf("%-22s %14.1f %14.0f\n", kind[i], sum[i].insns * 1e3 / sum[i].t, sum[i].clk * 1e3 / sum[i].t);
            if (i == 1) continue;
            t += sum[i].t; clk += sum[i].clk; n += sum[i].insns;
        }
        printf("%-22s %14.1f %14.0f\n", "all without copying", n * 1e3 / t, clk * 1e3 / t);
    } else {
        int64_t t = now(0) - first_t;
        printf("%.3f MHz of %.3f MHz, %.1f million instr/s, %lld looks at the clock, %lld of them more than 1 ms late, latest %.1f us\n", (m.cpu.clk - first_clk) * 1e3 / t,
               m.set.fast, (m.cpu.insns - first_insns) * 1e3 / t, (long long)polls, (long long)late_1ms, late_max / 1e3);
    }
}

static int io_read(void *x, uint16_t p, int w, uint16_t *v) { (void)x; (void)p; (void)w; *v = 0; return LINK_OK; }
static int io_write(void *x, uint16_t p, int w, uint16_t v)
{
    (void)x; (void)w;
    if (p != 0x300) return LINK_OK;
    int64_t t = now(0);
    if (!first_t) { first_t = t; first_insns = m.cpu.insns; first_clk = m.cpu.clk; stop_at += t; polls = late_max = late_1ms = 0; }
    if (v) {
        if (v == 1 && t > stop_at && !m.quit) finish();
        mark = v;
        from.clk = m.cpu.clk;
        from.insns = m.cpu.insns;
        from.t = now(0);
    } else if (mark) {
        sum[mark].t += t - from.t;
        sum[mark].clk += m.cpu.clk - from.clk;
        sum[mark].insns += m.cpu.insns - from.insns;
    }
    if (!braked) m.step_clocks = 200;   /* look at the interrupts as often as at 200 MHz */
    return LINK_OK;
}
static int mem_read(void *x, uint32_t a, int w, uint16_t *v) { (void)x; (void)a; (void)w; *v = 0; return LINK_OK; }
static int intack(void *x, uint8_t *v) { (void)x; (void)v; return LINK_NO_REQUEST; }
static void nothing(void *x) { (void)x; }
static unsigned levels(void *x)
{
    if (braked) {                       /* how far is the CPU behind its clock? */
        int64_t late = now(x) - m.base - (int64_t)((m.cpu.clk - m.base_clk) * m.period);
        int64_t t = now(x), gap = last_poll ? t - last_poll : 0;
        last_poll = t;
        if (gap > late) late = gap;     /* the emulator forgives more than 200 us of delay */
        polls++;
        if (late > late_max) late_max = late;
        late_1ms += late > 1000000;
    }
    return 0;
}
static void clear(void *x, unsigned b) { (void)x; (void)b; }
static void wait(void *x, int64_t until) { while (now(x) < until) ; }
static const struct link the_link = { io_read, io_write, mem_read, intack, nothing, nothing, levels, clear };
static const struct host the_host = { .now = now, .wait = wait, .idle = nothing };

static void emulate(const char *file, double seconds, double mhz)
{
    FILE *f = fopen(file, "rb");
    if (!f || fread(rom, 1, sizeof rom, f) != sizeof rom) die(file);
    fclose(f);
    braked = mhz > 0;
    struct settings s = { .cpu = CPU_V30, .slow = braked ? mhz : 20000, .fast = braked ? mhz : 20000, .ram = 768, .rom_file = rom };
    stop_at = seconds * 1e9;
    a7100_init(&m, mem, &s, &the_link, &the_host, 0);
    a7100_run(&m);
}

/* ---- like the link thread: looks at the GPIO register all the time */
static void poller(double seconds)
{
    int64_t start = now(0), end = start + seconds * 1e9, t = start, u;
    uint32_t x = 0;
    while (t < end) { x += gpio[LEV0]; u = now(0); pause_add(&run_pauses, u - t); t = u; }
    run_pauses.t = t - start;
    pause_print(&run_pauses);
    if (x == 1) puts("");
}

/* ---- load for the other cores: memory, and files on the card */
static void load(double seconds, const char *file)
{
    enum { SIZE = 32 << 20, PART = 1 << 20 };
    char *a = malloc(SIZE), *b = malloc(SIZE);
    int64_t end = now(0) + seconds * 1e9, next = 0;
    int f = file ? open(file, O_RDWR | O_CREAT | O_TRUNC, 0600) : -1;
    if (!a || !b || file && f < 0) die(file ? file : "memory");
    memset(a, 1, SIZE);
    for (int i = 0; now(0) < end; i++) {
        memcpy(b, a, SIZE);
        memcpy(a, b, SIZE);
        if (f >= 0 && now(0) > next) {  /* 1 MByte every second, always the same 16 MByte */
            next = now(0) + 1000000000;
            static int part;
            if (pwrite(f, a, PART, (off_t)(part++ & 15) * PART) != PART || fsync(f)) die(file);
        }
    }
    if (f >= 0) { close(f); unlink(file); }
}

int main(int argc, char **argv)
{
    int core = -1, fifo = 0, dummy = 0, i = 1;
    for (; i < argc && !strncmp(argv[i], "--", 2); i++) {
        if (!strcmp(argv[i], "--core") && i + 1 < argc) core = atoi(argv[++i]);
        else if (!strcmp(argv[i], "--fifo")) fifo = 1;
        else if (!strcmp(argv[i], "--dummy")) dummy = 1;
        else argc = 0;
    }
    const char *what = i < argc ? argv[i] : "";
    double seconds = i + 1 < argc ? atof(argv[i + 1]) : 0;
    const char *a = i + 2 < argc ? argv[i + 2] : 0, *b = i + 3 < argc ? argv[i + 3] : 0;
    if (mlockall(MCL_CURRENT | MCL_FUTURE) && fifo) die("mlockall");
    if (core >= 0) place(core, fifo);
    if (seconds > 0 && !strcmp(what, "gaps")) gaps(seconds);
    else if (seconds > 0 && !strcmp(what, "gpio")) { gpio_open(dummy); gpio_times(seconds); }
    else if (seconds > 0 && !strcmp(what, "poller")) { gpio_open(dummy); poller(seconds); }
    else if (seconds > 0 && !strcmp(what, "handover") && a) handover(seconds, atoi(a), fifo);
    else if (seconds > 0 && !strcmp(what, "speed") && a) emulate(a, seconds, b ? atof(b) : 0);
    else if (seconds > 0 && !strcmp(what, "load")) load(seconds, a);
    else {
        puts("usage: bench [--core N] [--fifo] [--dummy] gaps|gpio|poller|load [FILE]|handover OTHER_CORE|speed ROM [MHZ]   with SECONDS after the first word\n"
             "  --fifo   real-time priority 50      --dummy  ordinary memory in place of the GPIO registers");
        return 2;
    }
    return 0;
}
