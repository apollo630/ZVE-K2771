"""Smallest value of every time that timing_check.v has measured, over the four parts of the tests. usage: times.py DIR"""
import sys, re
best = {}
for p in "1234":
    for l in open(f"{sys.argv[1]}/{p}"):
        m = re.match(r"  (.{62}) +(-?\d+) +(-?\d+) +(-?\d+)", l)
        if m and (m[1] not in best or int(m[2]) < best[m[1]][0]): best[m[1]] = (int(m[2]), int(m[3]))
print(f"{'smallest value of all tests (ns)':62} value limit reserve")
for k, (v, l) in best.items(): print(f"{k} {v:5} {l:5} {v-l:7}{'  <--' if v < l else ''}")
