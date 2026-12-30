#!/usr/bin/env python3
"""Checks writing to the IDE devices in emu.c: a small program (test_ide.asm) writes, flushes, reads back and provokes two errors.

usage: test_ide.py          needs a C compiler and as86 (Ubuntu package bin86)"""
import os
import subprocess
import sys
import tempfile

os.chdir(os.path.dirname(os.path.abspath(__file__)))
ROM = "../../original/roms/ROM_A7100/ZVE-K2771.10/ZVE-K2771.10.rom"
SECTORS = 4096                                      # size of the test device
OLD = bytes((i * 31 + i // 512) & 255 for i in range(SECTORS * 512))
PATTERN = b"".join((n * 0x5A37 & 0xFFFF).to_bytes(2, "little") for n in range(768))


def run(folder, *options):
    out = subprocess.run(["build/emu", "--rom", ROM, "--fd3", folder + "/t.img", "--seconds", "60", "--on", "MONITOR  A 7100", "~B:F3:_", *options],
                         capture_output=True, text=True).stdout
    text = " ".join(out.split())
    lines = ["WRITE 5000", "FLUSH 5000", "READ 5000", "SAME DATA"]
    return text, [line for line in lines if line not in text] + (["message of the simulation"] if "!!!" in text else [])


def main():
    os.makedirs("build", exist_ok=True)
    subprocess.run(["cc", "-O2", "-o", "build/emu", "emu.c"], check=True)
    bad = 0
    with tempfile.TemporaryDirectory() as folder:
        disk, saved = folder + "/disk", folder + "/saved"
        subprocess.run(["as86", "-w-", "-0", "-b", folder + "/t.img", "test_ide.asm"], check=True)
        os.truncate(folder + "/t.img", 653312)
        with open(disk, "wb") as f:
            f.write(OLD)

        text, faults = run(folder, "--hd1", disk, "--save-hd1", saved, "--ide-bad", "2000")
        faults += [line for line in ("BAD SECTOR 5140", "BEHIND THE END 5110", "IDE TEST DONE") if line not in text]
        new = bytearray(OLD)
        new[1000 * 512:1003 * 512] = PATTERN
        new[1999 * 512:2000 * 512] = PATTERN[:512]          # written before the bad sector stopped the command
        if not os.path.exists(saved) or open(saved, "rb").read() != new:
            faults.append("contents of the saved image")
        if open(disk, "rb").read() != OLD:
            faults.append("the image itself was changed")
        print("image, bad sector, end of the device  ", faults or "ok")
        bad += bool(faults)

        os.remove(saved)
        text, faults = run(folder, "--save-hd1", saved)     # no image: the device is empty until the first write
        data = open(saved, "rb").read() if os.path.exists(saved) else b""
        if len(data) != 1000944 * 512 or data[1000 * 512:1003 * 512] != PATTERN or any(data[:1000 * 512]):
            faults.append("contents of the saved image")
        print("device without an image               ", faults or "ok")
        bad += bool(faults)
    sys.exit(bad > 0)


main()
