/* Emulated CPU of the A7100: 8086 or V30, see cpu.h.
 *
 * Registers, memory and flags are checked against recordings of a real V20 and a real 8086 (test/recorded.c).
 * Clocks: the prefetch queue, every bus cycle with its wait states and the clock counts of the data sheets. The rules for the V30 come from
 * measurements on the machine (A7100_V30IDE/sim/README.md), those for the 8086 are compared with the recordings. */
#include "cpu.h"
#include <string.h>

typedef uint8_t u8;
typedef uint16_t u16;
typedef uint32_t u32;
typedef int8_t s8;
typedef int16_t s16;
typedef int32_t s32;

#define LIKELY(x) __builtin_expect(!!(x), 1)
#define UNLIKELY(x) __builtin_expect(!!(x), 0)
#define INLINE static inline __attribute__((always_inline))
#define SLOW static __attribute__((noinline))

#define W(n) c->r.w[n]
#define B(n) c->r.b[((n) & 3) * 2 + ((n) >> 2 & 1)]
#define AL c->r.b[0]
#define AH c->r.b[1]
#define CL c->r.b[2]
#define V30 (c->type == CPU_V30)

/* ------------------------------------------------------------------ bus cycles and the prefetch queue
   The queue is followed as a number of bytes. All bytes except those of the last fetch have arrived, the last fetch ends at busfree */
INLINE void fetch(struct cpu *c, int64_t at, int w)
{
    int n = c->qodd ? 1 : 2;
    c->busfree = (c->busfree > at ? c->busfree : at) + 4 + w;
    c->qodd = 0;
    c->qlast = n;
    c->qn += n;
}

INLINE int code_waits(struct cpu *c) { return c->s[CS] >= 0xF000 ? c->w_rom : c->w_ram; }

INLINE void prefetch(struct cpu *c)
{
    if (c->qn <= 4 && c->busfree < c->clk && c->room < c->clk) {
        int w = code_waits(c);
        do fetch(c, c->room, w); while (c->qn <= 4 && c->busfree < c->clk);
    }
}

INLINE void take(struct cpu *c, int n)  /* the CPU takes n bytes of code */
{
    prefetch(c);
    while (UNLIKELY(c->qn < n)) {       /* the queue is empty on the way */
        if (c->qn && c->busfree > c->clk) c->clk = c->busfree;
        n -= c->qn;
        c->qn = 0;
        fetch(c, c->clk, code_waits(c));
    }
    if (c->qn - n < c->qlast && c->busfree > c->clk)
        c->clk = c->busfree;
    if (c->qn > 4 && c->qn - n <= 4)
        c->room = c->clk;
    c->qn -= n;
}

INLINE void flush(struct cpu *c) { c->qn = c->qlast = 0; c->qodd = c->ip & 1; c->room = c->clk; }

INLINE void cycle(struct cpu *c, int w) /* a data cycle waits for the fetch that has begun */
{
    prefetch(c);
    if (c->busfree > c->clk)
        c->clk = c->busfree;
    c->busfree = c->clk += 4 + w;
}

INLINE u32 linear(u16 seg, u16 off) { return (((u32)seg << 4) + off) & 0xFFFFF; }

SLOW u16 hole_read(struct cpu *c, u32 a, int word)
{
    if (c->slow) return c->bus->slow_read(c->ctx, a, word);
    c->clk += c->timeout;               /* nobody answers */
    return 0;
}

SLOW void hole_write(struct cpu *c, u32 a, u16 v, int word)
{
    if (c->slow) c->bus->slow_write(c->ctx, a, v, word);
    else if (a < CPU_ROM) c->clk += c->timeout;
}

/* The accesses are single ones for the processor of the Raspberry Pi, too: a word at an even address is never torn for the other thread */
INLINE u16 get16(const u8 *p) { return __atomic_load_n((const u16 *)p, __ATOMIC_RELAXED); }

INLINE u8 rd8(struct cpu *c, u16 seg, u16 off)
{
    u32 a = linear(seg, off);
    cycle(c, a >= CPU_ROM ? c->w_rom : c->w_ram);
    c->mc++;
    if (UNLIKELY(c->slow || a - c->ram_top < c->hole)) return hole_read(c, a, 0);
    return c->mem[a];
}

INLINE u16 rd16(struct cpu *c, u16 seg, u16 off)
{
    u32 a = linear(seg, off);
    int w = a >= CPU_ROM ? c->w_rom : c->w_ram;
    cycle(c, w);
    c->mc++;
    if (LIKELY(!(a & 1))) {
        if (UNLIKELY(c->slow || a - c->ram_top < c->hole)) return hole_read(c, a, 1);
        return get16(c->mem + a);
    }
    cycle(c, w);
    u32 b = linear(seg, off + 1);
    if (UNLIKELY(c->slow || a - c->ram_top < c->hole || b - c->ram_top < c->hole)) {
        u8 l = hole_read(c, a, 0);
        return l | hole_read(c, b, 0) << 8;
    }
    return c->mem[a] | c->mem[b] << 8;
}

INLINE void wr8(struct cpu *c, u16 seg, u16 off, u8 v)
{
    u32 a = linear(seg, off);
    cycle(c, a >= CPU_ROM ? c->w_rom : c->w_ram);
    c->mc++;
    if (UNLIKELY(c->slow || a >= c->ram_top)) { hole_write(c, a, v, 0); return; }
    c->mem[a] = v;
}

INLINE void wr16(struct cpu *c, u16 seg, u16 off, u16 v)
{
    u32 a = linear(seg, off);
    int w = a >= CPU_ROM ? c->w_rom : c->w_ram;
    cycle(c, w);
    c->mc++;
    if (LIKELY(!(a & 1))) {
        if (UNLIKELY(c->slow || a >= c->ram_top)) { hole_write(c, a, v, 1); return; }
        __atomic_store_n((u16 *)(c->mem + a), v, __ATOMIC_RELAXED);
        return;
    }
    cycle(c, w);
    u32 b = linear(seg, off + 1);
    if (UNLIKELY(c->slow || a >= c->ram_top || b >= c->ram_top)) {
        hole_write(c, a, v, 0);
        hole_write(c, b, v >> 8, 0);
        return;
    }
    c->mem[a] = v;
    c->mem[b] = v >> 8;
}

INLINE void push(struct cpu *c, u16 v) { W(SP) -= 2; wr16(c, c->s[SS], W(SP), v); }
INLINE u16 pop(struct cpu *c) { u16 v = rd16(c, c->s[SS], W(SP)); W(SP) += 2; return v; }

/* Ports of the board and of the system bus. The time of the real cycle is not known here; poll() follows the real time */
static u16 port_in(struct cpu *c, u16 p, int w)
{
    cycle(c, c->w_rom);
    c->mc++;
    c->limit = c->clk;                  /* look at the interrupts again after every port */
    if (!w) return c->bus->in(c->ctx, p, 0) & 0xFF;
    if (!(p & 1)) return c->bus->in(c->ctx, p, 1);
    u8 l = c->bus->in(c->ctx, p, 0);
    cycle(c, c->w_rom);
    return l | (c->bus->in(c->ctx, p + 1, 0) & 0xFF) << 8;
}

static void port_out(struct cpu *c, u16 p, u16 v, int w)
{
    cycle(c, c->w_rom);
    c->mc++;
    c->limit = c->clk;
    if (!w) { c->bus->out(c->ctx, p, v & 0xFF, 0); return; }
    if (!(p & 1)) { c->bus->out(c->ctx, p, v, 1); return; }
    c->bus->out(c->ctx, p, v & 0xFF, 0);
    cycle(c, c->w_rom);
    c->bus->out(c->ctx, p + 1, v >> 8, 0);
}

/* ------------------------------------------------------------------ flags and arithmetic */
#define CF_ (c->cf)
#define ZF_ (!c->zr)
#define SF_ (c->sr >> 15 & 1)
#define OF_ (c->ox >> 15 & 1)
#define AF_ (c->ax >> 4 & 1)
#define PF_ (!__builtin_parity(c->pr & 0xFF))

uint16_t cpu_flags(const struct cpu *c)
{
    return CF_ | 2 | PF_ << 2 | AF_ << 4 | ZF_ << 6 | SF_ << 7 | c->tf << 8 | c->iflag << 9 | c->df << 10 | OF_ << 11 | 0xF000;
}

INLINE void set_low_flags(struct cpu *c, u8 f)
{
    c->cf = f & 1;
    c->pr = f & 4 ? 0 : 1;
    c->ax = f;
    c->zr = !(f & 0x40);
    c->sr = (u32)f << 8;
}

void cpu_set_flags(struct cpu *c, uint16_t f)
{
    set_low_flags(c, f);
    c->tf = f >> 8 & 1;
    c->iflag = f >> 9 & 1;
    c->df = f >> 10 & 1;
    c->ox = (u32)f << 4;
    if (c->tf) cpu_raise(c, CPU_TF);
}

INLINE u32 result(struct cpu *c, u32 v, int w)
{
    v &= w ? 0xFFFF : 0xFF;
    c->zr = c->pr = v;
    c->sr = w ? v : v << 8;
    return v;
}

INLINE u32 add(struct cpu *c, u32 a, u32 b, u32 carry, int w)
{
    u32 v = a + b + carry, o = (a ^ v) & (b ^ v);
    c->cf = v >> (w ? 16 : 8) & 1;
    c->ax = a ^ b ^ v;
    c->ox = w ? o : o << 8;
    return result(c, v, w);
}

INLINE u32 sub(struct cpu *c, u32 a, u32 b, u32 carry, int w)
{
    u32 v = a - b - carry, o = (a ^ b) & (a ^ v);
    c->cf = v >> 31;
    c->ax = a ^ b ^ v;
    c->ox = w ? o : o << 8;
    return result(c, v, w);
}

INLINE u32 logic(struct cpu *c, u32 v, int w) { c->cf = c->ox = c->ax = 0; return result(c, v, w); }

INLINE u32 alu(struct cpu *c, int op, u32 a, u32 b, int w)
{
    switch (op) {
    case 0: return add(c, a, b, 0, w);
    case 1: return logic(c, a | b, w);
    case 2: return add(c, a, b, c->cf, w);
    case 3: return sub(c, a, b, c->cf, w);
    case 4: return logic(c, a & b, w);
    case 6: return logic(c, a ^ b, w);
    default: return sub(c, a, b, 0, w);
    }
}

INLINE u32 inc(struct cpu *c, u32 a, int w) { u32 f = c->cf, v = add(c, a, 1, 0, w); c->cf = f; return v; }
INLINE u32 dec(struct cpu *c, u32 a, int w) { u32 f = c->cf, v = sub(c, a, 1, 0, w); c->cf = f; return v; }

static u32 shift(struct cpu *c, int op, u32 v, int n, int w)
{
    u32 h = w ? 0x8000 : 0x80, m = w ? 0xFFFF : 0xFF, old, f = c->cf, o;
    if (!n)
        return v;
    if (op == 6 && !V30) {              /* SETMO of the 8086 */
        c->cf = c->ox = c->ax = 0;
        return result(c, m, w);
    }
    do {
        old = v;
        switch (op) {
        case 0: f = (v & h) != 0; v = v << 1 | f; break;
        case 1: f = v & 1; v = v >> 1 | (f ? h : 0); break;
        case 2: { u32 t = f; f = (v & h) != 0; v = v << 1 | t; break; }
        case 3: { u32 t = f; f = v & 1; v = v >> 1 | (t ? h : 0); break; }
        case 5: f = v & 1; v >>= 1; break;
        case 7: f = v & 1; v = v >> 1 | (v & h); break;
        default: f = (v & h) != 0; v <<= 1;
        }
        v &= m;
    } while (--n);
    c->cf = f;
    o = old ^ v;
    c->ox = w ? o : o << 8;
    if (op >= 4) {
        c->ax = op == 5 || op == 7 || V30 ? 0 : v;                        /* left: as an addition of the value to itself */
        result(c, v, w);
    }
    return v;
}

/* ------------------------------------------------------------------ interrupts */
static void interrupt(struct cpu *c, int n, int clocks)
{
    u16 to = 0, seg = 0, f = cpu_flags(c);
    if (!V30) { to = rd16(c, 0, n * 4); seg = rd16(c, 0, n * 4 + 2); }  /* the 8086 reads the vector first */
    push(c, f);
    c->iflag = c->tf = 0;
    push(c, c->s[CS]);
    push(c, c->ip);
    if (V30) { to = rd16(c, 0, n * 4); seg = rd16(c, 0, n * 4 + 2); }
    c->ip = to;
    c->s[CS] = seg;
    c->clk += clocks;
    flush(c);
}

/* ------------------------------------------------------------------ multiplication and division */
/* negate: the 8086 inverts the sign of the product if the instruction has a REP prefix */
SLOW void multiply(struct cpu *c, u32 m, int w, int sign, int negate)
{
    u32 hi, lo;
    if (w) {
        u32 p = sign ? (u32)((s32)(s16)W(AX) * (s16)m) : (u32)W(AX) * m;
        if (negate) p = -p;
        W(AX) = lo = p & 0xFFFF; W(DX) = hi = p >> 16;
    } else {
        u32 p = sign ? (u32)((s32)(s8)AL * (s8)m) : (u32)AL * m;
        p = (negate ? -p : p) & 0xFFFF;
        W(AX) = p; lo = p & 0xFF; hi = p >> 8;
    }
    u32 top = w ? 0x8000 : 0x80, mask = w ? 0xFFFF : 0xFF;
    c->cf = sign ? hi != (lo & top ? mask : 0) : hi != 0;
    c->ox = c->cf << 15;
    if (V30) return;                    /* the other flags: see the recordings */
    c->ax = 0;                          /* 8086: undefined flags as in the recordings */
    if (sign) {
        if (lo & top && (hi & 15) == 15) c->ax = 0x10;
        hi = (hi + (lo & top ? 1 : 0)) & mask;
    }
    result(c, hi, w);
}

/* The division of the 8086 sets the undefined flags by the last comparison of its microcode. Returns 0 for a divide error, -1 if it is found
   only at the end.
   After Daniel Balsom's description in SingleStepTests/8086 (MIT license) */
SLOW int divide_8086(struct cpu *c, u32 b, int w, int sign, int negate)
{
    u32 bits = w ? 16 : 8, radix = 1u << bits, top = radix >> 1, mask = radix - 1;
    u32 a = w ? (u32)W(DX) << 16 | W(AX) : W(AX);
    int na = 0, nb = 0;
    if (sign) {
        na = w ? a >> 31 : a >> 15 & 1;
        nb = (b & top) != 0;
        if (na) a = w ? -a : -a & 0xFFFF;
        if (nb) b = radix - b;
    }
    u32 rest = a >> bits, lhs = rest, q = 0;
    if (rest >= b) { sub(c, lhs, b, 0, w); return 0; }
    for (int i = bits - 1; i >= 0; i--) {
        u32 t = 2 * rest + (a >> i & 1);
        if (t < radix) lhs = t;
        q <<= 1;
        if (t >= b) { rest = t - b; q |= 1; } else rest = t;
    }
    sub(c, lhs, b, 0, w);
    c->cf = q < top;
    if (sign) {
        if (q >= top) return -1;
        c->cf = c->ox = 0;
        if (na ^ nb ^ negate) q = -q & mask;
        if (na) rest = -rest & mask;
    }
    if (w) { W(AX) = q; W(DX) = rest; } else { AL = q; AH = rest; }
    return 1;
}

SLOW int divide_v30(struct cpu *c, u32 b, int w, int sign)
{
    if (!sign) {
        u32 a = w ? (u32)W(DX) << 16 | W(AX) : W(AX);
        if (!b || a / b > (w ? 0xFFFF : 0xFF)) return 0;
        if (w) { W(AX) = a / b; W(DX) = a % b; } else { AL = a / b; AH = a % b; }
        return 1;
    }
    int64_t a = w ? (s32)((u32)W(DX) << 16 | W(AX)) : (s16)W(AX), d = w ? (s16)b : (s8)b, lim = w ? 32767 : 127;
    if (!d || a / d > lim || a / d < -lim) return 0;
    if (w) { W(AX) = a / d; W(DX) = a % d; } else { AL = a / d; AH = a % d; }
    return 1;
}

/* ------------------------------------------------------------------ instructions
   N(v30, 8086) sets the clocks of the instruction as in the data sheets; they contain 4 clocks for each data cycle */
#define N(nec, intel) (n = V30 ? (nec) : (intel))
#define CODE8() (c->mem[linear(c->s[CS], c->ip++)])
#define CODE16() (c->ip += 2, c->mem[linear(c->s[CS], c->ip - 2)] | c->mem[linear(c->s[CS], c->ip - 1)] << 8)
#define TAKE() (take(c, (u16)(c->ip - taken)), taken = c->ip)

/* A jump that is taken. V30, measured with LOOP on the machine: a fetch that has begun is finished, the fetch at the new address begins six
   clocks later */
INLINE void jump(struct cpu *c, u16 to, int clocks)
{
    int rest = clocks - 4 * c->mc - (V30 ? 10 : 4);
    if (V30) {
        prefetch(c);
        if (rest > 0) c->clk += rest;
        c->clk = (c->busfree > c->clk ? c->busfree : c->clk) + 6;
    } else {
        if (!c->mc) {                   /* a fetch that has begun 7 clocks before the jump holds it up */
            c->clk += rest - 7;
            prefetch(c);
            rest = 7;
            if (c->busfree > c->clk + 1) rest = c->busfree + 6 - c->clk;
        }
        if (rest > 0) c->clk += rest;
    }
    c->ip = to;
    flush(c);
}

struct operand { u16 seg, off; u8 reg, rm, mem, ea; };

/* ea: clocks of the 8086 for the address */
static const u8 ea_clocks[3][8] = { { 7, 8, 8, 7, 5, 5, 6, 5 }, { 11, 12, 12, 11, 9, 9, 9, 9 }, { 11, 12, 12, 11, 9, 9, 9, 9 } };

INLINE struct operand modrm(struct cpu *c, int over)
{
    struct operand o;
    u8 m = CODE8();
    o.reg = m >> 3 & 7;
    o.rm = m & 7;
    o.mem = m < 0xC0;
    o.seg = o.off = o.ea = 0;
    if (!o.mem)
        return o;
    int seg = DS, mod = m >> 6;
    u16 a;
    switch (o.rm) {
    case 0: a = W(BX) + W(SI); break;
    case 1: a = W(BX) + W(DI); break;
    case 2: a = W(BP) + W(SI); seg = SS; break;
    case 3: a = W(BP) + W(DI); seg = SS; break;
    case 4: a = W(SI); break;
    case 5: a = W(DI); break;
    case 6: if (mod) { a = W(BP); seg = SS; } else a = CODE16(); break;
    default: a = W(BX);
    }
    if (mod == 1) a += (s8)CODE8();
    else if (mod == 2) a += CODE16();
    o.off = a;
    o.seg = c->s[over >= 0 ? over : seg];
    o.ea = ea_clocks[mod][o.rm];
    return o;
}

#define GET(w) (o.mem ? (w) ? rd16(c, o.seg, o.off) : rd8(c, o.seg, o.off) : (w) ? W(o.rm) : B(o.rm))
#define PUT(w, v) do { u32 v_ = (v); if (o.mem) { if (w) wr16(c, o.seg, o.off, v_); else wr8(c, o.seg, o.off, v_); } \
        else if (w) W(o.rm) = v_; else B(o.rm) = v_; } while (0)
#define MEM(rv, mv) (o.mem ? (mv) : (rv))
#define EA(rv, mv) (o.mem ? (mv) + o.ea : (rv))
#define MODRM() (o = modrm(c, over), TAKE())

INLINE int condition(struct cpu *c, int op)
{
    int t;
    switch (op >> 1 & 7) {
    case 0: t = OF_; break;
    case 1: t = CF_; break;
    case 2: t = ZF_; break;
    case 3: t = CF_ | ZF_; break;
    case 4: t = SF_; break;
    case 5: t = PF_; break;
    case 6: t = SF_ ^ OF_; break;
    default: t = (SF_ ^ OF_) | ZF_;
    }
    return t ^ (op & 1);
}

/* One step of a string instruction; returns its clocks with REP, without the first 9 */
INLINE int string_step(struct cpu *c, int op, int over, int swap)
{
    int w = op & 1, d = c->df ? -(1 << w) : 1 << w;
    u16 src = c->s[over >= 0 ? over : DS];
    u32 a, b;
    switch (op & 0xFE) {
    case 0xA4:
        if (w) wr16(c, c->s[ES], W(DI), rd16(c, src, W(SI))); else wr8(c, c->s[ES], W(DI), rd8(c, src, W(SI)));
        W(SI) += d; W(DI) += d;
        return V30 ? 8 : 17;
    case 0xA6:
        if (swap) {                     /* V30 with REP: the other order */
            b = w ? rd16(c, c->s[ES], W(DI)) : rd8(c, c->s[ES], W(DI));
            a = w ? rd16(c, src, W(SI)) : rd8(c, src, W(SI));
        } else {
            a = w ? rd16(c, src, W(SI)) : rd8(c, src, W(SI));
            b = w ? rd16(c, c->s[ES], W(DI)) : rd8(c, c->s[ES], W(DI));
        }
        sub(c, a, b, 0, w);
        W(SI) += d; W(DI) += d;
        return V30 ? 14 : 22;
    case 0xAA:
        if (w) wr16(c, c->s[ES], W(DI), W(AX)); else wr8(c, c->s[ES], W(DI), AL);
        W(DI) += d;
        return V30 ? 4 : 10;
    case 0xAC:
        if (w) W(AX) = rd16(c, src, W(SI)); else AL = rd8(c, src, W(SI));
        W(SI) += d;
        return V30 ? 9 : 13;
    case 0xAE:
        sub(c, w ? W(AX) : AL, w ? rd16(c, c->s[ES], W(DI)) : rd8(c, c->s[ES], W(DI)), 0, w);
        W(DI) += d;
        return V30 ? 10 : 15;
    case 0x6C:
        a = port_in(c, W(DX), w);
        if (w) wr16(c, c->s[ES], W(DI), a); else wr8(c, c->s[ES], W(DI), a);
        W(DI) += d;
        return 8;
    default:
        a = w ? rd16(c, src, W(SI)) : rd8(c, src, W(SI));
        port_out(c, W(DX), a, w);
        W(SI) += d;
        return 8;
    }
}

enum { REP_NONE, REPNE = 0xF2, REPE = 0xF3, REPNC = 0x64, REPC = 0x65 };

INLINE int interrupted(struct cpu *c)
{
    u32 a = c->attn;
    return UNLIKELY(a) && (a & (CPU_NMI | CPU_STOP | CPU_DEBUG) || (a & CPU_INTR && c->iflag) || c->trap);
}

/* Returns the clocks that are left. An interrupt leaves ip at the instruction, so that it goes on afterwards. The 8086 forgets all prefixes but the
   last one then, the V30 begins again at the first one (it keeps up to three, NEC user's manual) */
static int string(struct cpu *c, int op, int over, int rep, u16 again)
{
    if (!rep)
        return string_step(c, op, over, 0) + (V30 ? 3 : (op & 0xFE) == 0xA4 || (op & 0xFE) == 0xAA ? 1 : (op & 0xFE) == 0xAC ? -1 : 0);
    if (!W(CX))
        return V30 ? 7 : 9;
    int compare = (op & 0xF6) == 0xA6;
    for (int first = V30 ? 9 : 10;; first = 0) {
        c->mc = 0;
        int n = string_step(c, op, over, V30) + first - 4 * c->mc;
        if (n > 0) c->clk += n;
        W(CX)--;
        if (c->clk >= c->limit) c->bus->poll(c->ctx);
        if (compare && (rep < 0xF0 ? c->cf != (rep == REPC) : ZF_ != (rep == REPE))) break;
        if (V30 && !W(CX)) break;
        if (interrupted(c)) { c->ip = again; flush(c); break; }         /* the 8086 looks for an interrupt before it looks at CX */
        if (!W(CX)) break;
    }
    c->mc = 0;
    return 0;
}

/* NEC: packed BCD strings DS:SI, ES:DI with CL digits */
SLOW int bcd_string(struct cpu *c, int f, int over)
{
    int bytes = (CL + 1) / 2, z = 1;
    u16 si = W(SI), di = W(DI), src = c->s[over >= 0 ? over : DS];
    u32 carry = 0;
    if (!bytes) bytes = 256;
    for (int i = 0; i < bytes; i++) {
        u32 b = rd8(c, src, si++), a = rd8(c, c->s[ES], di), v, h = 0;
        if (f == 0x20) {
            v = a + b + carry;
            h = (a & 15) + (b & 15) + carry > 15;
            carry = v > 0xFF;
            u32 old = v & 0xFF, k = carry;
            v = old;
            if ((v & 15) > 9 || h) v += 6;
            if (old > (h ? 0x9F : 0x99) || k) { v += 0x60; carry = 1; } else carry = 0;
        } else {
            v = a - b - carry;
            h = (int)((a & 15) - (b & 15) - carry) < 0;
            u32 old = v & 0xFF, k = v >> 31;
            v = old;
            if ((v & 15) > 9 || h) v -= 6;
            if (old > (h ? 0x9F : 0x99) || k) { v -= 0x60; carry = 1; } else carry = 0;
        }
        v &= 0xFF;
        if (v) z = 0;
        if (f != 0x26) wr8(c, c->s[ES], di, v);
        di++;
    }
    c->cf = carry;
    c->zr = !z;
    return 7 + 19 * bytes;
}

/* NEC: INS and EXT, bit fields of up to 16 bits at ES:DI and DS:SI */
SLOW int bit_field(struct cpu *c, int insert, int over, int r_off, int len)
{
    int off = B(r_off) & 15, n = (len & 15) + 1;
    u32 mask = (1u << n) - 1;
    if (insert) {
        B(r_off) = (off + n) & 15;      /* before AX is used, this matters for AL and AH */
        u32 v = rd16(c, c->s[ES], W(DI));
        v = (v & ~(mask << off)) | (W(AX) & mask) << off;
        wr16(c, c->s[ES], W(DI), v);
        if (off + n > 15) {
            W(DI) += 2;
            if (off + n > 16) {
                u32 h = rd16(c, c->s[ES], W(DI));
                wr16(c, c->s[ES], W(DI), (h & ~(mask >> (16 - off))) | (W(AX) & mask) >> (16 - off));
            }
        }
    } else {
        u16 src = c->s[over >= 0 ? over : DS];
        u32 v = rd16(c, src, W(SI));
        if (off + n > 15) {
            W(SI) += 2;
            if (off + n > 16) v |= (u32)rd16(c, src, W(SI)) << 16;
        }
        W(AX) = v >> off & mask;
        B(r_off) = (off + n) & 15;
    }
    return insert ? 35 : 34;
}

SLOW int nec_0f(struct cpu *c, int over, u16 taken)
{
    int f = CODE8(), n, w = f & 1;
    u32 a, b;
    struct operand o;
    if (f >= 0x10 && f < 0x20) {        /* TEST1, CLR1, SET1, NOT1 */
        o = modrm(c, over);
        b = f & 8 ? CODE8() : CL;
        TAKE();
        a = GET(w);
        b = 1u << (b & (w ? 15 : 7));
        switch (f >> 1 & 3) {
        case 0: logic(c, a & b, w); break;
        case 1: PUT(w, a & ~b); break;
        case 2: PUT(w, a | b); break;
        default: PUT(w, a ^ b);
        }
        N(MEM(5, 13), 0);
        return n;
    }
    switch (f) {
    case 0x20: case 0x22: case 0x26: TAKE(); return bcd_string(c, f, over);
    case 0x28: MODRM(); a = GET(0); b = AL; PUT(0, (a << 4 | (b & 15)) & 0xFF); AL = b << 4 | a >> 4; return MEM(25, 28);
    case 0x2A: MODRM(); a = GET(0); b = AL; PUT(0, a >> 4 | (b & 15) << 4); AL = a; return MEM(29, 33);
    case 0x31: case 0x33: MODRM(); return bit_field(c, f == 0x31, over, o.rm, B(o.reg));
    case 0x39: case 0x3B: o = modrm(c, over); b = CODE8(); TAKE(); return bit_field(c, f == 0x39, over, o.rm, b);
    default:
        TAKE();
        c->bus->undefined(c->ctx, 0x0F00 | f);
        return 2;
    }
}

#define CASE8(x) case x: case x + 1: case x + 2: case x + 3: case x + 4: case x + 5: case x + 6: case x + 7
#define ARITHMETIC(x, f) \
    case x + 0: MODRM(); a = alu(c, f, GET(0), B(o.reg), 0); if (f != 7) PUT(0, a); N(MEM(2, f == 7 ? 11 : 16), EA(3, f == 7 ? 9 : 16)); break; \
    case x + 1: MODRM(); a = alu(c, f, GET(1), W(o.reg), 1); if (f != 7) PUT(1, a); N(MEM(2, f == 7 ? 11 : 16), EA(3, f == 7 ? 9 : 16)); break; \
    case x + 2: MODRM(); b = GET(0); a = alu(c, f, B(o.reg), b, 0); if (f != 7) B(o.reg) = a; N(MEM(2, 11), EA(3, 9)); break; \
    case x + 3: MODRM(); b = GET(1); a = alu(c, f, W(o.reg), b, 1); if (f != 7) W(o.reg) = a; N(MEM(2, 11), EA(3, 9)); break; \
    case x + 4: b = CODE8(); TAKE(); a = alu(c, f, AL, b, 0); if (f != 7) AL = a; N(4, 4); break; \
    case x + 5: b = CODE16(); TAKE(); a = alu(c, f, W(AX), b, 1); if (f != 7) W(AX) = a; N(4, 4); break;

/* After these instructions the next one is executed before any interrupt */
INLINE void shadow(struct cpu *c, int all) { c->shadow_all = all; cpu_raise(c, CPU_SHADOW); }

/* POPF: the 8086 decides about interrupts before it changes the flags, the V30 waits one instruction if interrupts are allowed now */
INLINE void popf(struct cpu *c)
{
    u32 i = c->iflag, t = c->tf;
    cpu_set_flags(c, pop(c));
    if (!V30) {
        if (i != c->iflag || t != c->tf) { c->old_if = i; c->old_tf = t; cpu_raise(c, CPU_OLD); }
    } else if (!i && c->iflag)
        shadow(c, 0);
}

INLINE void step(struct cpu *c)
{
    u16 taken = c->ip, again = taken;
    int over = -1, rep = REP_NONE, n = 0, op;
    u32 a, b;
    struct operand o;
    c->insns++;
    c->mc = 0;
next:
    op = CODE8();
    switch (op) {
    ARITHMETIC(0x00, 0) ARITHMETIC(0x08, 1) ARITHMETIC(0x10, 2) ARITHMETIC(0x18, 3)
    ARITHMETIC(0x20, 4) ARITHMETIC(0x28, 5) ARITHMETIC(0x30, 6) ARITHMETIC(0x38, 7)
    case 0x06: case 0x0E: case 0x16: case 0x1E: TAKE(); push(c, c->s[op >> 3]); N(8, 10); break;
    case 0x07: case 0x17: case 0x1F: TAKE(); c->s[op >> 3] = pop(c); shadow(c, 1); N(8, 8); break;
    case 0x0F:
        if (V30) { n = nec_0f(c, over, taken); break; }
        TAKE(); c->s[CS] = pop(c); shadow(c, 1); N(8, 8); break;
    case 0x26: case 0x2E: case 0x36: case 0x3E: over = op >> 3 & 3; c->clk += 2; again = V30 ? taken : c->ip - 1; goto next;
    case 0x27: case 0x2F: {             /* DAA, DAS */
        u32 old = AL, v = old, k = c->cf, h = AF_ || (old & 15) > 9;
        TAKE();
        int high = old > (AF_ ? 0x9F : 0x99) || k;
        if (h) v += op == 0x27 ? 6 : -6;
        if (high) v += op == 0x27 ? 0x60 : -0x60;
        c->ox = (op == 0x27 ? ~old & v : old & ~v) << 8;
        c->cf = high;
        c->ax = h ? 0x10 : 0;
        AL = result(c, v, 0);
        N(3, 4); break; }
    case 0x37: case 0x3F: {             /* AAA, AAS */
        u32 old = AL, h = AF_ || (old & 15) > 9, v = old;
        TAKE();
        if (h) { v += op == 0x37 ? 6 : -6; AH += op == 0x37 ? 1 : -1; }
        c->ox = (op == 0x37 ? ~old & v : old & ~v) << 8;
        c->cf = h;
        c->ax = h ? 0x10 : 0;
        result(c, v, 0);
        AL = v & 15;
        N(op == 0x37 ? 3 : 7, 8); break; }
    CASE8(0x40): TAKE(); W(op & 7) = inc(c, W(op & 7), 1); N(2, 2); break;
    CASE8(0x48): TAKE(); W(op & 7) = dec(c, W(op & 7), 1); N(2, 2); break;
    CASE8(0x50): TAKE(); W(SP) -= 2; wr16(c, c->s[SS], W(SP), W(op & 7)); N(8, 11); break;      /* PUSH SP: the new value */
    CASE8(0x58): TAKE(); a = pop(c); W(op & 7) = a; N(8, 8); break;
    CASE8(0x60):
        if (!V30) goto jcc;
        switch (op) {
        case 0x60: TAKE(); a = W(SP); for (int i = 0; i < 8; i++) push(c, i == SP ? a : W(i)); N(35, 0); break;
        case 0x61: TAKE(); for (int i = 7; i >= 0; i--) { u16 v = pop(c); if (i != SP) W(i) = v; } N(43, 0); break;
        case 0x62: {                    /* CHKIND */
            MODRM();
            s16 lo = rd16(c, o.seg, o.off), hi = rd16(c, o.seg, o.off + 2), v = W(o.reg);
            if (v < lo || v > hi) { interrupt(c, 5, 26); return; }
            N(18, 0); break; }
        case 0x63: MODRM(); N(2, 0); break;                             /* does nothing */
        case 0x64: case 0x65: rep = op; c->clk += 2; goto next;         /* REPNC, REPC */
        default: MODRM(); if (o.mem) rd16(c, o.seg, o.off); N(MEM(2, 11), 0);           /* FPO2 */
        }
        break;
    CASE8(0x68):
        if (!V30) goto jcc;
        switch (op) {
        case 0x68: a = CODE16(); TAKE(); push(c, a); N(8, 0); break;
        case 0x6A: a = (s8)CODE8(); TAKE(); push(c, a); N(7, 0); break;
        case 0x69: case 0x6B: {
            o = modrm(c, over);
            s32 k = op == 0x69 ? (s16)CODE16() : (s8)CODE8();
            TAKE();
            k *= (s16)GET(1);
            W(o.reg) = k;
            c->cf = k != (s16)k; c->ox = c->cf << 15;
            N(MEM(36, 46), 0); break; }
        default: TAKE(); n = string(c, op, over, rep, again);           /* INS, OUTS */
        }
        break;
    CASE8(0x70): CASE8(0x78):
    jcc:
        a = (s8)CODE8(); TAKE();
        if (condition(c, op)) { jump(c, c->ip + a, V30 ? 14 : 17); return; }
        N(4, 4); break;
    case 0x80: case 0x82: o = modrm(c, over); b = CODE8(); TAKE(); a = alu(c, o.reg, GET(0), b, 0); if (o.reg != 7) PUT(0, a);
        N(MEM(4, o.reg == 7 ? 13 : 18), EA(4, o.reg == 7 ? 10 : 17)); break;
    case 0x81: case 0x83: o = modrm(c, over); b = op == 0x81 ? CODE16() : (u16)(s8)CODE8(); TAKE(); a = alu(c, o.reg, GET(1), b, 1); if (o.reg != 7) PUT(1, a);
        N(MEM(4, o.reg == 7 ? 13 : 18), EA(4, o.reg == 7 ? 10 : 17)); break;
    case 0x84: MODRM(); logic(c, GET(0) & B(o.reg), 0); N(MEM(2, 10), EA(3, 9)); break;
    case 0x85: MODRM(); logic(c, GET(1) & W(o.reg), 1); N(MEM(2, 10), EA(3, 9)); break;
    case 0x86: MODRM(); a = GET(0); b = B(o.reg); PUT(0, b); B(o.reg) = a; N(MEM(3, 16), EA(4, 17)); break;
    case 0x87: MODRM(); a = GET(1); b = W(o.reg); PUT(1, b); W(o.reg) = a; N(MEM(3, 16), EA(4, 17)); break;
    case 0x88: MODRM(); PUT(0, B(o.reg)); N(MEM(2, 9), EA(2, 9)); break;
    case 0x89: MODRM(); PUT(1, W(o.reg)); N(MEM(2, 9), EA(2, 9)); break;
    case 0x8A: MODRM(); a = GET(0); B(o.reg) = a; N(MEM(2, 11), EA(2, 8)); break;
    case 0x8B: MODRM(); a = GET(1); W(o.reg) = a; N(MEM(2, 11), EA(2, 8)); break;
    case 0x8C: MODRM(); PUT(1, c->s[o.reg & 3]); N(MEM(2, 10), EA(2, 9)); break;
    case 0x8D: MODRM(); W(o.reg) = o.off; N(4, 2 + o.ea); break;
    case 0x8E: MODRM(); a = GET(1); c->s[o.reg & 3] = a; shadow(c, 1); N(MEM(2, 11), EA(2, 8)); break;
    case 0x8F: o = modrm(c, over); TAKE(); a = pop(c); PUT(1, a); N(MEM(8, 17), EA(8, 17)); break;
    case 0x90: TAKE(); N(3, 3); break;
    case 0x91: case 0x92: case 0x93: case 0x94: case 0x95: case 0x96: case 0x97: TAKE(); a = W(AX); W(AX) = W(op & 7); W(op & 7) = a; N(3, 3); break;
    case 0x98: TAKE(); W(AX) = (s8)AL; N(2, 2); break;
    case 0x99: TAKE(); W(DX) = W(AX) & 0x8000 ? 0xFFFF : 0; N(4, 5); break;
    case 0x9A: a = CODE16(); b = CODE16(); TAKE(); push(c, c->s[CS]); push(c, c->ip); c->s[CS] = b; jump(c, a, V30 ? 21 : 28); return;
    case 0x9B: TAKE(); N(3, 4); break;                                  /* WAIT: TEST is always Low on the ZVE */
    case 0x9C: TAKE(); push(c, cpu_flags(c)); N(8, 10); break;
    case 0x9D: TAKE(); popf(c); N(8, 8); break;
    case 0x9E: TAKE(); a = c->ox; set_low_flags(c, AH); c->ox = a; N(3, 4); break;
    case 0x9F: TAKE(); AH = cpu_flags(c); N(2, 4); break;
    case 0xA0: a = CODE16(); TAKE(); AL = rd8(c, c->s[over >= 0 ? over : DS], a); N(10, 10); break;
    case 0xA1: a = CODE16(); TAKE(); W(AX) = rd16(c, c->s[over >= 0 ? over : DS], a); N(10, 10); break;
    case 0xA2: a = CODE16(); TAKE(); wr8(c, c->s[over >= 0 ? over : DS], a, AL); N(9, 10); break;
    case 0xA3: a = CODE16(); TAKE(); wr16(c, c->s[over >= 0 ? over : DS], a, W(AX)); N(9, 10); break;
    case 0xA4: case 0xA5: case 0xA6: case 0xA7: case 0xAA: case 0xAB: case 0xAC: case 0xAD: case 0xAE: case 0xAF:
        TAKE(); n = string(c, op, over, rep, again); break;
    case 0xA8: b = CODE8(); TAKE(); logic(c, AL & b, 0); N(4, 4); break;
    case 0xA9: b = CODE16(); TAKE(); logic(c, W(AX) & b, 1); N(4, 4); break;
    CASE8(0xB0): a = CODE8(); TAKE(); B(op & 7) = a; N(4, 4); break;
    CASE8(0xB8): a = CODE16(); TAKE(); W(op & 7) = a; N(4, 4); break;
    case 0xC0: case 0xC1:
        if (!V30) { op |= 2; goto ret; }
        o = modrm(c, over); b = CODE8(); TAKE();
        goto shifts;
    case 0xD0: case 0xD1: MODRM(); b = 1; a = GET(op & 1); a = shift(c, o.reg, a, 1, op & 1); PUT(op & 1, a); N(MEM(2, 16), EA(2, 15)); break;
    case 0xD2: case 0xD3: MODRM(); b = CL;
    shifts:
        a = GET(op & 1); a = shift(c, o.reg, a, b, op & 1); PUT(op & 1, a);
        if (V30) n = MEM(7, 19) + b; else n = EA(8, 20) + 4 * b;        /* the ROM measures the clock with these */
        break;
    case 0xC2: case 0xC3:
    ret:
        a = op == 0xC2 ? CODE16() : 0; TAKE(); b = pop(c); W(SP) += a; jump(c, b, V30 ? op == 0xC2 ? 20 : 15 : op == 0xC2 ? 21 : 16); return;
    case 0xC4: case 0xC5: MODRM(); a = rd16(c, o.seg, o.off); b = rd16(c, o.seg, o.off + 2); W(o.reg) = a; c->s[op == 0xC4 ? ES : DS] = b; N(18, 16 + o.ea); break;
    case 0xC6: o = modrm(c, over); b = CODE8(); TAKE(); PUT(0, b); N(MEM(4, 11), EA(4, 10)); break;
    case 0xC7: o = modrm(c, over); b = CODE16(); TAKE(); PUT(1, b); N(MEM(4, 11), EA(4, 10)); break;
    case 0xC8: case 0xC9:
        if (!V30) { op |= 2; goto retf; }
        if (op == 0xC9) { TAKE(); W(SP) = W(BP); W(BP) = pop(c); N(6, 0); break; }
        { u16 size = CODE16(); int level = CODE8(); TAKE();
        push(c, W(BP)); a = W(SP);
        if (level) { for (int i = 1; i < level; i++) { W(BP) -= 2; push(c, rd16(c, c->s[SS], W(BP))); } push(c, a); }
        W(BP) = a; W(SP) -= size;
        N(level ? 19 + 8 * (level - 1) : 12, 0); break; }
    case 0xCA: case 0xCB:
    retf:
        a = op == 0xCA ? CODE16() : 0; TAKE(); b = pop(c); c->s[CS] = pop(c); W(SP) += a; jump(c, b, V30 ? op == 0xCA ? 24 : 21 : op == 0xCA ? 28 : 26); return;
    case 0xCC: TAKE(); interrupt(c, 3, V30 ? 26 : 32); return;
    case 0xCD: a = CODE8(); TAKE(); interrupt(c, a, V30 ? 26 : 31); return;
    case 0xCE: TAKE(); if (OF_) { interrupt(c, 4, V30 ? 26 : 33); return; } N(3, 4); break;
    case 0xCF: TAKE(); a = pop(c); c->s[CS] = pop(c); cpu_set_flags(c, pop(c)); jump(c, a, V30 ? 27 : 32); return;
    case 0xD4: a = CODE8(); TAKE();
        c->cf = c->ox = c->ax = 0;
        if (!a && !V30) { result(c, 0, 0); interrupt(c, 0, 51); return; }
        b = AL; AH = a ? b / a : 0xFF; AL = a ? b % a : b; result(c, AL, 0); N(15, 78); break;
    case 0xD5: a = CODE8(); if (V30) a = 10; TAKE(); AL = add(c, AL, AH * a & 0xFF, 0, 0); AH = 0; N(7, 63); break;
    case 0xD6: if (!V30) { TAKE(); AL = c->cf ? 0xFF : 0; N(0, 4); break; }             /* SALC of the 8086, XLAT of the V30 */
        /* fall through */
    case 0xD7: TAKE(); AL = rd8(c, c->s[over >= 0 ? over : DS], W(BX) + AL); N(9, 11); break;
    CASE8(0xD8): MODRM(); if (o.mem) rd16(c, o.seg, o.off); N(MEM(2, 11), EA(2, 8)); break;     /* no 8087 */
    case 0xE0: case 0xE1: case 0xE2: a = (s8)CODE8(); TAKE(); W(CX)--;
        if (W(CX) && (op == 0xE2 || ZF_ == (op == 0xE1))) { jump(c, c->ip + a, V30 ? 14 : op == 0xE2 ? 17 : op == 0xE0 ? 19 : 18); return; }
        N(5, op == 0xE1 ? 6 : 5); break;
    case 0xE3: a = (s8)CODE8(); TAKE(); if (!W(CX)) { jump(c, c->ip + a, V30 ? 13 : 18); return; } N(5, 6); break;
    case 0xE4: case 0xE5: a = CODE8(); TAKE(); N(9, 10); goto input;
    case 0xEC: case 0xED: a = W(DX); TAKE(); N(8, 8);
    input:
        a = port_in(c, a, op & 1); if (op & 1) W(AX) = a; else AL = a; break;
    case 0xE6: case 0xE7: a = CODE8(); TAKE(); N(8, 10); goto output;
    case 0xEE: case 0xEF: a = W(DX); TAKE(); N(8, 8);
    output:
        port_out(c, a, W(AX), op & 1); break;
    case 0xE8: a = CODE16(); TAKE(); push(c, c->ip); jump(c, c->ip + a, V30 ? 16 : 18); return;
    case 0xE9: a = CODE16(); TAKE(); jump(c, c->ip + a, V30 ? 13 : 16); return;
    case 0xEA: a = CODE16(); b = CODE16(); TAKE(); c->s[CS] = b; jump(c, a, 15); return;
    case 0xEB: a = (s8)CODE8(); TAKE(); jump(c, c->ip + a, V30 ? 12 : 16); return;
    case 0xF0: case 0xF1: c->clk += 2; again = V30 ? taken : c->ip - 1; goto next;    /* LOCK: the FPGA locks only the interrupt acknowledge */
    case 0xF2: case 0xF3: rep = op; c->clk += 2; again = V30 ? taken : c->ip - 1; goto next;
    case 0xF4: TAKE(); c->halted = 1; c->bus->halt(c->ctx, 1); N(2, 2); break;
    case 0xF5: TAKE(); c->cf ^= 1; N(2, 2); break;
    case 0xF6: case 0xF7: {
        int w = op & 1;
        o = modrm(c, over);
        if (o.reg < 2) { b = w ? CODE16() : CODE8(); TAKE(); logic(c, GET(w) & b, w); N(MEM(4, 11), EA(5, 11)); break; }
        TAKE();
        a = GET(w);
        switch (o.reg) {
        case 2: PUT(w, ~a); N(MEM(2, 16), EA(3, 16)); break;
        case 3: a = sub(c, 0, a, 0, w); PUT(w, a); N(MEM(2, 16), EA(3, 16)); break;
        case 4: case 5: multiply(c, a, w, o.reg == 5, rep && !V30); N(w ? MEM(30, 36) : MEM(22, 28), o.reg == 4 ? EA(w ? 126 : 74, w ? 132 : 80) : EA(w ? 141 : 89, w ? 147 : 95)); break;
        default:
            b = V30 ? divide_v30(c, a, w, o.reg == 7) : divide_8086(c, a, w, o.reg == 7, rep != 0);
            if ((s32)b <= 0) { interrupt(c, 0, V30 ? 26 : (s32)b ? w ? 190 : 120 : 51); return; }
            N(o.reg == 6 ? w ? MEM(25, 31) : MEM(19, 25) : w ? MEM(41, 47) : MEM(32, 38), o.reg == 6 ? EA(w ? 153 : 85, w ? 159 : 91) : EA(w ? 174 : 106, w ? 180 : 112));
        }
        break; }
    case 0xF8: TAKE(); c->cf = 0; N(2, 2); break;
    case 0xF9: TAKE(); c->cf = 1; N(2, 2); break;
    case 0xFA: TAKE(); c->iflag = 0; N(2, 2); break;
    case 0xFB: TAKE(); if (!c->iflag) shadow(c, 0); c->iflag = 1; N(2, 2); break;
    case 0xFC: TAKE(); c->df = 0; N(2, 2); break;
    case 0xFD: TAKE(); c->df = 1; N(2, 2); break;
    case 0xFE: case 0xFF: {
        int w = op & 1;
        MODRM();
        if (o.reg < 2) { a = GET(w); a = o.reg ? dec(c, a, w) : inc(c, a, w); PUT(w, a); N(MEM(2, 16), EA(3, 15)); break; }
        if (!w || o.reg == 7 || (!o.mem && (o.reg == 3 || o.reg == 5))) {
            if (w && o.reg == 7) goto pushrm;                           /* as PUSH */
            c->bus->undefined(c->ctx, op << 8 | o.reg);
            N(2, 2);
            break;
        }
        switch (o.reg) {
        case 2: a = GET(1); push(c, c->ip); jump(c, a, V30 ? MEM(14, 23) : EA(16, 21)); return;
        case 3: a = rd16(c, o.seg, o.off); b = rd16(c, o.seg, o.off + 2); push(c, c->s[CS]); push(c, c->ip); c->s[CS] = b; jump(c, a, V30 ? 31 : 37 + o.ea); return;
        case 4: a = GET(1); jump(c, a, V30 ? MEM(11, 20) : EA(11, 18)); return;
        case 5: a = rd16(c, o.seg, o.off); c->s[CS] = rd16(c, o.seg, o.off + 2); jump(c, a, V30 ? 27 : 24 + o.ea); return;
        default:
        pushrm:
            if (!o.mem) { a = W(o.rm); W(SP) -= 2; if (o.rm == SP) a = W(SP); wr16(c, c->s[SS], W(SP), a); } else push(c, GET(1));
            N(MEM(8, 18), EA(11, 16));
        }
        break; }
    }
    n -= 4 * c->mc;
    if (n > 0)
        c->clk += n;
}

/* ------------------------------------------------------------------ run */
void cpu_init(struct cpu *c, int type, uint8_t *mem, const struct cpu_bus *bus, void *ctx)
{
    memset(c, 0, sizeof *c);
    c->type = type;
    c->mem = mem;
    c->bus = bus;
    c->ctx = ctx;
    cpu_set_ram(c, CPU_ROM);
    c->w_ram = c->w_rom = 1;
    cpu_reset(c);
}

void cpu_set_ram(struct cpu *c, uint32_t top)
{
    c->ram_top = top;
    c->hole = top < CPU_ROM ? CPU_ROM - top : 0;
}

void cpu_reset(struct cpu *c)
{
    c->s[CS] = 0xFFFF;
    c->s[DS] = c->s[ES] = c->s[SS] = c->ip = 0;
    cpu_set_flags(c, 0);
    cpu_clear(c, CPU_NMI | CPU_TF | CPU_SHADOW | CPU_OLD);
    c->halted = c->trap = 0;
    c->limit = c->clk;
    c->busfree = c->clk;
    flush(c);
}

/* Interrupts between two instructions, in the order of the 8086: NMI, INTR, trap. Returns STOPPED if cpu_run() has to end, ENTERED if an interrupt
   has begun */
enum { STOPPED = 1, ENTERED };
SLOW int attention(struct cpu *c)
{
    u32 a = c->attn;
    int none = 0, entered = 0, iflag = c->iflag, tf = c->tf;
    if (a & CPU_STOP) return STOPPED;
    if (a & CPU_SHADOW) {
        cpu_clear(c, CPU_SHADOW);
        none = c->shadow_all ? CPU_NMI | CPU_INTR | CPU_TF : CPU_INTR;
    }
    if (a & CPU_OLD) { cpu_clear(c, CPU_OLD); iflag = c->old_if; tf = c->old_tf; }
    if (a & CPU_NMI & ~none) {
        cpu_clear(c, CPU_NMI);
        if (c->halted) { c->halted = 0; c->bus->halt(c->ctx, 0); }
        c->mc = 0;
        interrupt(c, 2, V30 ? 38 : 30);
        entered = ENTERED;
    } else if (a & CPU_INTR & ~none && iflag) {
        if (c->halted) { c->halted = 0; c->bus->halt(c->ctx, 0); }
        int n = c->bus->inta(c->ctx);
        if (n >= 0) { c->mc = 0; interrupt(c, n, V30 ? 38 : 41); entered = ENTERED; }
    } else if (c->trap && !(none & CPU_TF)) {
        c->trap = 0;
        c->halted = 0;
        interrupt(c, 1, V30 ? 26 : 30);
        entered = ENTERED;
    }
    if (!(none & CPU_TF)) c->trap = tf || (entered && c->trap);         /* the trap comes after the next instruction or interrupt */
    if (!c->tf && !c->trap) cpu_clear(c, CPU_TF);
    if (c->halted) return 0;
    if (c->attn & CPU_DEBUG && !entered) c->bus->debug(c->ctx);
    return c->attn & CPU_STOP ? STOPPED : entered;
}

void cpu_run(struct cpu *c)
{
    for (;;) {
        if (UNLIKELY(c->clk >= c->limit)) c->bus->poll(c->ctx);
        if (UNLIKELY(c->attn)) {
            int a = attention(c);
            if (a == STOPPED) return;
            if (a == ENTERED) continue;
        }
        if (UNLIKELY(c->halted)) { c->limit = c->clk; continue; }
        step(c);
    }
}

void cpu_step(struct cpu *c)
{
    if (c->attn && attention(c)) return;
    if (!c->halted) step(c);
}
