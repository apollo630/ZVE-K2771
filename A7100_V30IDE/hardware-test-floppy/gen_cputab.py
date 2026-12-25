#!/usr/bin/env python3
"""Makes cputab2.asm: arithmetic and logic instructions in every form (register, memory, constant; byte, word) with operands and results for test 09.

The results come from Unicorn. Needs: pip install unicorn. The output is in the repository, run this program only after a change of the list."""
import os

from unicorn import Uc, UC_ARCH_X86, UC_MODE_16
from unicorn import x86_const as X

CF, PF, AF, ZF, SF, DF, OF = 1, 4, 0x10, 0x40, 0x80, 0x400, 0x800
ALL = CF | PF | AF | ZF | SF | OF | DF
CELL = 0x4000                                               # SI = address of the word in the memory
REGS = [getattr(X, "UC_X86_REG_" + n) for n in "AX BX CX DX SI EFLAGS".split()]


def run(code, ax, cell, dx, flags):
    uc = Uc(UC_ARCH_X86, UC_MODE_16)
    uc.mem_map(0, 0x10000)
    uc.mem_write(0x1000, bytes(code))
    uc.mem_write(CELL, cell.to_bytes(2, "little"))
    for reg, value in zip(REGS, (ax, 0x3A96, 0x0003, dx, CELL, 0xF002 | flags)):
        uc.reg_write(reg, value)
    uc.emu_start(0x1000, 0x1000 + len(code), count=1)
    return uc.reg_read(REGS[0]), int.from_bytes(uc.mem_read(CELL, 2), "little"), uc.reg_read(REGS[3]), uc.reg_read(REGS[5]) & 0xFFFF


def cases():
    """(bytes, text, mask of the flags, operand sets)"""
    normal = [(0x5AC3, 0x8D7E, 0, CF), (0xE96A, 0x6A95, 0, 0)]
    for n, op in enumerate("ADD OR ADC SBB AND SUB XOR CMP".split()):
        mask = ALL & ~AF if op in ("OR", "AND", "XOR") else ALL
        for code, text in (([0x00, 0xD8], "AL,BL"), ([0x01, 0xD8], "AX,BX"), ([0x02, 0xC3], "AL,BL (2)"), ([0x03, 0xC3], "AX,BX (2)"),
                           ([0x00, 0x3C], "[SI],BH"), ([0x01, 0x1C], "[SI],BX"), ([0x02, 0x24], "AH,[SI]"), ([0x03, 0x04], "AX,[SI]"),
                           ([0x04, 0x7D], "AL,7D"), ([0x05, 0x96, 0xE9], "AX,E996")):
            yield [code[0] | n << 3] + code[1:], op + " " + text, mask, normal
        for code, text in (([0x80, 0x04, 0x81], "BYTE [SI],81"), ([0x81, 0x04, 0x5A, 0xC3], "WORD [SI],C35A"), ([0x83, 0x04, 0x95], "WORD [SI],-6B"),
                           ([0x81, 0xC0, 0x7E, 0x81], "AX,817E (2)")):
            yield [code[0], code[1] | n << 3] + code[2:], op + " " + text, mask, normal
    for code, text in (([0x84, 0x04], "[SI],AL"), ([0x85, 0x04], "[SI],AX"), ([0xA8, 0x81], "AL,81"), ([0xA9, 0x7E, 0x81], "AX,817E"),
                       ([0xF6, 0x04, 0x18], "BYTE [SI],18"), ([0xF7, 0x04, 0x81, 0x72], "WORD [SI],7281")):
        yield code, "TEST " + text, ALL & ~AF, normal
    edge = [(0x7FFF, 0x7FFF, 0, 0), (0x8000, 0x8000, 0, CF), (0x00FF, 0x00FF, 0, 0), (0x0000, 0x0000, 0, CF)]
    for code, text in (([0xFE, 0x04], "INC BYTE [SI]"), ([0xFE, 0x0C], "DEC BYTE [SI]"), ([0xFF, 0x04], "INC WORD [SI]"), ([0xFF, 0x0C], "DEC WORD [SI]"),
                       ([0xF6, 0x14], "NOT BYTE [SI]"), ([0xF7, 0x14], "NOT WORD [SI]"), ([0xF6, 0x1C], "NEG BYTE [SI]"), ([0xF7, 0x1C], "NEG WORD [SI]"),
                       ([0xFE, 0xC4], "INC AH"), ([0xF6, 0xDC], "NEG AH")):
        yield code, text, ALL, edge
    for n, op in ((0, "ROL"), (1, "ROR"), (2, "RCL"), (3, "RCR"), (4, "SHL"), (5, "SHR"), (7, "SAR")):
        for size in (0, 1):
            for by_cl in (0, 1):
                name = op + (" WORD [SI]" if size else " BYTE [SI]") + (",CL" if by_cl else ",1")
                mask = ALL & ~AF & ~(OF if by_cl else 0)
                if n < 4:
                    mask = CF | DF | (0 if by_cl else OF)
                yield [0xD0 | by_cl << 1 | size, 0x04 | n << 3], name, mask, normal
                yield [0xD0 | by_cl << 1 | size, 0xC0 | n << 3], name.replace("WORD [SI]", "AX").replace("BYTE [SI]", "AL"), mask, normal[:1]
    for code, text in (([0xF6, 0x24], "MUL BYTE [SI]"), ([0xF7, 0x24], "MUL WORD [SI]"), ([0xF6, 0x2C], "IMUL BYTE [SI]"), ([0xF7, 0x2C], "IMUL WORD [SI]"),
                       ([0xF6, 0xE7], "MUL BH"), ([0xF6, 0xEB], "IMUL BL"), ([0xF7, 0xEB], "IMUL BX")):
        yield code, text, CF | OF | DF, normal
    yield [0xF6, 0x34], "DIV BYTE [SI]", DF, [(0x5AC3, 0x8D7E, 0, 0), (0x00FE, 0x1207, 0, 0)]
    yield [0xF7, 0x34], "DIV WORD [SI]", DF, [(0x5AC3, 0x8D7E, 0x7B31, 0), (0xFFFF, 0x0007, 0x0006, 0)]
    yield [0xF6, 0x3C], "IDIV BYTE [SI]", DF, [(0xE96A, 0x00CD, 0, 0), (0x1234, 0x0055, 0, 0), (0xF123, 0x0048, 0, 0)]
    yield [0xF7, 0x3C], "IDIV WORD [SI]", DF, [(0x5AC3, 0x8D7E, 0xE123, 0), (0x5AC3, 0x7D7E, 0xE123, 0), (0x5AC3, 0x8D7E, 0x1ABC, 0)]
    for code, text in ((0xF8, "CLC"), (0xF9, "STC"), (0xF5, "CMC"), (0xFC, "CLD"), (0xFD, "STD")):
        yield [code], text, ALL, [(0, 0, 0, 0), (0, 0, 0, ALL)]


def main():
    out = ["; Made by gen_cputab.py. Code (6 bytes), before: AX, word in the memory, DX, flags; afterwards: the same; mask for the flags",
           "        .even", "cputab2:"]
    count = 0
    for code, text, mask, sets in cases():
        for ax, cell, dx, flags in sets:
            ax2, cell2, dx2, flags2 = run(code, ax, cell, dx, flags)
            data = (code + [0x90] * 6)[:6]
            out.append("        .byte   " + ",".join("0x%02x" % b for b in data) + "                 ; " + text)
            out.append("        .word   " + ",".join("0x%04x" % w for w in (ax, cell, dx, flags, ax2, cell2, dx2, flags2 & mask, mask)))
            count += 1
    out += ["cputab29:", ""]
    with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "cputab2.asm"), "w") as f:
        f.write("\n".join(out))
    print(count, "lines,", count * 24, "bytes")


main()
