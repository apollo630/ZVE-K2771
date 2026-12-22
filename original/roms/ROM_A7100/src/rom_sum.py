#!/usr/bin/env python3
"""Check (or with --fix correct) the check sum in the last word of the ROM.

The self test ACT adds all even and all odd bytes from 0000 to 7FFD separately
as 16-bit sums, adds the high and the low byte of each sum and compares the
results with the bytes at 7FFE (even addresses) and 7FFF (odd addresses). See
rom_test in act_rom.s.

usage: rom_sum.py [--fix] file.rom
"""
import sys


def check_sum(image):
    """Return the two check sum bytes for a 32 KByte image."""
    result = bytearray()
    for start in (0, 1):
        total = sum(image[start:0x7FFE:2]) & 0xFFFF
        result.append(((total >> 8) + total) & 0xFF)
    return bytes(result)


def main():
    args = sys.argv[1:]
    fix = "--fix" in args
    if fix:
        args.remove("--fix")
    if len(args) != 1:
        sys.exit(__doc__)
    with open(args[0], "rb") as f:
        image = bytearray(f.read())
    if len(image) != 0x8000:
        sys.exit("%s: size is not 32768 bytes" % args[0])
    stored, expected = bytes(image[0x7FFE:]), check_sum(image)
    if stored == expected:
        print("%s: check sum %s is correct" % (args[0], stored.hex(" ").upper()))
    elif fix:
        image[0x7FFE:] = expected
        with open(args[0], "wb") as f:
            f.write(image)
        print("%s: check sum changed to %s" % (args[0], expected.hex(" ").upper()))
    else:
        sys.exit("%s: check sum is %s, should be %s"
                 % (args[0], stored.hex(" ").upper(), expected.hex(" ").upper()))


if __name__ == "__main__":
    main()
