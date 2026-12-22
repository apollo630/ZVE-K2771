#!/usr/bin/env python3
"""Change register-to-register instructions of as86 to the coding of ASM86.

The 8086 has two codings for instructions like "mov ax,bx": the direction bit
(bit 1 of the opcode) selects if the reg field of the second byte is the source
or the destination. as86 generates 89 D8 (reg = source), Intel's ASM86, which
was used for the original ROM, generates 8B C3 (reg = destination). Both do the
same, but the ROM check sum and a byte-by-byte comparison need the original
form. as86 has no option for this, so this script changes the binary file. The
listing file tells where the instructions are.

usage: asm86_regreg.py as86.bin as86.lst output.rom
"""
import re
import sys

MNEMONICS = {"add", "or", "adc", "sbb", "and", "sub", "xor", "cmp", "mov"}
# line number (with a letter in include files), address, opcode bytes, source text
LINE = re.compile(r"^\s*[a-z]?\d+ ([0-9A-F]{4}) +([0-9A-F]{4}) .*?\s([a-z]+)\s")


def convert(image, listing):
    """Patch image (bytearray) in place, return the number of changes."""
    count = 0
    for line in listing:
        match = LINE.match(line)
        if not match or match[3] not in MNEMONICS:
            continue
        addr = int(match[1], 16)
        opcode, modrm = bytes.fromhex(match[2])
        is_alu = opcode < 0x40 and opcode & 0x04 == 0
        is_mov = opcode in (0x88, 0x89)
        if not (is_alu or is_mov) or opcode & 0x02 or modrm < 0xC0:
            continue
        if image[addr:addr + 2] != bytes((opcode, modrm)):
            sys.exit("%04X: listing and binary file do not match" % addr)
        image[addr] = opcode | 0x02
        image[addr + 1] = 0xC0 | (modrm & 0x07) << 3 | (modrm >> 3) & 0x07
        count += 1
    return count


def main():
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    with open(sys.argv[1], "rb") as f:
        image = bytearray(f.read())
    with open(sys.argv[2], encoding="latin-1") as f:
        count = convert(image, f)
    with open(sys.argv[3], "wb") as f:
        f.write(image)
    print("%s: %d bytes, %d instructions changed" % (sys.argv[3], len(image), count))


if __name__ == "__main__":
    main()
