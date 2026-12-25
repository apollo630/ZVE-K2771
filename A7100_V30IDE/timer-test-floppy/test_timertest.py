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
GOOD, ACCESS, COUNT = "NO ERRORS", "ACCESSES FAIL, COUNTING IS GOOD", "TIMERS COUNT WRONG, ACCESSES ARE GOOD"

CASES = [           # name, ROM, options, result with the slow clock, result at 15 MHz, columns with errors (0-8 slow, 9-17 fast)
    ("good timers, new ROM", NEW, "", GOOD, GOOD, []),
    ("good timers, patched ROM", OLD, "", GOOD, GOOD, []),
    ("3 of 100 accesses fail at 15 MHz", NEW, "--pit-noise 0.03,2", GOOD, ACCESS, range(9, 15)),
    ("timer 2 is not loaded at 15 MHz", NEW, "--pit-lost 2,40,1000000", GOOD, ACCESS, [11, 14]),    # a few old numbers fit by chance
    ("timer 2 loses 1 of 100 clocks after 14 s", NEW, "--pit-slip 2,14", COUNT, COUNT, [8, 17]),
]


def run(case):
    name, rom, options, slow, fast, columns = case
    text = subprocess.run([EMU, "--rom", rom, "--fd3", "timertest.img", "--seconds", "200", "--idle", "20", *options.split()], capture_output=True, text=True).stdout
    rows = [[int(n) for n in line.split("|")[1].split()] for line in text.splitlines() if re.search(r" s \|( +\d+){19}$", line)]
    bad = []
    if [row[0] for row in rows] != list(range(0, 120, 15)):
        bad.append("rows of the table: %s" % [row[0] for row in rows])
    found = [n for n in range(18) if sum(row[n + 1] for row in rows)]
    if found != list(columns):
        bad.append("errors in the columns %s" % found)
    for expected in (">>> SLOW CLOCK: " + slow, ">>> 15 MHz:     " + fast, "*Break* at 1000:"):
        if expected not in text:
            bad.append("missing: " + expected)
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
