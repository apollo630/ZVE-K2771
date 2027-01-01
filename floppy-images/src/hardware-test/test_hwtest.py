#!/usr/bin/env python3
"""Runs hwtest.img in the fast simulation (../../../A7100_V30IDE/sim/emu.c) with different computers and with faults and checks the results.

usage: test_hwtest.py          after build.sh and "make" in ../../../A7100_V30IDE/rom/v30ide; needs a C compiler
"""
import os
import re
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

os.chdir(os.path.dirname(os.path.abspath(__file__)))
EMU = "../../../A7100_V30IDE/sim/build/emu"
IMAGE = "hwtest.img"
IDE = "--rom ../../../original/roms/ROM_A7100/ZVE-K2771.10/ZVE-K2771.10.rom "     # V30IDE machine with the original ROM, started from the monitor
NEW = "--rom ../../../A7100_V30IDE/rom/v30ide/build/v30ide.rom "                           # with the new ROM
KGS = "--kgs-rom ../../../original/roms/ROM_KGS_K7070/KGS-K7070-152.rom "    # with the real firmware of the terminal card
STD = "--rom ../../../original/roms/ROM_A7100/ZVE-K2771.10/ZVE-K2771.10.rom --8086 --slow 4.9152 --no-ide "   # A7100
MONITOR = "MONITOR  A 7100"                                             # the ACT found an error: start from the monitor


def ok(tests, clocks="SF"):                         # these tests pass, with these clocks. The result can stand some lines below
    return ["(?s)%s  [^\n]*?%s((?!FAILED|SKIPPED|PASSED).)*PASSED$" % (t, c) for t in tests.split() for c in ({"S": "SLOW", "F": "FAST", "-": ""}[x] for x in clocks)]


def total(tests, failed, skipped):
    return ["PASSES: 1  TESTS: %d  FAILED: %d  SKIPPED: %d$" % (tests, failed, skipped)]


CASES = [                                           # name, options, start from the monitor, keys, expected lines in this order
    ("V30IDE, all", IDE, 0, "~T_", ["CPU:    V30, 3.69 AND 15.00 MHZ, NO 8087", "MEMORY: 992 KBYTE WITHOUT PARITY",
     "FOUND:  ABS OR KGS  KES  IDE INTERFACE$"] + ok("00 01 02 03") + ok("04 05", "-") + ok("08 09 30") + ok("31", "-")
     + ok("0A 0B 0C 0D 0E 0F 12 32 33 1D 1E") + ["14 .* F3 .*PASSED", "34 .* D0 D1 .*PASSED"] + total(41, 0, 6)),
    ("V30IDE, new ROM, ASP", NEW + "--asp", 0, "~T_", ["FOUND: .* ASP  IDE"] + ok("1A 1B 1C") + total(47, 0, 3)),
    ("A7100 with 3 OPS", STD + "--ops 3", 0, "~T_", ["CPU:    8086, 4.92 MHZ, NO 8087",
     "MEMORY: 768 KBYTE, OPS WITH THE PARITY PORTS 00 02 40", "OPS 1  00000 TO 3FFFF  PORT 00$", "OPS 2  40000 TO 7FFFF  PORT 02$",
     "OPS 3  80000 TO BFFFF  PORT 40$", "ODD PARITY  EVEN PARITY +PASSED"] + total(21, 0, 8)),
    ("A7100 with ABS", STD + "--ops 3 --abs", 0, "~T_", ["1D .* ABS +PASSED"] + total(21, 0, 8)),
    ("A7100 with ZPS and 2 OPS, ASP", STD + "--zps --ops 2 --asp", 1, "~T_", ["MEMORY: 640 KBYTE, ZPS, OPS WITH THE PARITY PORTS 00 02",
     "OPS 1  20000 TO 5FFFF  PORT 00$", "OPS 2  60000 TO 9FFFF  PORT 02$", "PASSED$"] + ok("07", "-") + total(25, 0, 4)),
    ("1 OPS at port 42", STD + "--ops 1 --per 3", 0, "~T_", ["MEMORY: 256 KBYTE, OPS WITH THE PARITY PORTS 42", "OPS 1  00000 TO 3FFFF  PORT 42$", "PASSED$"] + total(21, 0, 8)),
    ("floppies in two drives", IDE + "--fd1 " + IMAGE, 0, "~T 14_", ["14 .* F1 F3 +PASSED"]),
    ("plugs", IDE + "--asp --plugs", 0, "~T 1B_~~Y~~~~~~T 1C_~~Y~~~~T 13_~~Y", [r"1B .*\? Y", "POLLING  INTERRUPTS  PLUG: POLLING  ENABLE  LINES  SYNC +PASSED", r"1C .*\? Y", " +PASSED",
     r"13 .*\? Y", " +PASSED", "13 .*FAST +PASSED"]),
    ("plug forgotten", IDE + "--asp", 0, "~T 1B_~~Y~~~~~~T 1C_~~Y~~~~T 13_~~Y~~~~T 13_~~N", ["NO CHARACTER, .*CHANNEL 0$", "NO CHARACTER, .*CHANNEL 1$", "SYNC +FAILED",
     "OUTPUT, INPUT, EXPECTED 0181", "STATUS LINES, ", "13 .*N$", "NEEDS A TEST PLUG +SKIPPED"]),
    ("write a floppy", IDE + "--fd1 build/other.img", 0, "~T 15_~~1~YES_~~~~~~~~~~ ", ["15 ", " F1$", "PRESS A KEY", " PASSED$"]),
    ("write, floppy changed", IDE + "--fd1 build/other3.img --fd-change 1,70", 0, "~T 15_~~1~YES_", ["15 ", " F1$", "PRESS A KEY", " PASSED$"]),
    ("write, wrong drive changed", IDE + "--fd1 build/other4.img --fd-change 3,70", 0, "~T 15_~~1~YES_", ["15 ", "FAILED .1"]),
    ("format a floppy", IDE + "--fd1 build/other5.img", 0, "~T 15_~~1~FORMAT_" + "~" * 30 + " ", ["15 ", " F1$", "PRESS A KEY", " PASSED$"]),
    ("write, cancelled", IDE + "--fd1 build/other2.img", 0, "~T 15_~~1~NO_", ["CANCELLED +SKIPPED"]),
    ("screen, keyboard", IDE, 0, ("~T 21_", *["END)", "Y"] * 7, "ATTRIBUTES, ERASE   GOOD", "~~~T 22_~~ab\33\33"),
     ["NORMAL BRIGHT UNDERLINED BLINKING INVERSE", "SMOOTH ROLLING 29", "MODE VT52 +GOOD", "PASSED", "22 ", "61=a  62=b  1B=  1B=", "PASSED"]),
    ("long summary", IDE, 0, ("~T_", "PASSES: 1", "~~S_~~~_~~E_"), ["PASSES: 1 .*FAILED: 0", "TEST  .*ERRORS", "00  DATA", "PRESS A KEY", "34  IDE DEVICES +1 +0 +0$", "Break"]),
    ("commands", IDE, 0, "~L_~H_~C S_~T 0A_~S_~C B_~C_~C F_~T 0A_~X_~T 99_~I_~E_", ["22. KEYBOARD", "STOP AFTER AN ERROR", "CLOCK: SLOW", "0A .*SLOW .*PASSED",
     "0A  TIMER 8253 +1 +0 +0$", "CLOCK: BOTH", "CLOCK: BOTH", "CLOCK: FAST", "0A .*FAST .*PASSED", "UNKNOWN COMMAND", "NO SUCH TEST", "CPU:", r"\*Break\* at 1000:"]),
    ("repeat, stop with a key", IDE, 0, "~R 0E 05_~~~x~~~~~~~~T 0E_", ["05 .*PASSED", "STOPPED. PASSES: ", "0E .*FAST .*PASSED"]),
    ("clock command without a switch", STD + "--ops 3", 0, "~C F_", ["NO CLOCK SWITCH"]),
    ("RAM bit", IDE + "--ram-fault 0x45678", 0, "~T 02 04 33_", ["45678    A55A      A55B  0000 0000 0000 0001",
     "ALL: 45678 TO 45678 +0000 0000 0000 0001 +FAILED .5", "02 .*FAST", "04", "45678    5278      5279  0000 0000 0000 0001",
     "33 ", ":5678.*FAILED", "TESTS WITH ERRORS SINCE THE START: 02 04 33$"]),
    ("RAM bit below 20000", IDE + "--ram-fault 0x3456", 0, "~T 03 05_", ["03456    A55A      A55B  0000 0000 0000 0001", "05 ", "03456    3456      3457  "]),
    ("parity bit", STD + "--ops 3 --parity-fault 0x45678", 0, "~T 02 04_", ["45678    9494      -     PARITY LOW BYTE, PORT 02", "FAILED .2", "04 ", "PARITY LOW BYTE, PORT 02", "FAILED .2"]),
    ("address line A17, fast", IDE + "--ram-line 17 --fast-only", 0, "~T 01 02_", ["01 .*SLOW +PASSED", "ADDRESS LINE", "02 .*ERROR IN TEST 01 +SKIPPED"]),
    ("address line A19, fast", IDE + "--ram-line 19 --fast-only", 0, "~T 01_", ["01 .*SLOW +PASSED", "ADDRESS LINE .*FAILED"]),
    ("RAM too slow", IDE + "--ram-slow 100000", 0, "~T 02 33_", ["02 .*SLOW", "PASSED", "02 .*FAST", "ALL: 25C80 TO F6540", "FAILED", "33 .*SLOW +PASSED", "MEMORY", "FAILED"]),
    ("ROM too slow", IDE + "--rom-slow 5000", 0, "~T 0D_", ["0D .*SLOW +PASSED", "CHECKSUM", "FAILED"]),
    ("OPS without errors", STD + "--ops 3 --bad-parity 2", 1, "~T 06_", [r"OPS 2 .*PORT \?", "NO ERROR REGISTER", "OPS 3 .* 40$", "EVEN PARITY +FAILED .1"]),
    ("PIT, rare errors", IDE + "--pit-noise 0.0001", 0, "~T 32_", ["32 .*SLOW +PASSED", "COUNTER 0, EXPECTED", "FAILED"]),
    ("PIT latched during a count", STD + "--ops 3 --pit-race 0.02", 0, ("~T 32_", "PASSES: 1", "~~T 32_"), [r"32 [^\n]*\n    COUNTER 0 READ DURING A COUNT: (\d+) \(SINCE THE START: \1\) +PASSED",
     r"COUNTER 0 READ DURING A COUNT: \d+ \(SINCE THE START: \d+\) +PASSED"]),
    ("PIT latched during a count, V30", IDE + "--pit-race 0.02", 0, "~T 32_", ["32 .*SLOW", r"COUNTER 0 READ DURING A COUNT: \d+ .* PASSED", "32 .*FAST", r"COUNTER 0 READ DURING A COUNT: \d+ .* PASSED"]),
    ("PIT, wrong bit 7", STD + "--ops 3 --pit-bit 0,7,0.001", 0, "~T 32_", ["COUNTER 0, EXPECTED", "FAILED"]),
    ("PIT errors do not disturb others", IDE + "--asp --pit-noise 0.001,1", 0, "~C F_~T 12 1A 1D 1E 34_", ok("12 1A 1D 1E", "F") + ["34 .*PASSED"]),
    ("counter 0 dead", NEW + "--pit-dead 0", 1, "~T 0A 0B_", ["COUNTER 0 OR 1", "NO INTERRUPT 2"]),
    ("counter 1 dead", IDE + "--pit-dead 1", 1, "~T 0A 0B 12_", ["COUNTER 1", "0B .*PASSED", "12 .*FAST .*PASSED"]),
    ("no interrupt 2", NEW + "--irq-dead 2", 1, "~T 0B_", ["NO INTERRUPT 2"]),
    ("no interrupt 5", IDE + "--irq-dead 5", 1, "~T 1E_", ["NUMBER OF KES INTERRUPTS, EXPECTED 0001, READ 0000"]),
    ("no interrupt 6", IDE + "--irq-dead 6", 0, "~T 12_", ["NO INTERRUPT 6"]),
    ("no interrupt 7", IDE + "--irq-dead 7", 1, "~T 1D_", ["NO INTERRUPT 7"]),
    ("no interrupt 3", IDE + "--irq-dead 3 --asp", 0, "~T 1A_", ["INTERRUPTS IN 50 MS, EXPECTED 0033, READ 0000, CHANNEL 0", "CHANNEL 3"]),
    ("no interrupt 4", IDE + "--irq-dead 4 --plugs", 0, "~T 13_~~Y", ["NO INTERRUPT 4"]),
    ("KES reports an error", IDE + "--bad-kes", 0, "~T 1E_", ["KES DIAGNOSIS: ROM", "KES DIAGNOSIS: DMA"]),
    ("floppy with bad cylinders", IDE + "--fd1 %s --fd-bad 1,20" % IMAGE, 0, "~T 14_", ["F1 CYLINDER 20 HEAD 0 READ ERROR 1000", "F3 +FAILED .4"]),
    ("AFS, serial interface", IDE + "--bad-afs", 0, "~T 14_", ["AFS: NO CHARACTER IN THE LOOP", "F3 +FAILED .1"]),
    ("terminal card reports errors", IDE + "--bad-terminal", 0, "~T 1D_", ["SELF-TEST OF THE TERMINAL CARD, EXPECTED 0030, READ 0033", "DIAGNOSIS OF THE KGS, BITS", "FAILED .3"]),
    ("terminal card, reset", IDE, 0, "~T 1D_", ["1D  ", "TERMINAL CARD", "TEST PICTURE", "1D  TERMINAL CARD ABS, KGS +PASSED"]),
    ("KGS firmware, all", IDE + KGS, 0, "~T_", ["FOUND: .*KGS"] + ok("00 1D 1E") + ["34 .*PASSED"] + total(41, 0, 6)),
    ("KGS firmware, reset", IDE + KGS, 0, "~T 1D_", ["1D  ", "TERMINAL CARD", "TEST PICTURE", "1D  TERMINAL CARD ABS, KGS +PASSED"]),
    ("KGS firmware, screen", IDE + KGS, 0, ("~T 21_", *["END)", "Y"] * 7), ["CURSOR +GOOD", "MODE VT52 +GOOD", "FAILED: 0"]),
    ("IDE sector", IDE + "--ide-bad 5", 0, "~T 34_", ["CANNOT READ A SECTOR: .*DEVICE 0", "CANNOT READ A SECTOR: .*DEVICE 1"]),
    ("IDE, no device 1", IDE + "--hd1 none", 0, "~T 34_", ["34 .* D0 +PASSED"]),
    ("IDE, no device", IDE + "--hd0 none --hd1 none", 0, "~T 34_", ["34 .*NO IDE DEVICE +SKIPPED"]),
    ("IDE registers too slow", IDE + "--cf slowreg", 0, "~T 34_", ["REGISTER, .*DEVICE 1"]),
    ("IDE data too slow", IDE + "--cf slowdata", 0, "~T 34_", ["SLOW AND FAST CLOCK GIVE DIFFERENT DATA, .*DEVICE 1"]),
    ("IDE without LBA", IDE + "--cf nolba", 0, "~T 34_", ["34 .* D0 D1 +PASSED"]),
] + [("ASP counter %d" % n, IDE + "--asp --bad-asp %d" % (n + 1), 0, "~T 1A_", ["COUNTER BITS THAT CHANGE, .*CHANNEL %d" % n, "INTERRUPTS IN 50 MS, .*CHANNEL %d" % n])
     for n in range(4)] + [
    ("ASP serial %d" % n, IDE + "--asp --bad-asp %d" % (n + 5), 0, "~T 1B_~~N", ["NO CHARACTER, .*CHANNEL %d" % n]) for n in range(2)] + [
    ("ASP parallel", IDE + "--asp --plugs --bad-asp 7", 0, "~T 1C_~~Y", ["OUTPUT, INPUT, .*"])]


def run(case):
    name, options, monitor, keys, expected = case
    command = [EMU, *options.split(), "--fd3", IMAGE, "--seconds", "1200", "--idle", "40"]
    if monitor or options.startswith(IDE) and "--8086" not in options:     # the ACT stops with 992 KByte
        command += ["--on", MONITOR, "~B :F3:_"]
    pairs = ["TEST>", *keys] if isinstance(keys, tuple) else ["TEST>", keys]    # texts and the keys after them
    more = [word for i in range(0, len(pairs), 2) for word in ("--on", *pairs[i:i + 2])]
    out = subprocess.run(command + more, capture_output=True, text=True).stdout
    text = "\n".join(line.split("| ", 1)[1] for line in out.split("--- stopped")[0].splitlines() if "s | " in line)
    at, missing = 0, []
    for pattern in expected:
        found = re.compile("(?m)" + pattern).search(text, at)
        if found is None:
            missing.append(pattern)
        else:
            at = found.end()
    if "!!!" in out:
        missing.append("message of the simulation: " + next(line for line in out.splitlines() if "!!!" in line))
    return name, missing, out


def main():
    os.makedirs("../../../A7100_V30IDE/sim/build", exist_ok=True)
    os.makedirs("build", exist_ok=True)
    subprocess.run(["cc", "-O2", "-o", EMU, "../../../A7100_V30IDE/sim/emu.c"], check=True)
    for name in "other", "other2", "other3", "other4", "other5":
        with open(IMAGE, "rb") as source, open("build/%s.img" % name, "wb") as target:
            target.write(source.read())
    bad = 0
    with ThreadPoolExecutor(os.cpu_count()) as pool:
        for name, missing, out in pool.map(run, [c for c in CASES if not sys.argv[1:] or sys.argv[1] in c[0]]):
            bad += bool(missing)
            print("%-32s %s" % (name, "BAD: %s" % missing if missing else "ok"), flush=True)
            if missing and sys.argv[1:]:
                print(out)
    print("%d bad" % bad)
    sys.exit(bad > 0)


main()
