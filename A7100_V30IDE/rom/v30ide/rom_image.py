#!/usr/bin/env python3
"""Finish the image of the V30IDE ROM.

1. Compare the monitor (0000 to 2CCF) with the original ROM. Only the parts in CHANGED may differ, so the monitor is
   the well-known one. Then set its version (msg_monitor) to V1.3.
2. Set the words rom_fix_low and rom_fix_high, so that the bytes of every EPROM add up to a sum with the low byte 0
   (without the check word). The self test uses this to name a bad EPROM.
3. Set the check word at 7FFE like the original ROM: sums of all bytes at even and at odd addresses, folded to 8 bits.
4. Write the complete image and the images of the four EPROMs.

usage: rom_image.py assembled.rom symbols.sym original.rom output.rom
       The images of the EPROMs get the names output-262.rom (even addresses from F8000 on), -260 (odd), -261 (even
       addresses from FC000 on) and -259 (odd).
"""
import sys

SIZE = 0x8000
CHECK_WORD = 0x7FFE
MONITOR_END = 0x2CD0
MONITOR_VERSION = b"V1.1", b"V1.3"   # old, new
CHANGED = [
    (0x0456, 0x0458, "command list: address of the letters"),
    (0x045E, 0x0460, "command list: address of the letters"),
    (0x046A, 0x046C, "command list: address of the routines"),
    (0x0780, 0x08C0, "boot command"),
    (0x1952, 0x1970, "delay_ms"),
]
# name, start address, end address
CHIPS = [(262, 0x0000, 0x4000), (260, 0x0001, 0x4000), (261, 0x4000, 0x8000), (259, 0x4001, 0x8000)]


def read_symbols(name):
    """Return the symbols of the as86 symbol file as {name: value}."""
    symbols = {}
    with open(name, encoding="latin-1") as f:
        for line in f:
            fields = line.split()
            if len(fields) == 4:
                symbols[fields[3]] = int(fields[1], 16)
    return symbols


def compare_monitor(image, original):
    """Stop if the monitor differs from the original ROM in other places than CHANGED."""
    for addr in range(MONITOR_END):
        if image[addr] != original[addr] and not any(start <= addr < end for start, end, _ in CHANGED):
            sys.exit("%04X: %02X differs from the original ROM (%02X)" % (addr, image[addr], original[addr]))


def set_monitor_version(image, symbols):
    """The text is in a file of the original ROM, which must not be changed."""
    old, new = MONITOR_VERSION
    at = image.index(old, symbols["msg_monitor"], symbols["msg_monitor"] + 32)
    image[at:at + len(new)] = new


def chip_sum(image, start, end):
    """Sum of all bytes of an EPROM without the check word."""
    return sum(image[start:min(end, CHECK_WORD):2])


def main():
    if len(sys.argv) != 5:
        sys.exit(__doc__)
    with open(sys.argv[1], "rb") as f:
        image = bytearray(f.read())
    symbols = read_symbols(sys.argv[2])
    with open(sys.argv[3], "rb") as f:
        original = f.read()
    output = sys.argv[4]
    if len(image) != SIZE:
        sys.exit("size is not %d bytes" % SIZE)
    compare_monitor(image, original)
    set_monitor_version(image, symbols)

    low, high = symbols["rom_fix_low"], symbols["rom_fix_high"]
    if low % 2 or high % 2 or not low < 0x4000 <= high < CHECK_WORD:
        sys.exit("rom_fix_low or rom_fix_high at a wrong address")
    for (_, start, end), fix in zip(CHIPS, (low, low + 1, high, high + 1)):
        image[fix] = 0
        image[fix] = -chip_sum(image, start, end) & 0xFF
    for odd in (0, 1):
        total = sum(image[odd:CHECK_WORD:2]) & 0xFFFF
        image[CHECK_WORD + odd] = (total + (total >> 8)) & 0xFF

    with open(output, "wb") as f:
        f.write(image)
    for name, start, end in CHIPS:
        with open("%s-%d.rom" % (output.removesuffix(".rom"), name), "wb") as f:
            f.write(image[start:end:2])
    print("%s: check word %s, code ends at %04X (%d bytes free)"
          % (output, image[CHECK_WORD:].hex(" ").upper(), symbols["rom_free_end"],
             symbols["rom_mark_1"] - symbols["rom_free_end"]))


if __name__ == "__main__":
    main()
