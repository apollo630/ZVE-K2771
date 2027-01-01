#!/usr/bin/env python3
"""Tests of the emulator in the simulated A7100. usage: check.py [--rom V2.7.rom] [--scp IMAGE] [--mutos IMAGE]

Without --rom the ROM of A7100_V30IDE/rom/v30ide/build is used, if it has been built. Images with SCP and MUTOS are not in this repository."""
import argparse
import os
import re
import struct
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
BUILD = os.path.join(HERE, "..", "build")
TOP = os.path.join(HERE, "..", "..", "..")
V11 = os.path.join(TOP, "original/roms/ROM_A7100/ZVE-K2771.10/ZVE-K2771.10.rom")
TEMP = tempfile.mkdtemp()


def machine(own, cards, name=None):
    command = [os.path.join(BUILD, "machine")] + own + ["--"] + cards
    if name:
        command += ["--dump", os.path.join(TEMP, name)]
    r = subprocess.run(command, capture_output=True, text=True, errors="replace", timeout=600)
    return "\n".join(x for x in r.stdout.splitlines() if not x.startswith("|"))


def memory(name):
    with open(os.path.join(TEMP, name), "rb") as f:
        return f.read()


def rom(name):
    return os.path.join(BUILD, name + ".rom")


def ports():
    out = machine([], ["--rom", rom("ports"), "--original", "1"], "ports")
    d = memory("ports")
    want = {p: 0xFF for p in range(0xC1, 0xE0, 2)}                      # odd addresses of the local bus; nobody at the others: 00
    cards = {p for p in range(0xC0, 0xE0, 2)} | {0x200, 0x202}          # real chips
    bad = ["%04X" % p for p in range(0x800) if p not in cards and d[0x10000 + p] != want.get(p, 0)]
    fixed = {0xE130: 0xA7, 0xE132: 0x5A, 0xE134: 1, 0xE136: 0, 0xE138: 0}
    ide = set(range(0xE010, 0xE020, 2)) | {0xE02C}
    bad += ["%04X" % p for p in range(0xE000, 0xF000) if p not in ide and d[0x20000 + p - 0xE000] != fixed.get(p, 0xFF)]
    w = list(struct.unpack_from("<23H", d, 0x30000))
    good = [0xFF00, 0, 0, 0xFFA7, 0xFF5A, 0xFF01, None, 0xFF34, 0xFF12, 0xFF78, 0xFF56, 0xFF34, 0xFF34, 0xFFDF, 0xFF00, 0xFF13, 0xFFDF, 0xFFCF, None, None, 0xFFA7, 0xFF12, 0x600D]
    bad += ["result %d = %04X" % (i, v) for i, (v, g) in enumerate(zip(w, good)) if g is not None and v != g]
    if (w[18] ^ w[19]) != 0x40:
        bad.append("bit 6 of port C")
    if not d[0x3002E] & 0x20:
        bad.append("PC5 is not 1 before the end")
    if "computer switched off" not in out:
        bad.append("not switched off")
    t = [float(x) for x in re.findall(r"([\d.]+) s \| \(emulator: power off", out)]
    if len(t) != 2 or t[1] - t[0] < 0.05:
        bad.append("switched off before the images were closed")
    return "all ports, own functions, OFF", bad


def keys(version, cpu, clock, at):
    web, real = "abcdefghijklmnopqrstuvwxyz0123456789", "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
    name = "-".join((version, cpu, clock, at))
    machine(["--cpu", cpu, "--clock", clock, "--web", at, web, "--real", "0.1", real, "--web-break", "0.5"], ["--rom", rom(version)], name)
    d = memory(name)
    ticks, chars, nested, errors, isr, breaks, _, _, polled, good = struct.unpack_from("<10H", d, 0x30000)
    text = d[0x10000:0x10000 + chars].decode("latin-1")
    bad = []
    if "".join(c for c in text if c in web) != web or "".join(c for c in text if c in real) != real or len(text) != len(web + real):
        bad.append("keys: " + text)
    if errors or isr != 0x40 or breaks != 1 or good != 0x600D:
        bad.append("errors %d, ISR %04X, BREAK %d" % (errors, isr, breaks))
    if clock == "program" and not nested:
        bad.append("no nested interrupts")
    return "keys %s (%d nested, %d polled)" % (name, nested, polled), bad


def reset():
    out = machine(["--web-break", "0.2"], ["--rom", rom("reset"), "--restart"], "reset")
    w = struct.unpack_from("<5H", memory("reset"), 0x30000)
    bad = [] if w[0] == 0x1234 and w[1] != 0xBAD and w[2] == 0x00DF and w[3] in (10, 11) and w[4] == 0x600D else ["%04X " * 5 % w]
    if "11 HALT, 1 fetches" not in out:                                 # only after BREAK, otherwise the acknowledge cycles end the status HALT
        bad.append("LED: " + re.search(r"emulator: .*LED.*", out)[0])
    return "soft reset, HALT, LED", bad


def prefix(cpu):
    name = "prefix30" if cpu == "v30" else "prefix"
    machine(["--cpu", cpu], ["--rom", rom(name)], name)
    first, second, ticks, words, good = struct.unpack_from("<5H", memory(name), 0x30000)
    bad = [] if good == 0x600D and ticks > 100 and second == 200 else ["second order %d of 200, %d ticks, %04X" % (second, ticks, good)]
    if cpu == "v30" and (first != 200 or words != 20 * 256):            # all prefixes stay
        bad.append("%d of 200 blocks, %d of 5120 words to the port" % (first, words))
    if cpu == "8086" and first > 190:                                   # REP is lost
        bad.append("%d blocks complete, REP should be lost" % first)
    return "interrupts during REP with a segment prefix, %s (%d ticks)" % (cpu, ticks), bad


def threads():
    r = subprocess.run([os.path.join(BUILD, "threads"), rom("threads")], capture_output=True, text=True, timeout=120)
    return "real time with three threads", [] if not r.returncode else [x for x in r.stdout.splitlines() if x.endswith("BAD")] or [r.stderr]


def act(title, own, cards, wanted, lines, clocks=()):
    out = machine(own, cards)
    # the driver of MUTOS takes the interrupt of a character that the ROM has written for that of its own first one, if the CPU is fast
    bad = [x for x in out.splitlines() if "NOGO <" in x or "ERROR" in x or ("!!!" in x and not (title == "MUTOS" and "while IBF = 1" in x))]
    bad += ["missing: " + x for x in wanted if x not in out]
    n = len(re.findall(r" GO$", out, re.M))
    if n != lines:
        bad.append("%d lines with GO, not %d" % (n, lines))
    found = [float(x) for x in re.findall(r"CPU ([\d.]+) MHz", out)]
    if len(found) != len(clocks) or any(abs(a / b - 1) > 0.02 for a, b in zip(found, clocks)):
        bad.append("clocks %s, not %s" % (found, clocks))
    return title + (" " + " and ".join("%.2f" % x for x in found) + " MHz" if found else ""), bad


def main():
    a = argparse.ArgumentParser()
    a.add_argument("--rom", default=os.path.join(TOP, "A7100_V30IDE/rom/v30ide/build/v30ide.rom"))
    a.add_argument("--scp")
    a.add_argument("--mutos")
    a = a.parse_args()
    # real time first and alone
    jobs = [(ports,), (reset,), (prefix, "v30"), (prefix, "8086")]
    jobs += [(keys, v, c, k, t) for v in ("keys", "keys2") for c, k in (("v30", "program"), ("8086", "program"), ("v30", "fast")) for t in ("0.1", "0.1007", "3.1")]
    board = ["--original", "1", "--idle", "9"]
    eproms = ["--rom", V11] + board
    jobs.append((act, "ROM V1.1 from the EPROMs", ["--eprom"], ["--rom", V11, "--original", "1", "--idle", "15", "--seconds", "60"], ["TOTAL MEMORY = 768K", "OPS PER 40", "MONITOR"], 14))
    if os.path.exists(a.rom):
        v27 = ["--file", a.rom]
        for mhz in (15, 50, 100, 200, 400):
            jobs.append((act, "ROM V2.7, V30", v27 + ["--fast", str(mhz)], eproms, ["TOTAL MEMORY = 992K", "MONITOR"], 13, (4.9152, mhz)))
        jobs.append((act, "ROM V2.7, 8086", v27 + ["--cpu", "8086"], eproms, ["8086", "MONITOR"], 12, (4.9152,)))
        jobs.append((act, "ROM V2.7, 512K", v27 + ["--ram", "512"], eproms, ["TOTAL MEMORY = 512K", "MONITOR"], 13, (4.9152, 100)))
        jobs.append((act, "ROM V2.7 from the EPROMs", ["--eprom", "--fast", "200"], ["--rom", a.rom] + board, ["MONITOR"], 13, (4.9152, 200)))
        if a.scp:
            for cpu, clocks in (("v30", (4.9152, 100)), ("8086", (4.9152,))):
                jobs.append((act, "SCP, " + cpu, v27 + ["--cpu", cpu], eproms + ["--fd3", a.scp, "--on", "FOR USER", "_", "--on", "D>", "dir_"], ["SCP-Version", "MEMORY SIZE", "| D>dir"], 13 if cpu == "8086" else 14, clocks))
        if a.mutos:
            for mhz in (15, 100):
                jobs.append((act, "MUTOS", v27 + ["--fast", str(mhz)], eproms + ["--hd0", a.mutos, "--hd1", "none", "--on", "user login:", "root_", "--on", "#1", "sh_date_ls -l /etc_~~~echo ALL OK_"], ["user login:", "| ALL OK"], 12, (4.9152, mhz)))
    else:
        print("no ROM V2.7 (%s), its tests are left out" % a.rom)
    failed = 0

    def show(result):
        nonlocal failed
        print("%-50s %s" % (result[0], "; ".join(result[1]) if result[1] else "good"), flush=True)
        failed += bool(result[1])

    show(threads())
    with ThreadPoolExecutor(os.cpu_count()) as pool:
        for f in [pool.submit(*j) for j in jobs]:
            show(f.result())
    print("%d tests, %d failed" % (len(jobs) + 1, failed))
    return failed != 0


if __name__ == "__main__":
    sys.exit(main())
