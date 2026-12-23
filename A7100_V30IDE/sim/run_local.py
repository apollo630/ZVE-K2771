#!/usr/bin/env python3
"""EPROM and on-board I/O accesses of the ZVE K2771 at a chosen CPU clock: wait states, length of the strobes, slowest EPROM.

Uses the same changed copy of the models as run_mem.py. Needs Icarus Verilog. Results: README.md
"""
import os
import shutil
import subprocess
from concurrent.futures import ThreadPoolExecutor

import run_mem
from run_inta import BUILD, HERE, SOURCES, edit

ROM = os.path.abspath(os.path.join(HERE, "..", "..", "original", "roms", "ROM_A7100", "ZVE-K2771.10"))


def prepare():
    run_mem.prepare()
    shutil.copy(os.path.join(HERE, "local.v"), BUILD)
    shutil.copy(os.path.join(ROM, "ZVE-K2771.10.rom"), os.path.join(BUILD, "rom.bin"))
    # Access time from the address and from /CE as variables. /CE and /OE are joined on the board, so the time from /CE decides and not the short one from /OE
    edit("models_lsi.v", [("assign #(TACC) q", "assign #(tests.t_adr) q"), ("assign #(60) {p19, p18", "assign #(tests.t_ce) {p19, p18")])
    subprocess.run(["iverilog", "-g2012", "-I", ".", "-DEN_125=12", "-DMCE_ON=15", "-DALE_OFF=8", "-DTAELCV=%d" % run_mem.TAELCV,
                    "-DROMDIR=\"%s/ZVE-K2771.10-\"" % ROM, "-s", "tests", "-o", "local.vvp"] + SOURCES[:-1] + ["local.v"], cwd=BUILD, check=True)


def run(mhz, t_adr, t_ce):
    """Output lines of local.v: EPROM, input, output."""
    r = subprocess.run(["vvp", "-n", "local.vvp", "+P=%.2f" % (1000.0 / mhz), "+t_adr=%d" % t_adr, "+t_ce=%d" % t_ce],
                       cwd=BUILD, capture_output=True, text=True, check=True)
    return [x for x in r.stdout.splitlines() if x.startswith(("EPROM:", "input", "output", "no end"))]


def slowest(mhz, t_ce=None):
    """Longest access time in ns (steps of 5) that still gives the right data; with t_ce only the time from the address changes."""
    good, bad = 40, 1000
    while bad - good > 5:
        ns = (good + bad) // 10 * 5
        if " good " in run(mhz, ns, t_ce or ns)[0]:
            good = ns
        else:
            bad = ns
    return good


def report(mhz):
    text = ["%7.4f MHz" % mhz] + ["    " + x for x in run(mhz, 40, 40)] + ["    slowest EPROM: %d ns" % slowest(mhz)]
    if mhz == 15:
        text.append("    the same if only the time from the address counted: %d ns" % slowest(mhz, 40))
    return "\n".join(text)


def main():
    prepare()
    with ThreadPoolExecutor(os.cpu_count()) as pool:
        for text in pool.map(report, (3.6864, 4.9152, 10, 12, 15)):
            print(text)


if __name__ == "__main__":
    main()
