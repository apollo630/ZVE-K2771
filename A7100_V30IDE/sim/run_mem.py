#!/usr/bin/env python3
"""Memory accesses of the ZVE K2771 over the system bus: number of clocks for a CPU clock and a memory card.

Uses the changed copy of the models that run_inta.py makes, with the delays that Jens measured. Needs Icarus Verilog.
Explanation and results: ../docs/memory-timing.md
"""
import os
import re
import shutil
import subprocess

import run_inta
from run_inta import BUILD, HERE, SOURCES, edit

TAELCV = 152                              # ns, /AEN to command of the 8288 (measured; data sheet 115 to 200)
CARDS = {"OPS": (466, 490), "SRAM": (10,)}                  # ns, command to /XACK (measured for reads)


def prepare():
    run_inta.prepare()
    shutil.copy(os.path.join(HERE, "mem.v"), BUILD)
    # The outputs of the 8288 model add 20 ns
    edit("models_lsi.v", [("#115 if (!aen_n) en = 1;", "#(`TAELCV - 20) if (!aen_n) en = 1;")])
    edit("backplane.v", [("#((io ? IO_NS : SLAVE_NS) - 1);", ""), ("#50 if (!(rd | wr))", "#(tests.XD - 1) if (!(rd | wr))")])
    # Wait generator FLBO: with 0 ns the three gates around it give 30 ns from CLK to /AENC, measured 28 ns
    path = os.path.join(BUILD, "models_ttl.v")
    text = open(path).read()
    i, j = re.search(r"module K175.*?endmodule", text, re.S).span()
    open(path, "w").write(text[:i] + text[i:j].replace("#(18)", "#(0)") + text[j:])


def build(ale_off, taelcv=TAELCV):
    out = "mem_%d_%d.vvp" % (ale_off, taelcv)
    subprocess.run(["iverilog", "-g2012", "-I", ".", "-DEN_125=12", "-DMCE_ON=15", "-DALE_OFF=%d" % ale_off, "-DTAELCV=%d" % taelcv,
                    "-s", "tests", "-o", out] + SOURCES[:-1] + ["mem.v"], cwd=BUILD, check=True)
    return out


def run(vvp, mhz, card, we=0):
    for ns in CARDS[card]:
        r = subprocess.run(["vvp", "-n", vvp, "+P=%.2f" % (1000.0 / mhz), "+xack=%d" % ns, "+we=%d" % we], cwd=BUILD, capture_output=True, text=True, check=True)
        print("  %7.4f MHz %-4s %3d ns: %s" % (mhz, card, ns, [x for x in r.stdout.splitlines() if x.startswith(("read", "write", "no end"))][-1]))


def main():
    prepare()
    for ale_off, text in ((8, "Wait generator starts with T2"), (30, "Wait generator misses T2 (reset released too late)")):
        print(text)
        vvp = build(ale_off)
        if ale_off == 8:
            for mhz in (3.6864, 3.75, 4.9152):
                run(vvp, mhz, "OPS")
        for card in CARDS:
            run(vvp, 15, card)
        run(vvp, 15, "SRAM", we=1)
        print(" SRAM card at other clocks")
        for mhz in (3.6864, 8, 10, 12, 13.3, 16):
            run(vvp, mhz, "SRAM")
    print("The same without the enable delay of the 8288 (only its output delay of 20 ns)")
    for ale_off in (8, 30):
        run(build(ale_off, 20), 15, "SRAM")


if __name__ == "__main__":
    main()
