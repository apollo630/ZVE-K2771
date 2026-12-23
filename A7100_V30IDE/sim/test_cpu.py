#!/usr/bin/env python3
"""Compares the CPU of emu.c with Unicorn: random registers, memory and instructions, one instruction at a time.

Not compared: undefined flags, I/O, INT, HLT, ESC, the known differences between the 8086 and later CPUs (PUSH SP, PUSHF, AAA, AAS, ZF after MUL,
words at the end of a segment), clock counts. Needs: a C compiler, pip install unicorn. Usage: test_cpu.py [number of instructions] [seed]"""
import ctypes
import os
import random
import subprocess
import sys

from unicorn import Uc, UcError, UC_ARCH_X86, UC_MODE_16, UC_HOOK_INTR
from unicorn import x86_const as X

HERE = os.path.dirname(os.path.abspath(__file__))
NAMES = "AX CX DX BX SP BP SI DI ES CS SS DS IP EFLAGS".split()
REGS = [getattr(X, "UC_X86_REG_" + n) for n in NAMES]
CF, PF, AF, ZF, SF, OF, DF = 1, 4, 0x10, 0x40, 0x80, 0x800, 0x400
SIZE = 0x100000


def choose(rnd):
    """Returns the bytes of an instruction and the mask of the flags to compare."""
    while True:
        code = bytes(rnd.randrange(256) for _ in range(8))
        op, m = code[0], code[1]
        mod, reg = m >> 6, m >> 3 & 7
        mask = CF | PF | AF | ZF | SF | OF | DF
        if op in (0x0F, 0x37, 0x3F, 0x54, 0x62, 0x63, 0x64, 0x65, 0x66, 0x67, 0x9B, 0xCC, 0xCD, 0xCE, 0xCF, 0xD6, 0xF0, 0xF1, 0xF4, 0x9C, 0x9D) \
                or 0x6C <= op <= 0x6F or 0xD8 <= op <= 0xDF or 0xE4 <= op <= 0xE7 or 0xEC <= op <= 0xEF or op & 0xE7 == 0x26:
            continue
        if op in (0xF2, 0xF3):                              # REP with a string instruction, few steps
            code = bytes([op, rnd.choice((0xA4, 0xA5, 0xA6, 0xA7, 0xAA, 0xAB, 0xAC, 0xAD, 0xAE, 0xAF))]) + code[2:]
        if op in (0x8C, 0x8E) and (reg > 3 or (op == 0x8E and reg == 1)) or op in (0xC4, 0xC5, 0x8D) and mod == 3:
            continue
        if op in (0xC6, 0xC7, 0x8F) and reg or op == 0xFE and reg > 1 or op == 0xFF and (reg == 7 or reg in (3, 5) and mod == 3):
            continue
        if op < 0x40 and op >> 3 in (1, 4, 6) and op & 7 < 6 or op in (0x84, 0x85, 0xA8, 0xA9) or op in (0x80, 0x81, 0x82, 0x83) and reg in (1, 4, 6):
            mask &= ~AF
        if op in (0x69, 0x6B):
            mask = CF | OF | DF
        if op in (0xF6, 0xF7):
            if reg == 1:
                continue
            mask = {0: mask & ~AF, 4: CF | OF | DF, 5: CF | OF | DF, 6: DF, 7: DF}.get(reg, mask)
        if op in (0xC0, 0xC1, 0xD0, 0xD1, 0xD2, 0xD3):
            mask &= ~AF if op in (0xD0, 0xD1) else ~(AF | OF)
        if op in (0x27, 0x2F):
            mask &= ~OF
        if op in (0xD4, 0xD5):
            mask = SF | ZF | PF | DF
        return code, mask


def main():
    count = int(sys.argv[1]) if len(sys.argv) > 1 else 30000
    rnd = random.Random(int(sys.argv[2]) if len(sys.argv) > 2 else 1)
    os.makedirs(os.path.join(HERE, "build"), exist_ok=True)
    lib = os.path.join(HERE, "build", "libemu.so")
    subprocess.run(["cc", "-O2", "-shared", "-fPIC", "-o", lib, os.path.join(HERE, "emu.c")], check=True)
    emu = ctypes.CDLL(lib)
    emu.emu_mem.restype = ctypes.POINTER(ctypes.c_uint8 * SIZE)
    mem = emu.emu_mem().contents
    uc = Uc(UC_ARCH_X86, UC_MODE_16)
    uc.mem_map(0, SIZE + 0x10000)
    trap = []
    uc.hook_add(UC_HOOK_INTR, lambda u, n, _: (trap.append(n), u.emu_stop()))
    start = rnd.randbytes(SIZE)
    ctypes.memmove(mem, start, SIZE)
    uc.mem_write(0, start)
    bad = done = 0
    while done < count and bad < 20:
        code, mask = choose(rnd)
        regs = [rnd.choice((rnd.randrange(0x100, 0xFF00), rnd.randrange(0x100, 0x110), rnd.randrange(0xFE80, 0xFE90))) for _ in range(8)] + [rnd.randrange(0x100, 0xF000) for _ in range(4)]
        regs[1] = rnd.randrange(32) if code[0] in (0xD2, 0xD3) or rnd.random() < .5 else regs[1]
        if code[0] in (0xF2, 0xF3):
            regs[1] = rnd.randrange(40)
        if code[0] in (0xC0, 0xC1):
            n = 2 + (0, 1, 2, 0)[code[1] >> 6] + (2 if code[1] >> 6 == 0 and code[1] & 7 == 6 else 0)
            code = code[:n] + bytes([code[n] & 31]) + code[n + 1:]
        width = 16 if code[0] & 1 else 8
        if code[0] in (0xC0, 0xC1, 0xD2, 0xD3) and (code[n] if code[0] < 0xD0 else regs[1] & 255) >= width:
            mask &= ~CF
        regs += [rnd.randrange(0x100, 0xFF00), rnd.choice((0, CF, AF, CF | AF, DF, ZF | CF)) | 2]
        at = (regs[9] << 4) + regs[12]
        ctypes.memmove(ctypes.addressof(mem) + at, code, 8)
        uc.mem_write(at, code)
        old = uc.mem_read(0, SIZE)
        for r, v in zip(REGS, regs):
            uc.reg_write(r, v)
        trap.clear()
        try:
            if code[0] in (0xF2, 0xF3):
                uc.emu_start(at, at + 2)
            else:
                uc.emu_start(at, 0x1FFFFF, count=1)
        except UcError:                                     # offset FFFF and the like
            trap.append(-1)
        x = (ctypes.c_uint16 * 15)(*regs, 0)
        emu.emu_test(x)
        if code[0] in (0xF6, 0xF7, 0xD4) and uc.reg_read(REGS[12]) == regs[12]:         # divide error: only the fact is compared
            if (x[12], x[9]) != tuple(int.from_bytes(bytes(old[i:i + 2]), "little") for i in (0, 2)):
                print("divide error missing:", code.hex(" "))
                bad += 1
            trap.append(0)
        if trap or x[14]:
            ctypes.memmove(mem, bytes(old), SIZE)
            uc.mem_write(0, bytes(old))
            continue
        done += 1
        want = [uc.reg_read(r) & 0xFFFF for r in REGS]
        got = list(x[:14])
        same = want[:13] == got[:13] and (want[13] ^ got[13]) & mask == 0
        if not same or uc.mem_read(0, SIZE) != ctypes.string_at(mem, SIZE):
            bad += 1
            print("%-24s %s" % (code.hex(" "), "memory differs" if same else " ".join(
                "%s %04X->%04X/%04X" % (n, r, w, g) for n, r, w, g in zip(NAMES, regs, want, got) if (w ^ g) & (mask if n == "EFLAGS" else 0xFFFF))))
            ctypes.memmove(mem, bytes(uc.mem_read(0, SIZE)), SIZE)
    print("%d instructions compared, %d differ" % (done, bad))
    return bad > 0


if __name__ == "__main__":
    sys.exit(main())
