#!/usr/bin/env python3
"""Tests of the new ROM in the fast simulation (A7100_V30IDE/sim/emu.c), with test programs on generated floppies and IDE devices.

Usage: test_rom.py [ROM image] [words]     words: only the cases with one of these words in their names; -v shows the screens
       test_rom.py [ROM image] --random N [seed]     N normal starts with random clocks, delays of all devices, cards and keys
Needs a C compiler and as86. All cases together take about 20 s, 400 random starts about 60 s.

A case has a name, options of the simulation and lines of the screen. The lines have to appear in this order; several blanks count as one,
and a part of a line is enough. "!" in front: this text must not appear at all."""
import concurrent.futures
import os
import random
import re
import subprocess
import sys

import images

HERE = os.path.dirname(os.path.abspath(__file__))
BUILD = os.path.join(HERE, "..", "build", "test")
SIM = os.path.join(HERE, "..", "..", "..", "sim")
ROM = os.path.join(HERE, "..", "build", "v30ide.rom")
OLD_ROM = os.path.join(HERE, "..", "..", "..", "..", "original", "roms", "ROM_A7100", "ZVE-K2771.10", "ZVE-K2771.10.rom")
# The ACT of the original ROM stops with 992 KByte, so the floppy is started from the monitor
START_RAM = "--rom {old} --fd3 {ram} --on 'MONITOR  A 7100, V1.1' '~B:F3:_' "

START = ["A C T - A7100 CONFIDENCE TEST, V2.7 V30IDE VERSION, 20", "CPU 3.69 MHz . . . . NEC V30 GO", "CPU 15.00 MHz . . . . . CLOCK SWITCHED GO",
         "USART/TIMER . . GO", "KEYBOARD . . . . . GO"]
SRAM = ["RAM-TEST TOTAL MEMORY = 992K", "RAM <= 992K . . . . . . . . GO"]
SCREEN = ["ABS or KGS/ABG . . . . . . . . GO"]
GOOD = START + SRAM + SCREEN + ["PIC . . *. ?. GO", "ROMCHECKSUM . GO", "GENERAL . . . - . . . . . GO", "STORAGE-DEVICES", "KES . . . . . . . GO"]
NO_FLOPPY = [":F%d: . NOT READY" % n for n in range(4)]
IDE = ["IDE . . GO", ":I0: . KINGSTON-SIM MASTER 128MB, 1 MiB GO", ":I1: . CF CARD-SIM SLAVE 512MB, 488 MiB GO"]
BOOT = ["A C T SUCCESSFUL...NOW BOOTING SYSTEM"]
WAIT = ["NO BOOT FLOPPY. BOOTING FROM IDE, ANY KEY = MONITOR: 5"]
KERNEL = "TEST KERNEL, STACK 009D:006C, TEXT GOOD, DATA GOOD, LOW MEMORY GOOD"
MONITOR = ["MONITOR A 7100, V1.5"]
NOGO = ["A C T COMPLETE...NOGO AND EXIT TO MONITOR"] + MONITOR
AT = "--on 'MONITOR  A' "                           # keys that are typed as soon as the monitor is there
SLOW = "AT 3.69 MHz "
FAST_ONLY = "15.00 MHz IS TOO FAST FOR THIS TEST, STAYING AT 3.69 MHz"
CPU_8086 = ["CPU 3.69 MHz . . . . INTEL 8086 GO"]
ONLY_V30 = "CLOCK SWITCH - 15 MHz ONLY WITH A V30 NOT USED"
NO_SWITCH = "CLOCK SWITCH - NOT FITTED"
NO_IDE = "IDE - NOT FITTED"
ORIGINAL = "--original 1 "                           # a ZVE without the V30IDE board, its open input PA4 reads 1
DEVICES = "--hd0 {ide} --hd1 none "

RAM_COPY = ["LOADING ................ OK", "V2.7 V30IDE FROM RAM 20", "CPU 15.00 MHz . . . . . CLOCK SWITCHED GO", "KEYBOARD . . . . . GO", "RAM-TEST TOTAL MEMORY = 960K",
            "ABS or KGS/ABG - - - - - - - - GO", "PIC . . *. ?. GO", "ROMCHECKSUM . GO", "KES . . . . . . . GO"]

CASES = [
    # Normal start
    ("no floppy, kernel on I0", "--hd0 {ide}", GOOD + NO_FLOPPY + IDE + BOOT + ["BOOTING FROM :I0: /mutos ... OK", KERNEL, "!NOGO"]),
    ("kernel in a partition of I1, i-node 2100", "--hd1 {part}", BOOT + ["BOOTING FROM :I0: /mutos ... NO FILE SYSTEM", "BOOTING FROM :I1: /mutos ... OK", KERNEL]),
    ("old MBR signature, partition entry with garbage", "--hd1 {garbage}", BOOT + ["BOOTING FROM :I1: /mutos ... OK", KERNEL]),
    ("old MBR signature, empty partition table", "--hd1 {notable}", BOOT + ["BOOTING FROM :I1: /mutos ... OK", KERNEL]),
    ("old MBR signature, no file system at all", "--hd0 none --hd1 {nofs}", BOOT + ["BOOTING FROM :I1: /mutos ... NO FILE SYSTEM"] + MONITOR),
    ("partition with unreadable directory", "--hd0 none --hd1 {part} --ide-bad 67", ["BOOTING FROM :I1: /mutos ... READ ERROR"] + MONITOR),
    ("only device I0", "--hd0 {ide} --hd1 none", [":I0: . KINGSTON", ":I1: . NOT READY", KERNEL, "!NOGO"]),
    ("only device I1", "--hd0 none --hd1 {ide}", [":I0: . NOT READY", ":I1: . CF CARD", "BOOTING FROM :I1: /mutos ... OK", KERNEL, "!NOGO", "!FROM :I0:"]),
    ("floppy in F0", "--fd0 {floppy}", GOOD + [":F0: . TESTFLOPPY GO"] + BOOT + ["BOOTING FROM :F0:", "TEST FLOPPY :FD0: UNIT 0008 BLOCK SIZE 0100 PARAMETER () BLOCKS GOOD"]),
    ("floppy in F3", "--fd3 {floppy}", [":F2: . NOT READY", ":F3: . TESTFLOPPY GO"] + BOOT + ["BOOTING FROM :F3:", "TEST FLOPPY :FD3: UNIT 000B BLOCK SIZE 0100 PARAMETER () BLOCKS GOOD"]),
    ("program file of SCP or CP/K in F1", "--fd1 {program}", [":F1: . SCP OR CP/K GO"] + BOOT + ["BOOTING FROM :F1:", "TEST PROGRAM AT 0200 SUM GOOD"]),
    ("floppy without label, then IDE", "--fd0 {empty} --hd0 {ide}", [":F0: . NO BOOT LABEL GO"] + BOOT + [KERNEL, "!FROM :F0:"]),
    ("the first floppy with a label counts", "--fd0 {empty} --fd1 {program} --fd2 {floppy}", BOOT + ["BOOTING FROM :F1:", "SUM GOOD", "!FROM :F2:"]),
    # Keys
    ("key in the countdown", "--hd0 {ide} --on 'MONITOR: 5' ' '", BOOT + WAIT + MONITOR + ["!TEST KERNEL"]),
    ("BREAK in the countdown", "--hd0 {ide} --on 'MONITOR: 5' '!'", BOOT + WAIT + MONITOR + ["!TEST KERNEL"]),
    ("key A", "--keys A", ["PIC . . *. A. GO", "A C T ABORTED...AND EXIT TO MONITOR"] + MONITOR + ["!STORAGE"]),
    ("key C", "--fd0 {floppy} --keys c", ["PIC . . *. C. GO", ":F0: . TESTFLOPPY GO", "A C T COMPLETE...GO AND EXIT TO MONITOR"] + MONITOR + ["!TEST FLOPPY"]),
    ("key T, floppy", "--fd0 {floppy} --keys T", ["PIC . . *. T. GO", 'NOW BOOTING A SYSTEM called "TEST"', "PARAMETER (test) BLOCKS GOOD"]),
    ("key T, IDE", "--hd0 {ide} --keys T", ['NOW BOOTING A SYSTEM called "TEST"', "BOOTING FROM :I0: /test ... OK", KERNEL]),
    ("blank repeats the PIC test", "--keys ' ~~~A'", ["PIC . . *. . GO", "PIC . . *. ?. GO", "PIC . . *. A. GO", "A C T ABORTED"]),
    ("BREAK after the tone", "--break 3.5", START + ["ABS or KGS/ABG . . . . . . . . GO", "PIC . . *. GO", "A C T ABORTED"] + MONITOR + ["!RAM-TEST"]),
    ("BREAK at the end of its time", "--break 6.1", START + ["PIC . . *. GO", "A C T ABORTED"] + MONITOR + ["!RAM-TEST"]),
    ("BREAK too late", "--break 6.5 --fd0 {floppy}", GOOD + ["BLOCKS GOOD", "!A C T ABORTED"]),
    ("BREAK in the PIC test", "--keys '!' --on '*Break*' 'G_'", ["<** INTERRUPTED **>", "*Break* at F800:"] + MONITOR),
    # Commands of the monitor
    ("B", "--hd0 {ide} --keys C " + AT + "B_", ["BOOTING FROM :I0: /mutos ... OK", KERNEL, "!NO BOOT FLOPPY"]),
    ("B name", "--hd0 {ide} --keys C " + AT + "'B test_'", ["BOOTING FROM :I0: /test ... OK", KERNEL]),
    ("B /NAME", "--hd0 {ide} --keys C " + AT + "'B/TEST;K_'", ["BOOTING FROM :I0: /test ... OK", KERNEL]),
    ("B, name with 14 characters", "--hd0 {ide} --keys C " + AT + "Bkernel.2026-12_", ["BOOTING FROM :I0: /kernel.2026-12 ... OK", KERNEL]),
    ("B :I1:name", "--hd0 {ide} --hd1 {part} --keys C " + AT + "'B :i1:mutos_'", ["BOOTING FROM :I1: /mutos ... OK", KERNEL, "!FROM :I0:"]),
    ("B :I1: without this device", "--hd0 {ide} --hd1 none --keys C " + AT + "B:I1:_", [".B:I1:", ":I1: NOT READY", "!FROM :I0:"]),
    ("B with a floppy", "--fd3 {floppy} --hd0 {ide} --keys C " + AT + "'B root_'", ["BOOTING FROM :F3:", "PARAMETER (ROOT) BLOCKS GOOD"]),
    ("B :F1:", "--fd0 {floppy} --fd1 {program} --keys C " + AT + "B:F1:_", ["BOOTING FROM :F1:", "SUM GOOD", "!FROM :F0:"]),
    ("B :F2:name", "--fd2 {floppy} --keys C " + AT + "'B :F2:abc_'", ["BOOTING FROM :F2:", "PARAMETER (ABC) BLOCKS GOOD"]),
    ("B :F0: without a floppy", "--hd0 {ide} --keys C " + AT + "B:F0:_", [":F0: NOT READY", "!FROM :I0:"]),
    ("B :X0:", "--hd0 {ide} --keys C " + AT + "B:X0:_", ["UNKNOWN DEVICE", "!FROM"]),
    ("Q", "--keys A " + AT + "Q_~qs_~Q_~QF_~QX_~Q_~K_", ["15.00 MHz", ".qs", "3.69 MHz", ".Q", "3.69 MHz", ".QF", "15.00 MHz", ".QX", "Syntax Error", ".Q", "15.00 MHz", ".K", "Bad Command"]),
    ("OFF", "--keys A " + AT + "'OFF,1_~OFFX_~O FF_~OF_~Q_~off_~Q_'", [".OFF,1", ".OFFX", "Syntax Error", ".O FF", "Syntax Error", ".OF", "Syntax Error", ".Q", "15.00 MHz",
                                                                     "STOPPED: computer switched off (PC5 = 1)", "!.off,"]),
    ("O CC,20 as in the original", "--keys A " + AT + "OCC,20_~Q_", [".OCC,20", "STOPPED: computer switched off (PC5 = 1)", "!.Q"]),
    ("boot with the slow clock", "--fd0 {floppy} --hd0 {ide} --keys A " + AT + "QS_~B:I0:_", ["3.69 MHz", "BOOTING FROM :I0: /mutos ... OK", KERNEL]),
    # Errors of the IDE loader
    ("file not found", DEVICES + "--keys C " + AT + "Bxyz_", ["BOOTING FROM :I0: /xyz ... FILE NOT FOUND"]),
    ("file is not a kernel", DEVICES + "--keys C " + AT + "Breadme_", ["BOOTING FROM :I0: /readme ... FILE IS NOT A KERNEL"]),
    ("short kernel file", DEVICES + "--keys C " + AT + "Bshort_", ["BOOTING FROM :I0: /short ... READ ERROR"]),
    ("directory entry of an empty file", DEVICES + "--keys C " + AT + "Bempty_", ["BOOTING FROM :I0: /empty ... NO FILE SYSTEM"]),
    ("first sector unreadable", DEVICES + "--ide-bad 0", ["BOOTING FROM :I0: /mutos ... READ ERROR"] + MONITOR),
    ("sector of the kernel unreadable", DEVICES + "--ide-bad 100", ["BOOTING FROM :I0: /mutos ... READ ERROR"] + MONITOR),
    ("no device at all", "--hd0 none --hd1 none " + AT + "B_", [":I0: . NOT READY", ":I1: . NOT READY", "NO DEVICE IS READY NOGO"] + NOGO + ["NO DEVICE READY"]),
    ("slow devices", "--hd0 {ide} --ide-ready0 2500 --ide-ready1 6000", [":I1: . CF CARD", KERNEL, "!NOGO"]),
    ("device I1 never ready", "--hd0 {ide} --ide-ready1 1e6 --idle 12", ["IDE . ? NOGO", SLOW + ". ? NOGO", ":I0: . KINGSTON", ":I1: . NOT READY"] + NOGO),
    ("no IDE interface", "--no-ide", ["IDE ? NOGO"] + NOGO + ["!:I0:"]),
    # CPU, clock, EPROMs
    ("8086 with the V30IDE board, IDE", "--8086 --hd0 {ide}", CPU_8086 + [ONLY_V30, "USART/TIMER . . GO", "KEYBOARD . . . . . GO"] + SRAM + SCREEN + ["PIC . . *. ?. GO", "ROMCHECKSUM . GO",
     "GENERAL . . . - . . . . . GO", "KES . . . . . . . GO"] + IDE + BOOT + ["BOOTING FROM :I0: /mutos ... OK", KERNEL, "!NOGO", "!SWITCHED"]),
    ("8086 with the V30IDE board, floppy", "--8086 --fd0 {floppy}", CPU_8086 + BOOT + ["BLOCKS GOOD", "!NOGO"]),
    ("8086, commands", "--8086 --hd0 {ide} --keys C " + AT + "Q_~QS_~QF_~Q_~B:I0:_", [".Q", "3.69 MHz", ".QS", "Bad Command", ".QF", "Bad Command", ".Q", "3.69 MHz", KERNEL]),
    ("8086, interface does not answer", "--8086 --no-ide", CPU_8086 + [ONLY_V30, "IDE ? NOGO"] + NOGO),
    # The ZVE without the V30IDE board. The simulation reports an error if port A becomes an output
    ("original ZVE, 8086, 3 OPS, floppy", ORIGINAL + "--8086 --ops 3 --fd0 {floppy}", ["CPU 4.92 MHz . . . . INTEL 8086 GO", NO_SWITCH, "USART/TIMER . . GO", "KEYBOARD . . . . . GO", "TOTAL MEMORY = 768K",
     "PARITY-TEST . . . . GO"] + SCREEN + ["PIC . . *. ?. GO", "ROMCHECKSUM . GO", "GENERAL . . . . . . . . . GO", "KES . . . . . . . GO", ":F0: . TESTFLOPPY GO", NO_IDE] + BOOT + ["BLOCKS GOOD", "!NOGO"]),
    ("original ZVE, PA4 reads 0", "--original 0 --8086 --ops 1 --fd3 {floppy}", [NO_SWITCH, NO_IDE] + BOOT + ["BLOCKS GOOD", "!NOGO"]),
    ("original ZVE, 8086, SRAM card, SCP", ORIGINAL + "--8086 --fd1 {program}", [NO_SWITCH, "RAM-TEST TOTAL MEMORY = 992K", NO_IDE] + BOOT + ["SUM GOOD", "!NOGO"]),
    ("original ZVE, V30", ORIGINAL + "--ops 2 --fd0 {floppy}", ["CPU 4.92 MHz . . . . NEC V30 GO", NO_SWITCH, NO_IDE] + BOOT + ["BLOCKS GOOD", "!NOGO"]),
    ("original ZVE, V30, PA4 reads 0", "--original 0 --fd0 {floppy}", ["CPU 4.92 MHz . . . . NEC V30 GO", NO_SWITCH, NO_IDE] + BOOT + ["BLOCKS GOOD", "!NOGO"]),
    ("original ZVE, no floppy", ORIGINAL + "--8086 " + AT + "B_~QF_~Q_", [NO_IDE, "NO DEVICE IS READY NOGO"] + NOGO + ["NO DEVICE READY", ".QF", "Bad Command", "4.92 MHz"]),
    ("original ZVE, floppy without label", ORIGINAL + "--8086 --fd0 {empty}", ["NO BOOT LABEL GO"] + BOOT + ["NO DEVICE READY"] + MONITOR + ["!NOGO"]),
    ("original ZVE, RAM error", "--original 0 --8086 --ram-fault 0x23456 --idle 14", ["RAM <= 992K . ? . . . . . . NOGO", "FIRST ERROR AT 2000:3456"] + NOGO + ["!AT 4.92 MHz", "!TOO FAST"]),
    ("original ZVE, timer 0 defective", ORIGINAL + "--8086 --pit-dead 0 --idle 12", ["CPU 4.92 MHz . . ? . INTEL 8086 NOGO"] + NOGO),
    ("original ZVE, V30, timer 0 defective", "--original 0 --pit-dead 0 --idle 12", ["CPU 4.92 MHz . . ? . NEC V30 NOGO", NO_SWITCH, NO_IDE] + NOGO),
    ("original ZVE, V30, timer 1 defective", "--original 0 --pit-dead 1 --log-tone --seconds 60", ["(HALT:"]),
    ("original ZVE, V30, timer 2 defective", "--original 0 --pit-dead 2 --log-tone --seconds 60", ["(HALT:"]),
    ("original ZVE, no terminal card", ORIGINAL + "--8086 --no-kgs --log-tone --seconds 60", ["(tone: 32 beeps", "(HALT:", "!A C T -"]),
    ("original ZVE, RAM floppy", ORIGINAL + "--8086 --rom {old} --fd3 {ram} --on 'MONITOR  A 7100, V1.1' '~B:F3:_' --idle 30", ["LOADING ................ OK", "V2.7 V30IDE FROM RAM 20", "INTEL 8086 GO", NO_SWITCH, "TOTAL MEMORY = 960K", NO_IDE]),
    ("oscillator with 12 MHz", "--fast 12 --fd0 {floppy}", ["CPU 12.00 MHz . . . . . CLOCK SWITCHED GO", "BLOCKS GOOD", "!NOGO"]),
    ("very fast CPU, 100 MHz", "--fast 100.5 --hd0 {ide}", ["CPU 100.", KERNEL, "!NOGO"]),
    ("original clock generator, 4.9152 MHz", "--slow 4.9152 --fd0 {floppy}", ["CPU 4.92 MHz . . . . NEC V30 GO", "BLOCKS GOOD", "!NOGO"]),
    ("clock does not change", "--fast 3.6864", ["CPU 3.69 MHz . . . . NEC V30 GO", "CPU 3.69 MHz . ? . . . EXPECTED AT LEAST 7.50 MHz NOGO", "USART/TIMER . . GO", "GENERAL . . . - . . . . . GO"] + NOGO
     + ["!TOO FAST", "!DISAGREE"]),
    ("clock does not change, 4.9152 MHz", "--slow 4.9152 --fast 4.9152", ["CPU 4.92 MHz . ? . . . EXPECTED AT LEAST 7.50 MHz NOGO", "GENERAL . . . - . . . . . GO"] + NOGO + ["!TOO FAST"]),
    ("EPROMs too slow", "--rom-slow 1000 --hd0 {ide}", ["CPU 15.00 MHz . . ? ? . STAYING AT 3.69 MHz NOGO", "ROMCHECKSUM . GO"] + NOGO),
    ("EPROM 262 defective", "--rom {bad262}", ["CPU 3.69 MHz . . . ? NEC V30 NOGO", "ROMCHECKSUM ? EPROM 262 NOGO"] + NOGO),
    ("EPROM 260 defective", "--rom {bad260}", ["ROMCHECKSUM ? EPROM 260 NOGO"] + NOGO),
    ("EPROM 261 defective", "--rom {bad261}", ["ROMCHECKSUM ? EPROM 261 NOGO"] + NOGO),
    ("EPROM 259 defective", "--rom {bad259}", ["ROMCHECKSUM ? EPROM 259 NOGO"] + NOGO),
    # RAM
    ("RAM error", "--ram-fault 0x23456 --idle 12", ["RAM <= 992K . ? . . . . . . NOGO", "FIRST ERROR AT 2000:3456: A55A WRITTEN, A55B READ", SLOW, "NOGO"] + NOGO),
    ("RAM error in the last block", "--ram-fault 0xF7FFF --idle 12", ["RAM <= 992K . . . . . . . ? NOGO", "FIRST ERROR AT F400:3FFE"] + NOGO),
    ("RAM too slow for 15 MHz", "--ram-fault 0x81000 --fast-only --idle 12", ["RAM <= 992K . . . . ? . . . NOGO", SLOW, "RAM <= 992K . . . . . . . . GO", FAST_ONLY] + NOGO),
    ("RAM error at 00400", "--ram-fault 0x400 --log-tone --seconds 20", ["(tone: ", "!HALT", "!A C T -"]),
    ("RAM error at 00123", "--ram-fault 0x123 --log-tone --seconds 20", ["(tone: 3", "(HALT: 3", "!A C T -"]),
    ("address line A5 defective", "--ram-line 5 --log-tone --seconds 20", ["(HALT: 3", "!A C T -"]),
    ("address line A17 defective", "--ram-line 17 --log-tone --seconds 20", ["(HALT: 3", "!A C T -"]),
    # OPS cards
    ("1 OPS", "--ops 1 --hd0 {ide}", ["TOTAL MEMORY = 256K", "OPS <= 256K . . GO", "PARITY-TEST . . . . GO", "OPS PER 00 . . GO", "GENERAL . . . . . . . . . GO", KERNEL, "!NOGO", "!RAM <="]),
    ("3 OPS", "--ops 3 --fd3 {floppy}", ["TOTAL MEMORY = 768K", "OPS <= 256K . . GO", "OPS <= 512K . . GO", "OPS <= 768K . . GO", "PARITY-TEST . . . . GO", "OPS PER 00 . . GO",
                                         "OPS PER 02 . . GO", "OPS PER 40 . . GO", "BLOCKS GOOD", "!NOGO"]),
    ("2 OPS, other PER addresses", "--ops 2 --per 3,1", ["OPS PER 42 . . GO", "OPS PER 02 . . GO", "!NOGO"]),
    ("2 OPS with the same PER address", "--ops 2 --per 1,1", ["TWO OPS CARDS HAVE THE SAME PER ADDRESS NOGO"] + NOGO),
    ("OPS without parity errors", "--ops 3 --bad-parity 2", ["OPS PER 00 . . GO", "OPS PER ?? ? ? NOGO", "OPS PER 40 . . GO"] + NOGO),
    ("longest text before the screen works", "--ops 3 --per 1,1,1 --ram-fault 0x70000 --keyboard none --idle 12",
     ["KEYBOARD ? ? . ? ? NOGO", SLOW + "? ? . ? ? NOGO", "RAM-TEST", "FIRST ERROR", SLOW + "TOTAL", "FIRST ERROR", "PARITY-TEST"] + 2 * (3 * ["OPS PER 02 . . GO"] + ["TWO OPS CARDS"]) + SCREEN + NOGO),
    ("OPS with a RAM error", "--ops 2 --ram-fault 0x70000 --idle 12", ["OPS <= 256K . . GO", "OPS <= 512K . ? NOGO", "FIRST ERROR AT 7000:0000"] + NOGO),
    # Keyboards
    ("keyboard K7672", "--keyboard k7672 --keys C", ["KEYBOARD . . . . . GO", "PIC . . *. C. GO", "!NOGO"]),
    ("keyboard K7672 with its interrupt wiring", "--keyboard k7672 --k7672-wiring --keys C", ["KEYBOARD . . . . . GO", "PIC . . *. C. GO", "!NOGO"]),
    ("keyboard reports an error", "--keyboard k7672-bad", ["KEYBOARD ? . . . . NOGO"] + NOGO),
    ("no keyboard", "--keyboard none", ["KEYBOARD ? ? . ? ? NOGO"] + NOGO),
    # Other chips and cards
    ("timer 0 defective", "--pit-dead 0 --idle 12", ["CPU 3.69 MHz . . ? . NEC V30 NOGO", "PIC ? . *. ?. NOGO"] + NOGO),
    ("timer 1 defective", "--pit-dead 1 --log-tone --seconds 20", ["(HALT:", "!tone", "!A C T -"]),
    ("timer 2 defective", "--pit-dead 2 --log-tone --seconds 20", ["(HALT:", "!tone", "!A C T -"]),
    ("timer 0 not loaded once, CPU", "--pit-lost 0,2,1 --hd0 {ide}", START[1:3] + ["TIMERS DISAGREED (61", "USART/TIMER . . GO", KERNEL, "!NOGO"]),
    ("timer 1 not loaded once, CPU", "--pit-lost 1,1,1 --hd0 {ide}", START[1:3] + ["REPETITIONS: 1", KERNEL, "!NOGO"]),
    ("timer 2 not loaded 9 times, CPU", "--pit-lost 2,1,9 --hd0 {ide}", START[1:3] + ["REPETITIONS: 5", KERNEL, "!NOGO"]),
    ("timer 2 not loaded once, USART", "--pit-lost 2,3,1 --hd0 {ide}", START + ["!NOGO"]),
    ("timer 2 not loaded once, GENERAL", "--pit-lost 2,10,1 --hd0 {ide}", ["GENERAL . . . - . . . . . GO", "TIMERS DISAGREED (", KERNEL, "!NOGO"]),
    ("timer 0 not loaded, PIC and GENERAL", "--pit-lost 0,6,2 --hd0 {ide}", ["PIC . . *. ?. GO", "TIMER INTERRUPT, REPETITIONS: 2", "GENERAL", KERNEL, "!NOGO"]),
    ("timer 0 not loaded once, time-out", "--pit-lost 0,9,1 --hd0 {ide}", ["GENERAL . . . - . . . . . GO", "TIME-OUT TEST, REPETITIONS: 1", KERNEL, "!NOGO", "!DISAGREE"]),
    ("timer 0 fails always at 15 MHz", "--pit-lost 0,1,1000000", ["CPU 15.00 MHz . ? . . . TIMERS DISAGREE NOGO", "REPETITIONS: 99", "USART/TIMER . . GO", "PIC ? . *. ?. NOGO", SLOW + ". . *. ?. GO", FAST_ONLY,
                                                                      "GENERAL . . . - . . . . . GO"] + NOGO + ["!EXPECTED"]),
    # The PIT holds only one value at a time. V2.3 reported a timer error with these mixtures of 3 and 4 wait states
    ("moment of the timer error of V2.3, 1", "--ram-mix 0.6125 --hd0 {ide}", ["CLOCK SWITCHED GO", "GENERAL . . . - . . . . . GO", KERNEL, "!NOGO", "!DISAGREED"]),
    ("moment of the timer error of V2.3, 2", "--ram-mix 0.6875 --hd0 {ide}", ["CLOCK SWITCHED GO", "GENERAL . . . - . . . . . GO", KERNEL, "!NOGO", "!DISAGREED"]),
    ("2 of 100 accesses to the PIT fail", "--pit-noise 0.02,1 --hd0 {ide}", ["CPU 15.00 MHz . . . . . CLOCK SWITCHED GO", "REPETITIONS: ", KERNEL, "!NOGO"]),
    ("1 of 10 accesses to the PIT fails", "--pit-noise 0.1,3 --hd0 {ide}", ["CLOCK SWITCHED GO", "REPETITIONS: ", "GENERAL . . . - . . . . . GO", KERNEL, "!NOGO"]),
    ("timer 2 not loaded for the baud rate", "--pit-lost 2,5,3 --hd0 {ide}", ["KEYBOARD . . . . . GO", KERNEL, "!NOGO"]),
    ("1 of 200 accesses to the PIT fails", "--pit-noise 0.005,2 --hd0 {ide}", ["CPU 15.00 MHz . . . . . CLOCK SWITCHED GO", KERNEL, "!NOGO"]),
    ("1 of 1000 accesses to the PIT fails", "--pit-noise 0.001,3 --fd3 {floppy}", ["CPU 15.00 MHz . . . . . CLOCK SWITCHED GO", "BLOCKS GOOD", "!NOGO"]),
    ("longest text with a defective timer", "--ops 3 --per 1,1,1 --ram-fault 0x70000 --keyboard none --pit-dead 0 --idle 12",
     ["REPETITIONS: 9"] + 2 * ["REPETITIONS: 99"] + ["KEYBOARD ? ? . ? ? NOGO", "RAM-TEST", "PARITY-TEST"] + 2 * (3 * ["OPS PER 02 . . GO"] + ["TWO OPS CARDS"]) + SCREEN + NOGO),
    ("no terminal card", "--no-kgs --log-tone --seconds 50", ["(tone: 32 beeps", "(HALT:", "!A C T -"]),
    ("terminal card with a long self test", "--kgs-start 18000 --hd0 {ide}", SCREEN + [KERNEL, "!NOGO"]),
    ("no interrupts of the terminal card", "--irq-dead 7", ["PIC . . *? ?. NOGO"] + NOGO),
    ("no KES", "--no-kes", ["KES ? NOGO", ":I0: . KINGSTON"] + NOGO + ["!:F0:"]),
    ("KES without interrupt", "--irq-dead 5", ["KES . . . . . ? . NOGO", "INT FF"] + NOGO),
    ("KES hangs", "--kes-op 1e6", ["KES . ? - - - - - NOGO", SLOW + ". ? - - - - - NOGO", "ROM FF", ":I0: . KINGSTON"] + NOGO + ["!:F0:"]),
    ("KES starts slowly", "--kes-start 900 --fd3 {floppy}", ["KES . . . . . . . GO", "BLOCKS GOOD"]),
    ("KES needs 1.3 ms after the reset", "--kes-start 0.8 --kes-first 0.5 --fd3 {floppy}", ["KES . . . . . . . GO", "BLOCKS GOOD"]),
    # Floppy that runs the ROM in the RAM, started by the original ROM V1.1
    ("RAM floppy, then IDE", START_RAM + "--hd0 {ide} --idle 30", RAM_COPY + IDE + BOOT + [KERNEL, "!NOGO", "!NO DEVICE"]),
    ("RAM floppy, then another floppy", START_RAM + "--change {floppy} --on STARTING '~~~^' --idle 30", RAM_COPY + BOOT + ["BOOTING FROM :F3:", "PARAMETER () BLOCKS GOOD", "!NOGO"]),
    ("RAM floppy, fitted EPROMs too slow", START_RAM + "--rom-slow 1000 --idle 30", ["V30IDE FROM RAM", "CPU 15.00 MHz . . ? ? . STAYING AT 3.69 MHz NOGO"] + NOGO),
    ("RAM floppy, damaged", START_RAM.replace("{ram}", "{badram}"), ["LOADING", "THE FLOPPY IS DAMAGED", "!STARTING"]),
    ("RAM floppy with OPS", "--ops 3 --fd3 {ram} --keys C " + AT + "B:F3:_", ["NO RAM AT F0000", "!LOADING"]),
    ("floppy with bad cylinders", "--fd-bad 3,10 --fd3 {floppy}", ["BOOTING FROM :F3:", "*Bad Read operation*", "*Break* at F800:"]),
]


def random_cases(number, seed):
    """Normal starts. None of the delays may lead to an error, so this finds races between the ROM and the devices."""
    rnd = random.Random(seed)

    def ms(low, high):                              # all orders of magnitude have the same probability
        return "%.4g" % 10 ** rnd.uniform(low, high)

    for number in range(number):
        busy = ms(-3, 0)
        request = float(rnd.choice([ms(-3, 0), rnd.uniform(0.2, 0.7)]))     # the second range hits the start of the interrupt test
        options = ["--slow", "%.4f" % rnd.choice([3.6864, 3.6864, 4.9152, rnd.uniform(3.4, 5.3)]), "--fast", "%.4f" % rnd.choice([15, 15, 15, 12, rnd.uniform(8, 16.3)]), "--ram-mix", "%.4f" % rnd.random(),
                   "--kes-start", ms(-2, 2.5), "--kes-first", ms(-2, 1.5), "--kes-busy", busy, "--kes-int", "%.4f" % (float(busy) + request), "--kes-op", ms(-1, 2),
                   "--kes-poll", ms(-2, 1), "--kes-sector", ms(-1, 1), "--ide-ready0", ms(-1, 3), "--ide-ready1", ms(-1, 3), "--kgs-start", "%.0f" % rnd.uniform(500, 19000)]
        options += rnd.choice([["--keyboard", "k7637"], ["--keyboard", "k7672"], ["--keyboard", "k7672", "--k7672-wiring"]])
        if rnd.random() < 0.3:
            options.append("--busy-ff")
        cards = rnd.choice([0, 0, 0, 1, 2, 3])
        if cards:
            options += ["--ops", str(cards), "--per", ",".join(map(str, rnd.sample(range(4), 3)))]
        device, end = rnd.choice([("hd0", KERNEL), ("hd1", KERNEL), ("fd", "BLOCKS GOOD"), ("fd", "SUM GOOD")])
        if device == "fd":
            options += ["--fd%d" % rnd.randrange(4), "{floppy}" if end == "BLOCKS GOOD" else "{program}"]
        else:
            options += ["--" + device, "{ide}"]
        if rnd.random() < 0.2:
            options += ["--hd0" if device == "hd1" else "--hd1", "none"]
        key = rnd.choice(["", "", "T", "?", "c"])
        if key:
            options += ["--keys", key]
        if rnd.random() < 0.3:                      # an 8086, or the ZVE without the V30IDE board
            options += rnd.choice([["--8086"], ["--original", rnd.choice("01")], ["--8086", "--original", rnd.choice("01")]])
            if "--original" in options and device != "fd":
                options += ["--fd0", "{floppy}"]
                end = "BLOCKS GOOD"
        yield "random %d: %s" % (number, " ".join(options)), " ".join(options + ["--seconds", "200", "--idle", "10"]), [MONITOR[0] if key == "c" else end, "!NOGO", "!DISAGREED"]


def make_images():
    os.makedirs(BUILD, exist_ok=True)
    kernel = images.kernel(BUILD)
    small = images.kernel(BUILD, 20000, 9000)
    files = {"readme": b"Test\n" * 50, "mutos": kernel, "test": small, "kernel.2026-12": small, "short": kernel[:70000], "empty": b""}
    result = {"ide": images.file_system(files), "part": images.partition(images.file_system({"mutos": kernel}, first_node=2100)),
              "garbage": images.old_boot_sector(images.file_system(files), 0x6F20736B), "notable": images.old_boot_sector(images.file_system(files), 0),
              "nofs": images.old_boot_sector(bytes(100000), 63),
              "floppy": images.floppy(BUILD), "program": images.program_floppy(BUILD), "empty": bytes(images.FLOPPY)}
    for chip, at in (("262", 0x2000), ("260", 0x2001), ("261", 0x7000), ("259", 0x7001)):
        data = bytearray(open(ROM, "rb").read())
        data[at] ^= 0x40                            # disassembler of the monitor, unused part
        result["bad" + chip] = bytes(data)
    result["ram"] = open(os.path.join(HERE, "..", "build", "v30ide-ram.img"), "rb").read()
    result["badram"] = result["ram"][:20000] + bytes([result["ram"][20000] ^ 1]) + result["ram"][20001:]
    paths = {"old": OLD_ROM}
    for name, data in result.items():
        paths[name] = os.path.join(BUILD, name + ".img")
        open(paths[name], "wb").write(data)
    return paths


def run(case, emu, paths):
    """Returns the text of the errors (empty: good) and the lines of the screen."""
    _, options, lines = case
    args = [a[1:-1] if a[0] == "'" else a for a in re.findall(r"'[^']*'|\S+", options.format(**paths))]
    if "--rom" not in args:
        args += ["--rom", ROM]
    if "--idle" not in args:
        args += ["--idle", "8"]
    if "--seconds" not in args:
        args += ["--seconds", "90"]
    out = subprocess.run([emu] + args, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, encoding="latin-1").stdout
    out, _, end = out.partition("--- stopped at")
    out += "STOPPED: " + end.split(": ", 1)[-1].split("\n")[0]        # the reason
    screen = [re.sub(" +", " ", re.sub(r"^ *[\d.]+ s \| ?", "", line)).strip() for line in out.splitlines()]
    errors, at = [], 0
    for text in lines:
        if text[0] == "!":
            errors += ["unexpected: " + line for line in screen if text[1:] in line]
            continue
        found = [n for n in range(at, len(screen)) if text in screen[n]]
        if found:
            at = found[0] + 1
        else:
            errors.append("missing: " + text)
    errors += [line for line in screen if line.startswith("!!!")]
    return errors, screen


def main():
    global ROM
    args = sys.argv[1:]
    verbose = "-v" in args
    args = [a for a in args if a != "-v"]
    if args and os.path.exists(args[0]):
        ROM = args.pop(0)
    if "--random" in args:
        at = args.index("--random")
        cases = list(random_cases(int(args[at + 1]), args[at + 2] if len(args) > at + 2 else "1"))
    else:
        cases = [c for c in CASES if not args or any(a.lower() in c[0].lower() for a in args)]
    emu = os.path.join(BUILD, "emu")
    paths = make_images()
    subprocess.run(["cc", "-O2", "-o", emu, os.path.join(SIM, "emu.c")], check=True)
    bad = 0
    with concurrent.futures.ThreadPoolExecutor(os.cpu_count()) as pool:
        for case, (errors, screen) in zip(cases, pool.map(lambda c: run(c, emu, paths), cases)):
            if errors or not case[0].startswith("random"):
                print("%-4s %s" % ("BAD" if errors else "ok", case[0]))
            bad += bool(errors)
            for line in errors + (["screen:"] + screen if errors or verbose else []):
                print("       " + line)
    print("%d cases, %d bad" % (len(cases), bad))
    return bad != 0


if __name__ == "__main__":
    sys.exit(main())
