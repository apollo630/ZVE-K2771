#!/usr/bin/env python3
"""Generates a Verilog netlist of the whole board from the hand-transcribed netlists.

Usage: gen_verilog.py [jumper file] > board.v
Every IC of the netlist becomes one instance of the behavioural model of its type
(models_ttl.v, models_lsi.v, cpu_bfm.v), named after its position code. The wiring is taken from the
netlist without any change, so a wiring error in the netlist is a wiring error in the simulation.
Wire-wrap jumpers come from the jumper file. The analogue parts (crystals, current loop, RC networks)
are left out; the board module gets two extra ports for the current loop.
"""
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "tools"))
from gen_kicad import read_netlists  # noqa: E402
from parts import PARTS  # noqa: E402

MODELS = ["models_ttl.v", "models_lsi.v", "cpu_bfm.v"]
# common pin of the resistor networks
NETWORKS = {"R1": "01", "R101": "01", "R102": "01", "R103": "01", "R2": "08", "R3": "08", "R12": "08"}
# analogue parts that have no digital meaning
ANALOG = set("W101 R401 R5 V301 V101 R8 R9 R402 R1001 R1201 R11 R1202 R14 R1002 V102 R7 R6 V2 V302 W102 "
             "V5 C601 V6 C602 R1 R2 R3 R4 C4 V402 R17 V401 C3 C101 C502 C201 C701 C702 C703 C704 C705".split())
PARAMS = {
    "DLBG": ".HALF(33.908)",   # 14.7456 MHz crystal, CPU clock
    "DLAW": ".HALF(50.863)",   # 9.8304 MHz crystal, bus clock
    "GLBO": ".WIDTH(`TIMEOUT_NS)",
    "CGCL": ".IMAGE(`ROM_CGCL)", "BOCL": ".IMAGE(`ROM_BOCL)",
    "AWCL": ".IMAGE(`ROM_AWCL)", "AHCL": ".IMAGE(`ROM_AHCL)",
}
SUPPLY = {"+5V": "VCC", "GND": "GND", "+12V": "V12"}


def vname(net):
    if net in SUPPLY:
        return SUPPLY[net]
    n = net
    if n.startswith("n_"):
        n = "l_" + n[2:]
    if n.startswith("/"):
        n = n[1:] + "_n"
    n = re.sub(r"[^A-Za-z0-9_]", "_", n)
    return "x" + n if n[0].isdigit() else n


def model_ports():
    ports = {}
    for fn in MODELS:
        src = open(os.path.join(HERE, fn)).read()
        src = src.replace("\\\n", "\n")
        src = re.sub(r"//.*", "", src)
        macro = {}
        for m in re.finditer(r"`define (\w+)\((\w+)[^)]*\)\s*module \2\(([^;]*)\);", src):
            macro[m[1]] = set(re.findall(r"\bp\d\d\b", m[3]))
        for m in re.finditer(r"^`(\w+)\((\w+),", src, re.M):
            if m[1] in macro:
                ports[m[2]] = macro[m[1]]
        for m in re.finditer(r"^module (\w+)\s*(?:#\(.*?\))?\(([^;]*?)\);", src, re.M | re.S):
            ports[m[1]] = set(re.findall(r"\bp\d\d\b", m[2]))
    return ports


def main():
    jumper_file = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "jumpers_K2771.10.txt")
    parts, order = read_netlists()
    parent = {}
    on_conn = {n for p in parts.values() if p.typ == "CONN" for n in p.pins.values()}

    def find(n):
        parent.setdefault(n, n)
        while parent[n] != n:
            n = parent[n]
        return n

    def rank(n):
        return (n not in SUPPLY, n not in on_conn, n.startswith("n_"), re.match(r"N\d+$", n) is not None, len(n))

    def join(a, b):
        a, b = find(a), find(b)
        if a != b:
            if rank(b) < rank(a):
                a, b = b, a
            parent[b] = a

    tied = {}          # net -> supply, for jumpers to GND or +5V (kept as an assignment, so that a test can change it)
    for ln in open(jumper_file):
        tok = ln.split("#")[0].split()
        if tok:
            nets = []
            for t in tok:
                pos, _, pin = t.partition(".")
                nets.append(parts[pos].pins[pin or "1"])
            sup = [n for n in nets if n in SUPPLY]
            if sup:
                tied.update((n, sup[0]) for n in nets if n not in SUPPLY)
            else:
                join(*nets)

    ports_of = model_ports()
    out, pulls, used, conn, notes = [], {}, set(), set(), []

    def net(n):
        v = vname(find(n))
        used.add(v)
        return v

    for key in order:
        p = parts[key]
        if p.typ in ("PIN", "SW", "W3", "C", "Y") or p.pos in ANALOG and p.typ not in NETWORKS:
            continue
        if p.typ == "CONN":
            conn.update(net(n) for n in p.pins.values() if n not in SUPPLY and n != "NC")
            continue
        if p.typ in NETWORKS:
            com = NETWORKS[p.typ]
            assert p.pins.get(com) == "+5V", (p.pos, com, p.pins.get(com))
            for pin, n in p.pins.items():
                if pin != com and n != "NC":
                    pulls[net(n)] = "pullup"
            continue
        if p.typ == "R":
            a, b = p.pins["1"], p.pins["2"]
            sup = [x for x in (a, b) if x in SUPPLY]
            assert len(sup) == 1, (p.pos, a, b)
            other = b if a in SUPPLY else a
            pulls[net(other)] = "pulldown" if sup[0] == "GND" else "pullup"
            continue
        if p.typ not in ports_of:
            sys.exit("no model for %s (%s)" % (p.typ, p.pos))
        con = []
        supply = PARTS[p.typ][3]
        for pin in sorted(p.pins):
            n = p.pins[pin]
            if pin in supply:
                assert n == supply[pin], (p.pos, pin, n)
                continue
            if "p" + pin not in ports_of[p.typ]:
                notes.append("%s.%s (%s) is not modelled" % (p.pos, pin, n))
                continue
            con.append(".p%s(%s)" % (pin, "" if n == "NC" else net(n)))
        for pin in sorted(ports_of[p.typ]):
            if pin[1:] not in p.pins:
                notes.append("%s.%s has no entry in the netlist" % (p.pos, pin[1:]))
        par = " #(%s)" % PARAMS[p.pos] if p.pos in PARAMS else ""
        name = p.pos + "_" + p.typ if key != p.pos else p.pos
        out.append("  %s%s %s(%s);" % (p.typ, par, name, ", ".join(con)))

    conn |= {vname(find("/AUX-RESET"))}
    conn -= set(SUPPLY.values())
    extra = ["loop_rx", "loop_tx"]
    print("// Generated by gen_verilog.py - do not edit")
    print("`timescale 1ns / 100ps")
    print("module board(%s);" % ", ".join(sorted(conn) + extra))
    print("  inout %s;" % ", ".join(sorted(conn)))
    print("  input loop_rx;   // 1 = current in the receive loop (mark)")
    print("  output loop_tx;  // 1 = current in the transmit loop (mark)")
    print("  supply1 VCC, V12; supply0 GND;")
    inner = sorted(used - conn - set(SUPPLY.values()))
    print("  wire %s;" % ", ".join(inner))
    print("  // read-only aliases for nets that are joined by a jumper")
    for n in sorted(parent):
        if find(n) != n and n not in SUPPLY:
            print("  wire %s = %s;" % (vname(n), net(n)))
    print("  // jumpers to a supply")
    for n in sorted(tied):
        print("  assign %s = %s;" % (net(n), vname(tied[n])))
    print("  // optocouplers and current sources (analogue part, see ifss.cir)")
    print("  assign #(3000) %s = loop_rx;" % net("n_ECEK_1A"))
    print("  assign #(3000) loop_tx = ~%s;" % net("n_OPT2_K"))
    for n, k in sorted(pulls.items()):
        if n not in SUPPLY.values():
            print("  %s(%s);" % (k, n))
    print("\n".join(out))
    print("endmodule")
    # port list for the testbench: one wire per port, same names
    names = sorted(conn) + extra
    ports = ("// Generated by gen_verilog.py - do not edit\n"
             "wire %s;\nwire loop_tx; reg loop_rx; initial loop_rx = 1;\n`define BOARD_PORTS %s\n"
             % (", ".join(sorted(conn)), ", ".join(".%s(%s)" % (n, n) for n in names)))
    path = os.path.join(HERE, "build", "ports.vh")
    if not os.path.exists(path) or open(path).read() != ports:       # untouched while other simulations are compiled
        with open(path, "w") as f:
            f.write(ports)
    for n in notes:
        print(n, file=sys.stderr)


if __name__ == "__main__":
    main()
