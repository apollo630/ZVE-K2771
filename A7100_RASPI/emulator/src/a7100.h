/* The A7100 around the emulated CPU: ports, clock switch, brake, interrupts, parity registers, ROM and RAM. Rules: A7100_RASPI/interfaces.md */
#ifndef A7100_H
#define A7100_H

#include "cpu.h"
#include "link.h"

/* What the surrounding program does for the emulator. Times in ns; now() never goes back */
struct host {
    int64_t (*now)(void *ctx);
    void (*wait)(void *ctx, int64_t until);                     /* short, exact: the brake */
    void (*idle)(void *ctx);                                    /* CPU halted: until something may have happened */
    uint16_t (*ide_in)(void *ctx, uint16_t port, int word);     /* E010 to E02F, even addresses; word only for the data register E010 */
    void (*ide_out)(void *ctx, uint16_t port, uint16_t v, int word);
    void (*ide_reset)(void *ctx);
    void (*console)(void *ctx, uint8_t c);                      /* every character for the terminal card */
    int (*power_off)(void *ctx);                                /* close the images. 1: done, 0: a7100_power_off_ready() follows */
    uint32_t (*seconds)(void *ctx);                             /* since 1970 */
    void (*log)(void *ctx, const char *text);
};

enum clock_mode { CLOCK_PROGRAM, CLOCK_SLOW, CLOCK_FAST };
enum rom_source { ROM_FILE, ROM_EPROM };

struct settings {
    int cpu;                            /* CPU_8086, CPU_V30 */
    double slow, fast;                  /* MHz */
    enum clock_mode clock;
    uint32_t ram;                       /* KByte: 128 to 896 in steps of 128, or 992 */
    int parity;                         /* emulated parity error registers at 0000, 0002 and 0040 */
    enum rom_source rom;
    const uint8_t *rom_file;            /* 32 KByte */
    int wait_slow, wait_fast;           /* wait states of the memory at both clocks */
};

#define MAX_BREAKS 16
#define TRACE 1024                      /* a power of 2 */

enum debug_mode { RUNNING, STEPPING, STOPPED };

struct debugger {
    enum debug_mode mode;
    int steps;
    struct { uint32_t a; } brk[MAX_BREAKS];
    int breaks;
    struct { uint32_t a, n; } watch[MAX_BREAKS];                /* writes */
    int watches, hit;
    int trace_on; unsigned trace_n;
    uint32_t trace[TRACE];                                      /* CS << 16 | IP */
    /* one command of another thread */
    int state;                                                  /* 0 free, 1 command, 2 answer */
    char command[256], answer[4096];
};

struct a7100 {
    struct cpu cpu;
    struct settings set, wanted;        /* wanted is taken over at a reset */
    const struct link *link;
    const struct host *host;
    void *ctx;

    /* time: clk at base_clk was the time base */
    int64_t base, base_clk, waited;
    double period;                      /* ns per clock */
    int fast, step_clocks;
    volatile uint32_t alive;            /* counts while the CPU thread works, halted or not */
    volatile int quit;
    int reset;

    /* observed chips */
    struct { uint8_t icw2, icw3, icw4, mask, isr, read_isr; int init; } pic;    /* isr: real levels in service */
    struct { uint8_t mode, a, c; } ppi;
    struct { uint8_t cmd; int phase, sync; } usart;
    int64_t kes_reset;                  /* time of the last write of 02 to 0100, or -1 */
    int led_halt;                       /* the LED RUN shows HALT */
    volatile int off;                   /* 1: switching off waits for the images, 2: ready */

    /* keys from the browser. put: other threads, get: CPU thread */
    volatile uint8_t key[64];
    volatile unsigned key_put, key_get, break_put, break_get;
    struct { uint8_t data, ready, request, brk, brk_request, service; int64_t next, brk_end; } in;

    struct { uint8_t inv[4], err[4], irq[4]; int level, wrong; uint8_t bad[CPU_ROM / 8]; } par;
    int time_n; uint32_t time;          /* port E136 */
    volatile uint8_t status;            /* port E138 */
    unsigned ram_log;

    struct debugger dbg;
};

void a7100_init(struct a7100 *m, uint8_t *mem, const struct settings *s, const struct link *l, const struct host *h, void *ctx);
void a7100_run(struct a7100 *m);        /* until quit is set */

/* for other threads */
int a7100_key(struct a7100 *m, uint8_t c);              /* 0: no room */
void a7100_break(struct a7100 *m);
void a7100_power_off_ready(struct a7100 *m);
uint16_t a7100_kes_read(struct a7100 *m, uint32_t a);   /* the word that begins at a, also at an odd address */
void a7100_kes_write(struct a7100 *m, uint32_t a, uint16_t v, int word);
/* Debugger: one command as text, and later its answer. Both return 0 if the other side is not ready. The commands are listed in debug.c */
int a7100_debug_command(struct a7100 *m, const char *command);
int a7100_debug_answer(struct a7100 *m, char *answer, int size);

/* ROM V1.1 needs its own values; the others stay */
#define V11_CRC 0xE315C013              /* CRC-32 of the 32 KByte */
int a7100_is_v11(const uint8_t *rom);
void a7100_v11(struct settings *s);

/* between a7100.c and debug.c */
int a7100_reset_due(struct a7100 *m);   /* a reset has come: 1, and cpu_run() will return */
void a7100_resume(struct a7100 *m);     /* the CPU goes on after a stop: no time to catch up */
void a7100_slow(struct a7100 *m);
void debug_instruction(struct a7100 *m);
void debug_poll(struct a7100 *m);
void debug_update(struct a7100 *m);

#endif
