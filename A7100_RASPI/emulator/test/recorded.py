#!/usr/bin/env python3
"""Runs the recordings of a real V20 and a real 8086 through the core.

usage: recorded.py v30|8086 DIRECTORY [--all-flags] [options of recorded.c]
DIRECTORY is a clone of https://github.com/SingleStepTests/v20 or https://github.com/SingleStepTests/8086 (about 3 GByte each, not in this repository).
The V20 files have no mask for undefined flags, it is taken from their metadata.json. --all-flags compares the undefined flags, too."""
import glob
import json
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.join(HERE, "..", "build", "recorded")


def masks(path):
    """Mask of the flags for each opcode, as 'C0.4'."""
    out = {}
    for op, entry in json.load(open(path))["opcodes"].items():
        out[op] = entry.get("flags-mask", 0xFFFF)
        for reg, sub in entry.get("reg", {}).items():
            out["%s.%s" % (op, reg)] = sub.get("flags-mask", 0xFFFF)
    return out


def main():
    cpu, top = sys.argv[1:3]
    options = [a for a in sys.argv[3:] if a != "--all-flags"]
    groups = [("v1_native_binary", [])] if cpu == "v30" else [("v2/full/core", []), ("v2/full/supplemental", []), ("v2/full/tin_instruction", ["--pins"])]
    mask = {} if cpu == "8086" or "--all-flags" in sys.argv else masks(os.path.join(top, "v1_native_binary", "metadata.json"))
    jobs = []
    for directory, more in groups:
        for f in sorted(glob.glob(os.path.join(top, directory, "*.MOO.gz"))):
            m = mask.get(os.path.basename(f)[:-7], 0xFFFF)
            jobs.append([TOOL, cpu, "--mask", "%X" % m] + more + options + [f])
    if not jobs:
        sys.exit("no recordings in " + top)
    tests = bad = skipped = 0
    with ThreadPoolExecutor(os.cpu_count()) as pool:
        for job, r in zip(jobs, pool.map(lambda j: subprocess.run(j, capture_output=True, text=True), jobs)):
            lines = r.stdout.splitlines()
            if r.returncode > 1 or not lines:
                sys.exit("failed: %s %s" % (job[-1], r.stderr))
            n, _, d, _, k = lines[-1].split()[:5]
            skipped += int(k)
            tests += int(n)
            bad += int(d)
            if lines[:-1]:
                print("\n".join(lines[:-1]), flush=True)
    print("%d files, %d tests, %d differ, %d skipped (MOV CS, POP CS with an interrupt)" % (len(jobs), tests, bad, skipped))
    return bad != 0


if __name__ == "__main__":
    sys.exit(main())
