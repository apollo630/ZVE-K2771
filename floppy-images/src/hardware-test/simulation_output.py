#!/usr/bin/env python3
"""Writes simulation-output.txt: the screen output of hwtest.img in the fast simulation (../../../A7100_V30IDE/sim/emu.c), with a standard A7100 and
with the A7100_V30IDE.

usage: simulation_output.py          after build.sh and "make" in ../../../A7100_V30IDE/rom/v30ide; needs a C compiler
"""
import os
import re
import shutil
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

os.chdir(os.path.dirname(os.path.abspath(__file__)))
EMU = "../../../A7100_V30IDE/sim/build/emu"
FLOPPY = "build/output.img"                                             # is written by test 15
STD = "--rom ../../../original/roms/ROM_A7100/ZVE-K2771.10/ZVE-K2771.10.rom --8086 --slow 4.9152 --no-ide --ops 3 --asp "
IDE = "--rom ../../../A7100_V30IDE/rom/v30ide/build/v30ide.rom --asp "
PARTS = [["END)", "Y"]] * 7
LINES, SCREEN = 0, 1

RUNS = [                                            # title, options, keys, further texts with keys, what is shown
    ("Standard A7100: 8086, 3 memory cards OPS, KGS, KES, ASP. All tests", STD, "~T_", [], LINES),
    ("Standard A7100 with the terminal card ABS: test of the card with its reset", STD + "--abs", "~T 1D_", [], LINES),
    ("A7100_V30IDE: V30, 992 KByte without parity, KGS, KES, ASP, two IDE devices. All tests", IDE, "~T_", [], LINES),
    ("Tests with test plugs", IDE + "--plugs", "~T 1B 1C 13_", [["(Y/N)?", "Y"]] * 3, LINES),
    ("Test 15: format a floppy, write, message of the drive", IDE + "--fd1 %s --fd-change 1,115" % FLOPPY, "~T 15_~~1~FORMAT_", [], LINES),
    ("Test 1D alone: reset, characters, test picture of the KGS", IDE, "~T 1D_", [], LINES),
    ("Test 22: the keys a, b and twice ESC", IDE, "~T 22_~~ab\33\33", [], LINES)] + [
    ("Test 21, part %d: screen" % (n + 1), IDE, "~T 21_", PARTS[:n], SCREEN) for n in range(7)] + [
    ("Test 21: result", IDE, "~T 21_", PARTS, SCREEN),
    ("Fault: one memory bit cannot become 0", IDE + "--ram-fault 0x45678", "~T 02 04 33_", [], LINES),
    ("Fault: parity bit of a memory card OPS", STD + "--parity-fault 0x45678", "~T 02 04 06_", [], LINES),
    ("Fault: memory too slow for 15 MHz", IDE + "--ram-slow 100000", "~T 02 33_", [], LINES),
    ("Fault: RAM of the disk controller, reported by its diagnosis", IDE + "--bad-kes", "~C S_~T 1E_", [], LINES),
    ("Fault: floppy with an unreadable cylinder", IDE + "--fd1 hwtest.img --fd-bad 1,20", "~T 14_", [], LINES)]


def run(entry):
    title, options, keys, more, kind = entry
    for start in [], ["--on", "MONITOR  A 7100", "~B :F3:_"]:           # if the ACT finds the fault, too: start from the monitor
        command = [EMU, *options.split(), "--fd3", "hwtest.img", "--seconds", "1200", "--idle", "40", *start, "--on", "TEST>", keys]
        for pair in more:
            command += ["--on", *pair]
        out = subprocess.run(command, capture_output=True, text=True).stdout
        if "appeared: TEST>" not in out:
            break
    if kind == SCREEN:
        lines = [line for line in out.splitlines() if line.startswith("|") and len(line) == 82]
        return title, "+%s+\n%s\n+%s+" % ("-" * 80, "\n".join(lines[-25:]), "-" * 80)
    lines = [line for line in out.splitlines() if re.match(r" *\d+\.\d+ s \| ", line)]
    begin = "HARDWARE TEST" if "All tests" in title else "TEST>"        # the start is the same with the others
    first = next((i for i, line in enumerate(lines) if begin in line), None)
    if first is None:
        sys.exit("%s: no output\n%s" % (title, out))
    return title, "\n".join(line.rstrip() for line in lines[first:])


def main():
    os.makedirs("build", exist_ok=True)
    os.makedirs("../../../A7100_V30IDE/sim/build", exist_ok=True)
    subprocess.run(["cc", "-O2", "-o", EMU, "../../../A7100_V30IDE/sim/emu.c"], check=True)
    shutil.copy("hwtest.img", FLOPPY)
    with open("texts.asm", encoding="ascii") as source:
        version = re.search(r'"(HARDWARE TEST.*V\d.*)"', source.read()).group(1)
    with ThreadPoolExecutor(os.cpu_count()) as pool:
        results = list(pool.map(run, RUNS))
    with open("simulation-output.txt", "w", encoding="ascii") as target:
        target.write("%s\nOutput in the simulation (sim/emu.c), not of a real computer. Seconds since the computer was switched on, screen.\n" % version
                     + "Made by simulation_output.py. Blinking, bright, inverse and underlined text is not shown, # is a character of the second set.\n")
        for number, (title, text) in enumerate(results, 1):
            target.write("\n\n%s\n%d. %s\n%s\n\n%s\n" % ("=" * 100, number, title, "=" * 100, text))


main()
