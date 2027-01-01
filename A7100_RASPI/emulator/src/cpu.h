/* Emulated CPU of the A7100: 8086 or V30, with counted clocks.
 *
 * No dependence on Linux, no global variables, no allocation. Everything outside of the CPU is reached over struct cpu_bus.
 * The memory is one array of 1 MiB that other threads (the KES over the FPGA) may read and write at the same time.
 * Flow: cpu_run() executes instructions until stop is set. It calls poll() whenever clk has reached limit; poll() looks at the interrupt
 * lines, waits for the real time (the brake) and sets the next limit. So the core never knows what time it is. */
#ifndef CPU_H
#define CPU_H

#include <stdint.h>

enum { AX, CX, DX, BX, SP, BP, SI, DI };
enum { ES, CS, SS, DS };
enum { CPU_8086, CPU_V30 };

#define CPU_ROM 0xF8000u                /* the ROM begins here, writes have no effect */

struct cpu;

struct cpu_bus {
    uint16_t (*in)(void *ctx, uint16_t port, int word);                 /* word: 16 bits at an even address, one bus cycle */
    void (*out)(void *ctx, uint16_t port, uint16_t value, int word);
    int (*inta)(void *ctx);                                             /* interrupt acknowledge: vector, or -1 if INTR has gone */
    void (*poll)(void *ctx);                                            /* clk has reached limit, or the CPU is halted */
    void (*halt)(void *ctx, int on);                                    /* HLT executed; the CPU goes on */
    void (*undefined)(void *ctx, int opcode);                           /* instruction that is not emulated, executed as NOP */
    void (*debug)(void *ctx);                                           /* before each instruction while CPU_DEBUG is set in attn */
    uint16_t (*slow_read)(void *ctx, uint32_t a, int word);             /* memory accesses while slow is set, ROM and hole included */
    void (*slow_write)(void *ctx, uint32_t a, uint16_t value, int word);
};

/* attn: something must be looked at before the next instruction */
#define CPU_INTR 1                      /* level of INTR */
#define CPU_NMI 2                       /* edge stored, cleared by the core when it is taken */
#define CPU_TF 4                        /* trap flag, used by the core */
#define CPU_SHADOW 8                    /* no interrupt before the next instruction, used by the core */
#define CPU_OLD 64                      /* old_if and old_tf count for this decision, used by the core */
#define CPU_DEBUG 16
#define CPU_STOP 32                     /* cpu_run() returns */

struct cpu {
    union { uint16_t w[8]; uint8_t b[16]; } r;                          /* little-endian host */
    uint16_t s[4], ip;
    /* flags, kept in the form in which they arise */
    uint32_t cf;                        /* 0 or 1 */
    uint32_t zr, pr;                    /* ZF = !zr, PF = parity of bits 0 to 7 of pr */
    uint32_t sr, ox, ax;                /* SF = bit 15 of sr, OF = bit 15 of ox, AF = bit 4 of ax */
    uint8_t tf, iflag, df;

    int type;                           /* CPU_8086 or CPU_V30 */
    volatile uint32_t attn;
    uint8_t halted, slow, trap, shadow_all, old_if, old_tf;     /* shadow_all: the shadow also holds back NMI and trap */
    uint8_t *mem;                       /* 1 MiB */
    uint32_t ram_top;                   /* end of the RAM; from here to the ROM every access is a time-out and reads 00, see cpu_set_ram() */
    uint32_t hole;                      /* size of this gap */

    /* time */
    int64_t clk, limit;
    int64_t timeout;                    /* clocks of a bus time-out */
    int w_ram, w_rom;                   /* wait states */
    int64_t busfree, room;              /* prefetch queue: end of the last bus cycle; since when there is room for a word */
    int qn, qlast, qodd;                /* bytes in the queue, of these from the last fetch; next fetch at an odd address */
    int mc;                             /* data cycles of this instruction */
    uint64_t insns;

    const struct cpu_bus *bus;
    void *ctx;
};

void cpu_init(struct cpu *c, int type, uint8_t *mem, const struct cpu_bus *bus, void *ctx);
void cpu_set_ram(struct cpu *c, uint32_t top);   /* up to F8000; only tests use 100000 = no ROM */
void cpu_reset(struct cpu *c);          /* registers as after RESET; memory, clk and settings stay */
void cpu_run(struct cpu *c);            /* until CPU_STOP is set in attn */
void cpu_step(struct cpu *c);           /* one instruction, with an interrupt before it if there is one */
uint16_t cpu_flags(const struct cpu *c);
void cpu_set_flags(struct cpu *c, uint16_t f);

static inline void cpu_raise(struct cpu *c, uint32_t bits) { __atomic_fetch_or(&c->attn, bits, __ATOMIC_RELAXED); }
static inline void cpu_clear(struct cpu *c, uint32_t bits) { __atomic_fetch_and(&c->attn, ~bits, __ATOMIC_RELAXED); }

#endif
