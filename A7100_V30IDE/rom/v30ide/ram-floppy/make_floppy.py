#!/usr/bin/env python3
"""Make a boot floppy that runs the new ROM in the RAM, to test it before the EPROMs are changed.

The sources of the ROM are assembled a second time with the few changes in CHANGES. The result is compared with the real
image: except for the listed places only the segment numbers in far jumps and calls may differ.

usage: make_floppy.py          in the folder of the ROM, after "make"; needs as86
Output: build/v30ide-ram.img (653312 bytes, for a Gotek), build/ram/v30ide-ram.rom (the copy of the ROM)
"""
import os
import shutil
import subprocess
import sys

sys.path.insert(0, ".")
from rom_image import read_symbols, set_monitor_version  # noqa: E402

ORIGINAL = "../../../original/roms/ROM_A7100/src/"
WORK = "build/ram/"
RUN_SEG = 0xF000                # as in load.s
SIZE = 0x8000
FLOPPY = 653312
OWN_SIZE = 4 * 256              # load.s
KESSEG = 0xFD0D
ROMSEG = 0xF800

# file, old text, new text, how often. All changes keep the length of the code
CHANGES = [
    ("equ.s", "ROMSEG = 0xf800", "ROMSEG = 0x%04x" % RUN_SEG, 1),
    ("equ.s", "KESSEG = 0xfd0d", "KESSEG = 0x%04x" % (KESSEG - ROMSEG + RUN_SEG), 1),
    ("ram.s", "RAM_TOP = 0xf800", "RAM_TOP = 0x%04x" % RUN_SEG, 1),
    ("clock.s", "mov     ax,#ROMSEG", "mov     ax,#0xf800", 2),        # the sums are those of the real EPROMs
    ("title.s", "V30IDE VERSION, 20", "V30IDE FROM RAM 20", 1),
    ("start.s", "mov     bx,#test_screen\n", "mov     bx,#test_screen_ram\n", 1),
    ("vectors.s", "rom_free_end:", "        include ram_screen.s\nrom_free_end:", 1),
]


def assemble():
    """Assemble the changed sources in WORK, return the image and its symbols."""
    shutil.rmtree(WORK, ignore_errors=True)
    os.makedirs(WORK)
    for folder in (ORIGINAL, "./", "ram-floppy/"):
        for name in os.listdir(folder):
            if name.endswith(".s"):
                text = open(folder + name).read().replace("include " + ORIGINAL, "include o_")
                for file, old, new, number in CHANGES:
                    if file == name and (folder == ORIGINAL) == (name == "equ.s"):
                        if text.count(old) != number:
                            sys.exit("%s: %r not found %d times" % (name, old, number))
                        text = text.replace(old, new)
                open(WORK + ("o_" if folder == ORIGINAL else "") + name, "w").write(text)
    subprocess.run(["as86", "-0", "-b", "a.bin", "-l", "a.lst", "-s", "a.sym", "v30ide.s"], cwd=WORK, check=True)
    subprocess.run([sys.executable, ORIGINAL + "asm86_regreg.py", WORK + "a.bin", WORK + "a.lst", WORK + "a.tmp"], check=True,
                   stdout=subprocess.DEVNULL)
    subprocess.run(["as86", "-0", "-b", "load.bin", "load.s"], cwd=WORK, check=True)
    return bytearray(open(WORK + "a.tmp", "rb").read()), read_symbols(WORK + "a.sym")


def compare(image, symbols, rom, rom_symbols):
    """Count the differences and stop if there is one that CHANGES does not explain."""
    for name, value in rom_symbols.items():
        if name != "rom_free_end" and name in symbols and symbols[name] != value and name not in ("ROMSEG", "KESSEG", "RAM_TOP"):
            sys.exit("%s has moved" % name)
    begin, end = rom_symbols["rom_free_end"], symbols["rom_free_end"]
    if any(rom[begin:end]):
        sys.exit("the place for ram_screen.s is not empty")
    title = range(rom_symbols["txt_title"], rom.index(0, rom_symbols["txt_title"]))
    segments, others = 0, []
    at = 0
    while at < SIZE:
        if image[at] == rom[at] or at in title or begin <= at < end:
            at += 1
            continue
        for new, old in ((RUN_SEG, ROMSEG), (RUN_SEG + KESSEG - ROMSEG, KESSEG)):
            if any(image[a:a + 2] == new.to_bytes(2, "little") and rom[a:a + 2] == old.to_bytes(2, "little") for a in (at - 1, at)):
                segments += 1
                at += 1
                break
        else:
            others.append(at)
            at += 1
    # the only other difference is the address of the test of the terminal card
    if not others or max(others) - min(others) > 1:
        sys.exit("unexpected differences at " + " ".join("%04X" % a for a in others))
    print("The copy for the RAM differs from build/v30ide.rom in %d segment numbers, the title, the test of the terminal card and %d bytes "
          "of added code; all addresses are the same" % (segments, end - begin))


def main():
    rom = open("build/v30ide.rom", "rb").read()
    rom_symbols = read_symbols("build/v30ide.sym")
    image, symbols = assemble()
    for word in ("rom_fix_low", "rom_fix_high", "rom_sum"):     # values from rom_image.py
        at = rom_symbols[word]
        image[at:at + 2] = rom[at:at + 2]
    set_monitor_version(image, symbols)
    compare(image, symbols, rom, rom_symbols)
    open(WORK + "v30ide-ram.rom", "wb").write(image)

    load = bytearray(open(WORK + "load.bin", "rb").read())
    if len(load) > OWN_SIZE or load[0] == 1:
        sys.exit("load.s is too long, or its first byte is 1")
    load += bytes(OWN_SIZE - len(load))
    total = sum(int.from_bytes(image[a:a + 2], "little") for a in range(0, SIZE, 2)) & 0xFFFF
    load[0x200:0x202] = total.to_bytes(2, "little")
    disk = load + image                                         # block n is at n * 256
    disk += bytes(FLOPPY - len(disk))
    open("build/v30ide-ram.img", "wb").write(disk)
    print("build/v30ide-ram.img: floppy with the ROM, %d bytes" % len(disk))


if __name__ == "__main__":
    main()
