#!/usr/bin/env python3
"""Runs timertest.img in the fast simulation (../sim/emu.c) without and with faults and checks the results.

usage: test_timertest.py       after build.sh and "make" in ../rom/v30ide; needs a C compiler
"""
import concurrent.futures
import os
import re
import subprocess
import sys

os.chdir(os.path.dirname(os.path.abspath(__file__)))
EMU = "../sim/build/emu"
OLD, NEW = "../rom/ZVE-K2771.10.rom.patched", "../rom/v30ide/build/v30ide.rom"
WAYS = ["SLOW", "15MHz", "MIXED"]
ALL = set(WAYS)

# Name, ROM, options, then for the timers 2-0 and 1-0: rows (ways) in which START, JUMP, STEP must have errors; the others
# must have none. None = not checked. At last a size (regular expression) that must be under the most frequent ones. The sizes of
# timer 1 vary by a few units, and which one is the most frequent depends on the moment of every reading
NOTHING = [set(), set(), set()]
CASES = [
    ("good timers, new ROM", NEW, "", NOTHING, NOTHING, None),
    ("good timers, patched ROM", OLD, "", NOTHING, NOTHING, None),
    ("timer 2: bit 5 is wrong in 1 of 100 readings", NEW, "--pit-bit 2,5,0.01", [None, ALL, None], NOTHING, r"-32\*"),
    ("timer 1: bit 3 is wrong in 1 of 100 readings", NEW, "--pit-bit 1,3,0.01", NOTHING, [None, ALL, None], r"[+-]6[0-8]\*"),
    ("timer 2 loses 1 of 100 clocks", NEW, "--pit-slip 2,14", [None, set(), ALL], NOTHING, r"-15\*"),
    ("timer 1 loses 1 of 100 clocks", NEW, "--pit-slip 1,14", NOTHING, [None, None, ALL], r"-17\*"),
    ("1 of 100 accesses fails at 15 MHz", NEW, "--pit-noise 0.01,3", 3 * [{"15MHz"}], 3 * [{"15MHz"}], None),
]


def run(case):
    name, rom, options, pair2, pair1, size = case
    text = subprocess.run([EMU, "--rom", rom, "--fd3", "timertest.img", "--seconds", "200", "--idle", "20", *options.split()], capture_output=True, text=True).stdout
    rows = []
    for line in text.splitlines():                      # columns: 0 time, 4 way, 10 to 24 three numbers, 26 sizes, 44 to 58 three numbers, 60 sizes
        found = re.search(r" s \| ( *\d+ )(SLOW |15MHz|MIXED) (.*)$", line)
        if found:
            rest = found.group(3).ljust(80)
            rows.append((int(found.group(1)), found.group(2).strip(), [int(n) for n in (rest[:15] + rest[34:49]).split()], rest[15:34] + rest[49:]))
    bad = []
    if [(row[0], row[1]) for row in rows] != [(t, way) for t in range(0, 75, 15) for way in WAYS]:
        bad.append("rows of the table: %s" % [(row[0], row[1]) for row in rows])
    for n, expected in enumerate(pair2 + pair1):
        ways = {row[1] for row in rows if row[2][n]}
        if expected is not None and ways != expected:
            bad.append("%s %s: errors in %s" % (["2-0", "1-0"][n // 3], ["START", "JUMP", "STEP"][n % 3], sorted(ways)))
    if size and not any(re.search(size, row[3]) for row in rows):
        bad.append("no size " + size)
    examples = re.findall(r"^\|(SLOW|15MHz|MIXED) +[12]-0(?: +-?\d+){9}  AT \d:(?: [0-9A-F]{4}){3} *\|$", text, re.M)
    if set(examples) != {row[1] for row in rows if any(row[2])}:
        bad.append("examples: %s" % examples)
    if "*Break* at 1000:" not in text:
        bad.append("not back in the monitor")
    if max(len(line.split("| ", 1)[-1]) for line in text.splitlines() if " s |" in line) > 80:
        bad.append("line too long")
    return name, bad, text


def main():
    os.makedirs("../sim/build", exist_ok=True)
    subprocess.run(["cc", "-O2", "-o", EMU, "../sim/emu.c"], check=True)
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
