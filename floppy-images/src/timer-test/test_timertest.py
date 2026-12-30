#!/usr/bin/env python3
"""Runs timertest.img in the fast simulation (../../../A7100_V30IDE/sim/emu.c) without and with faults and checks the results.

usage: test_timertest.py       after build.sh and "make" in ../../../A7100_V30IDE/rom/v30ide; needs a C compiler
"""
import concurrent.futures
import os
import re
import subprocess
import sys

os.chdir(os.path.dirname(os.path.abspath(__file__)))
EMU = "../../../A7100_V30IDE/sim/build/emu"
OLD, NEW = "../../../original/roms/ROM_A7100/ZVE-K2771.10/ZVE-K2771.10.rom", "../../../A7100_V30IDE/rom/v30ide/build/v30ide.rom"
WAYS = ["ALL SLOW", "ALL 15MHz", "ONE SLOW", "ONE 15MHz"]
ALL, FAST, LATCHED = set(WAYS), {"ALL 15MHz", "ONE 15MHz"}, {"ALL SLOW", "ALL 15MHz"}

# Name, ROM, options, then for the timers 2-0 and 1-0: rows (ways) in which START, JUMP, STEP must have errors; the others
# must have none. None = not checked. At last a size (regular expression) that must be under the most frequent ones. The sizes of
# timer 1 vary by a few units, and which one is the most frequent depends on the moment of every reading, so also on the wait states
NOTHING = [set(), set(), set()]
SOME = "ALL"            # errors, but only in the rows ALL; in which of them, depends on the moments of the accesses
LATCHES = "--pit-latches 3 "
CASES = [
    ("PIT as on the card, new ROM", NEW, "", [None, SOME, None], [None, SOME, None], r"[+]"),
    ("PIT as on the card, original ROM", OLD, "", [None, SOME, None], [None, SOME, None], r"[+]"),
    ("PIT that holds all values", NEW, LATCHES, NOTHING, NOTHING, None),
    ("timer 2: bit 5 is wrong in 1 of 100 readings", NEW, LATCHES + "--pit-bit 2,5,0.01", [None, ALL, None], NOTHING, r"-32\*"),
    ("timer 1: bit 3 is wrong in 1 of 100 readings", NEW, LATCHES + "--pit-bit 1,3,0.01", NOTHING, [None, ALL, None], r"[+-]6[0-8]\*"),
    ("timer 2 loses 1 of 100 clocks", NEW, LATCHES + "--pit-slip 2,14", [None, set(), ALL], NOTHING, r"-15\*"),
    ("timer 1 loses 1 of 100 clocks", NEW, LATCHES + "--pit-slip 1,14", NOTHING, [None, None, ALL], r"-1[3-9]\*"),
    ("1 of 100 accesses fails at 15 MHz", NEW, LATCHES + "--pit-noise 0.01,3", 3 * [FAST], 3 * [FAST], None),
]


def run(case):
    name, rom, options, pair2, pair1, size = case
    start = ["--on", "MONITOR  A 7100", "~B:F3:_"] if rom == OLD else []    # its ACT stops with 992 KByte: start from the monitor
    text = subprocess.run([EMU, "--rom", rom, "--fd3", "timertest.img", "--seconds", "200", "--idle", "20", *options.split(), *start], capture_output=True, text=True).stdout
    rows = []
    for line in text.splitlines():                      # columns: 0 time, 4 way, 13 to 27 three numbers, 29 sizes, 46 to 60 three numbers, 62 sizes
        found = re.search(r" s \| ( *\d+ )((?:ALL|ONE) (?:SLOW |15MHz))(.*)$", line)
        if found:
            rest = found.group(3).ljust(80)
            rows.append((int(found.group(1)), found.group(2).strip(), [int(n) for n in (rest[:15] + rest[33:48]).split()], rest[15:33] + rest[48:]))
    bad = []
    if [(row[0], row[1]) for row in rows] != [(t, way) for t in range(0, 60, 20) for way in WAYS]:
        bad.append("rows of the table: %s" % [(row[0], row[1]) for row in rows])
    for n, expected in enumerate(pair2 + pair1):
        ways = {row[1] for row in rows if row[2][n]}
        if ways and ways <= LATCHED and expected == SOME:
            continue
        if expected is not None and ways != expected:
            bad.append("%s %s: errors in %s" % (["2-0", "1-0"][n // 3], ["START", "JUMP", "STEP"][n % 3], sorted(ways)))
    if size and not any(re.search(size, row[3]) for row in rows):
        bad.append("no size " + size)
    examples = re.findall(r"^\|((?:ALL|ONE) (?:SLOW|15MHz)) +[12]-0(?: +-?\d+){9} AT \d:(?: [0-9A-F]{4}){3} *\|$", text, re.M)
    if set(examples) != {row[1] for row in rows if any(row[2])}:
        bad.append("examples: %s" % examples)
    total = [sum(sum(row[2]) for row in rows if row[1][:3] == way) for way in ("ALL", "ONE")]
    if ">>> ERRORS WITH ALL: %d, WITH ONE: %d" % tuple(total) not in text:
        bad.append("totals, expected %s" % total)
    if SOME in pair2 and total[1]:
        bad.append("errors in the rows ONE")
    if "*Break* at 1000:" not in text:
        bad.append("not back in the monitor")
    if max(len(line.split("| ", 1)[-1]) for line in text.splitlines() if " s |" in line) > 80:
        bad.append("line too long")
    return name, bad, text


def main():
    os.makedirs("../../../A7100_V30IDE/sim/build", exist_ok=True)
    subprocess.run(["cc", "-O2", "-o", EMU, "../../../A7100_V30IDE/sim/emu.c"], check=True)
    failed = 0
    with concurrent.futures.ThreadPoolExecutor(os.cpu_count()) as pool:
        for name, bad, text in pool.map(run, CASES):
            failed += bool(bad)
            print("BAD " if bad else "ok  ", name, *["\n       " + b for b in bad])
            if bad:
                print(text[-2500:])
    print(len(CASES), "cases,", failed, "bad")
    sys.exit(failed > 0)


main()
