#!/usr/bin/env python3
"""Runs cftest.img in the fast simulation (../../../A7100_V30IDE/sim/emu.c) with good, missing and faulty CF cards and checks the results.

usage: test_cftest.py          after build.sh and "make" in ../../../A7100_V30IDE/rom/v30ide; needs a C compiler
"""
import os
import subprocess
import sys

os.chdir(os.path.dirname(os.path.abspath(__file__)))
EMU = "../../../A7100_V30IDE/sim/build/emu"
OLD, NEW = "../../../original/roms/ROM_A7100/ZVE-K2771.10/ZVE-K2771.10.rom", "../../../A7100_V30IDE/rom/v30ide/build/v30ide.rom"
READY = "BOTH DEVICES"                                  # end of the menu
GOOD = [">>> 0: WORKS", ">>> 1: WORKS"]


def one(result):                                    # expected results if only device 1 has a problem
    return [">>> 0: WORKS", ">>> 1: " + result]


CASES = [                                           # name, ROM, options, keys, expected lines in this order
    ("good card", OLD, "", "~C", ["=== TEST 1: CISCO ==="] + GOOD),
    ("good card, new ROM", NEW, "", "~C", ["=== TEST 1: CISCO ==="] + GOOD),
    ("no card", OLD, "--hd1 none", "~0", ["TEST 1: NO CARD"] + one("NO CARD, OR IT DOES NOT ANSWER")),
    ("no DOM", OLD, "--hd0 none", "~n", ["TEST 1: NO-NAME (MEMORYPARTNER)", ">>> 0: STATUS 00: REGISTERS WORK, BUT NO DATA AFTER IDENTIFY", ">>> 1: WORKS"]),
    ("no DOM, no card", OLD, "--hd0 none --hd1 none", "~_", ["TEST 1: OTHER CARD", ">>> 0: NO ANSWER, THE STATUS IS ALWAYS FF", ">>> 1: NO ANSWER, THE STATUS IS ALWAYS FF"]),
    ("needs 3 s after the reset", OLD, "--ide-ready1 3000", "~M", ["TEST 1: MEDION", "READY AFTER 2999 MS"] + GOOD),
    ("open data lines", OLD, "--cf open", "~C", one("NO ANSWER, THE DATA LINES ARE OPEN")),
    ("always FF", OLD, "--cf ff", "~C", one("NO ANSWER, THE STATUS IS ALWAYS FF")),
    ("memory mode", OLD, "--cf memory", "~C", one("ANSWERS READS, IGNORES WRITES: NOT IN IDE MODE?")),
    ("hangs in reset", OLD, "--cf hangs", "~C", one("ALL REGISTERS 80 (BUSY): THE CARD IS IN RESET OR HANGS")),
    ("never seen by device 0", OLD, "--cf mute", "~C", ["BLIND OK, FAST 0 WRONG", "CF CARD-SIM SLAVE 512MB"] + one("CARD WORKS, BUT DEVICE 0 COVERS ITS STATUS: NOT SEEN AT RESET")),
    ("seen after the restart", OLD, "--cf unseen --restart", "~C", one("CARD WORKS, BUT DEVICE 0 COVERS ITS STATUS: NOT SEEN AT RESET")
     + ["RESTART", "(soft reset)", "CF CARD TEST 1.1", "TEST 1: NO-NAME"] + GOOD, "", "BOTH DEVICES", "~R", "MONITOR  A 7100", "~B:F3:_", "BOTH DEVICES", "~N"),
    ("always busy", OLD, "--cf busy", "~C", one("STAYS BUSY AFTER THE RESET")),
    ("IDENTIFY refused", OLD, "--cf abort", "~C", one("PRESENT, BUT IDENTIFY ENDS WITH AN ERROR")),
    ("no data", OLD, "--cf nodata", "~C", one("PRESENT, BUT NO DATA AFTER IDENTIFY")),
    ("answers like device 0", OLD, "--cf same", "~C", one("THE SAME DEVICE AS DEVICE 0")),
    ("no LBA", OLD, "--cf nolba", "~C", one("WORKS, BUT DOES NOT KNOW LBA")),
    ("registers too slow", OLD, "--cf slowreg", "~C", one("WORKS WITH THE SLOW CLOCK, REGISTER ERRORS AT 15 MHZ")),
    ("data too slow", OLD, "--cf slowdata", "~C", one("WORKS WITH THE SLOW CLOCK, IDENTIFY FAILS AT 15 MHZ")),
    ("inserted later", OLD, "--cf-in 45", "~0", ["TEST 1: NO CARD"] + one("NO CARD, OR IT DOES NOT ANSWER")
     + ["TEST 2: SANDISK"] + GOOD, "~~~~~~~~~~~~S"),
    ("end", OLD, "", "~E", ["*Break* at 1000:"]),
]


def main():
    os.makedirs("../../../A7100_V30IDE/sim/build", exist_ok=True)
    subprocess.run(["cc", "-O2", "-o", EMU, "../../../A7100_V30IDE/sim/emu.c"], check=True)
    bad = 0
    for name, rom, options, keys, expected, *more in CASES:
        command = [EMU, "--rom", rom, "--fd3", "cftest.img", "--seconds", "200", *options.split()]
        if rom == OLD:                              # its ACT stops with 992 KByte: start from the monitor
            command += ["--on", "MONITOR  A 7100", "~B:F3:_"]
        command += ["--on", READY, keys]
        if more:                                    # keys for the second menu, then more texts with their keys
            command += ["--on", ">>> 1", more[0]]
            for at in range(1, len(more), 2):
                command += ["--on", more[at], more[at + 1]]
        text = " ".join(subprocess.run(command, capture_output=True, text=True).stdout.split())
        at, missing = 0, []
        for line in expected:
            found = text.find(line, at)
            if found < 0:
                missing.append(line)
            else:
                at = found + 1
        if ">>> 1: WORKS" in expected and ">>> 1: WORKS," in text:
            missing.append("exactly WORKS")
        bad += bool(missing or "!!!" in text)
        print("%-28s %s" % (name, "ok" if not missing and "!!!" not in text else "BAD: %s" % (missing or "message of the simulation")))
    print("%d cases, %d bad" % (len(CASES), bad))
    sys.exit(bad > 0)


main()
