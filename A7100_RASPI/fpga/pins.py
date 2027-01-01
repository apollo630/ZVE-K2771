#!/usr/bin/env python3
"""Pin list of the FPGA (MachXO2-7000 or -4000 in TQFP-144). Writes the constraints for the placement (default), the table for
pins.md (--md) or checks the list against the database of Project Trellis (--check DIR, a clone of YosysHQ/prjtrellis-db)."""
import json
import sys

# side of the chip -> bank: left 5, 4, 3 (pins 1-35), bottom 2 (38-71), right 1 (73-107), top 0 (109-143)
LEFT = [1, 2, 3, 4, 5, 6, 9, 10, 11, 12, 13, 14, 15, 17, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 31, 32, 33, 34, 35]
BOTTOM = [38, 39, 40, 41, 42, 43, 44, 45, 47, 48, 49, 50, 52, 54, 55, 56, 57, 58, 59, 60, 61, 62, 63, 65, 67, 68, 69, 71]
RIGHT = [73, 74, 75, 76, 77, 78, 81, 82, 83, 84, 85, 86, 87, 89, 91, 92, 93, 94, 95, 96, 97, 98, 99, 100, 103, 104, 105, 106, 107]
TOP = [111, 112, 113, 114, 115, 117, 121, 122, 127, 128, 132, 133, 138, 139, 140, 141, 142, 143]
FIXED = {109: "DONE", 110: "INITN", 119: "PROGRAMN", 120: "JTAGENB", 125: "SDA", 126: "SCL", 130: "TMS", 131: "TCK", 136: "TDI", 137: "TDO", 70: "SN"}

bus = lambda n, a, b: ["%s[%d]" % (n, i) for i in range(a, b + 1)]
# port of card.v, name on the card, direction seen from the FPGA, group
PORTS = {
    "ad": ("AD%d", "both", "CPU socket"), "ah": ("A%d", "out", "CPU socket"), "s_n": ("/S%d", "out", "CPU socket"),
    "bhe_n": ("/BHE", "out", "CPU socket"), "lock_n": ("/LOCK", "out", "CPU socket"), "zclk": ("CLK", "in", "CPU socket"),
    "ready": ("READY", "in", "CPU socket"), "reset": ("RESET", "in", "CPU socket"), "intr": ("INTR", "in", "CPU socket"), "nmi": ("NMI", "in", "CPU socket"),
    "cpu_oe_n": ("CPU_OE#", "out", "level shifters"), "ad_dir": ("AD_DIR", "out", "level shifters"),
    "xb": ("XB%d", "both", "X1, shared"), "adr_oe_n": ("ADR_OE#", "out", "level shifters"), "dat_oe_n": ("DAT_OE#", "out", "level shifters"),
    "dat_dir": ("DAT_DIR", "out", "level shifters"), "slow_oe_n": ("SLOW_OE#", "out", "level shifters"), "int_clk": ("INT_CLK", "out", "level shifters"),
    "bhen_n": ("/BHEN", "in", "X1"), "mrdc_n": ("/MRDC", "in", "X1"), "mwtc_n": ("/MWTC", "in", "X1"), "iorc_n": ("/IORC", "in", "X1"),
    "iowc_n": ("/IOWC", "in", "X1"), "busy_n": ("/BUSY", "in", "X1"), "inta_n": ("/INTA", "in", "X1"), "cbrq_n": ("/CBRQ", "in", "X1"),
    "bclk_n": ("/BCLK", "in", "X1"), "xack_n": ("/XACK", "in", "X1"), "init_n": ("/INIT", "in", "X1"),
    "xack_oe_n": ("XACK_OE#", "out", "level shifters"), "init_drv": ("INIT_DRV", "out", "level shifters"), "osc": ("100 MHz", "in", "oscillator"),
    "pd": ("PI_D%d", "both", "Raspberry Pi"), "prd_n": ("PI_RD#", "in", "Raspberry Pi"), "pwr_n": ("PI_WR#", "in", "Raspberry Pi"),
    "pa": ("PI_A%d", "in", "Raspberry Pi"), "attn": ("PI_ATTN", "out", "Raspberry Pi"), "wake": ("PI_WAKE", "out, open drain", "Raspberry Pi"),
    "dbg": ("DBG%d", "out", "measuring header"), "ide_led": ("IDE_LED", "out", "X1"),
}
# Order found with the trial layout (../trial-layout/): the chip is turned by 180 degrees, pins 1-36 look to the CPU cable, 37-72 to X1,
# 73-108 to the Raspberry Pi (in the order of its header). None = free pin.
ORDER = {
    "left": (LEFT, bus("ad", 0, 15) + ["ad_dir", "cpu_oe_n"] + ["zclk"] + bus("ah", 0, 3) + ["bhe_n"] + bus("s_n", 0, 2) + ["lock_n", "ready"]),
    "bottom": (BOTTOM, bus("xb", 0, 19)[::-1] + ["dat_dir", "dat_oe_n", "adr_oe_n", "slow_oe_n", "int_clk", "bhen_n", "mwtc_n", "mrdc_n"]),
    "right": (RIGHT, ["ide_led", "wake", "pa[1]", "pd[6]", "pd[7]", "pd[9]", "pd[10]", "pd[14]", "pd[15]", "attn", "pd[2]", "pd[1]", None, "pd[3]", "pd[0]", "pwr_n",
                      "pa[0]", "prd_n", "pd[4]", "pd[5]", "pd[11]", "pd[8]", None, "pd[12]", "pd[13]", None, "dbg[2]", "dbg[1]", "dbg[0]"]),
    "top": (TOP, ["init_drv", "xack_oe_n", "xack_n", "init_n", "iorc_n", "iowc_n", "busy_n", "osc", "inta_n", "cbrq_n", "bclk_n", None, None, None, None, "reset", "intr", "nmi"]),
}


def assign():
    pins = {}
    for side, (numbers, names) in ORDER.items():
        numbers = list(numbers)
        if "osc" in names:                                   # the oscillator needs a clock input: 128 = PCLKT0_1
            pins[128] = "osc"
            numbers.remove(128)
            names = [n for n in names if n != "osc"]
        assert len(names) == len(numbers), side
        pins.update(zip(numbers, names))
    return pins


def split(port):
    name, _, i = port.partition("[")
    return name, int(i[:-1]) if i else None


def title(port):
    name, i = split(port)
    t = PORTS[name][0]
    return t % (i + 16 if name == "ah" else i) if "%d" in t else t


def bank(n):
    return 0 if n > 107 else 1 if n > 72 else 2 if n > 37 else 3 if n > 24 else 4 if n > 12 else 5


def main():
    pins = assign()
    free = [n for n, p in pins.items() if p is None]
    if "--md" in sys.argv:
        print("| Pin | Bank | Signal | Port in `card.v` | Direction | Group |\n|---|---|---|---|---|---|")
        for n in sorted(list(pins) + list(FIXED)):
            if n in FIXED:
                use = {"DONE": "clear of the interrupt latch", "INITN": "**free**, pad with pull-up"}.get(FIXED[n], "configuration")
                print("| %d | %d | %s | – | – | %s |" % (n, bank(n), FIXED[n], use))
            elif pins[n] is None:
                print("| %d | %d | **free** | – | – | pad |" % (n, bank(n)))
            else:
                _, d, g = PORTS[split(pins[n])[0]]
                print("| %d | %d | `%s` | `%s` | %s | %s |" % (n, bank(n), title(pins[n]), pins[n], d, g))
    elif "--check" in sys.argv:
        d = sys.argv[sys.argv.index("--check") + 1]
        for chip in ("LCMXO2-7000", "LCMXO2-4000"):
            db = json.load(open("%s/MachXO2/%s/iodb.json" % (d, chip)))
            meta = {(m["row"], m["col"], m["pio"]): m for m in db["pio_metadata"]}
            real = {int(n): meta[l["row"], l["col"], l["pio"]] for n, l in db["packages"]["TQFP144"].items()}
            assert set(real) == set(pins) | set(FIXED), "pins missing: %s" % (set(real) ^ (set(pins) | set(FIXED)))
            for n, m in real.items():
                assert m["bank"] == bank(n), n
                if n in FIXED:
                    assert FIXED[n] in m["function"], n
            assert real[128]["function"].startswith("PCLKT")
            print("%s: %d pins, all in the database, same banks" % (chip, len(real)))
        used = [p for p in pins.values() if p]
        print("signals %d, free %d (%s) and INITN" % (len(used), len(free), ", ".join("%d bank %d" % (n, bank(n)) for n in sorted(free))))
    else:
        for n, p in sorted(pins.items()):
            if p:
                name = split(p)[0]
                print('LOCATE COMP "%s" SITE "%d";' % (p, n))
                d = PORTS[name][1]
                pull = "PULLMODE=NONE" if name in ("pd", "xb", "ad") else "PULLMODE=UP"
                print('IOBUF PORT "%s" IO_TYPE=LVCMOS33%s;' % (p, " " + pull if d != "out" else " DRIVE=8 SLEWRATE=SLOW"))
        print('FREQUENCY PORT "osc" 100.0 MHz;')


if __name__ == "__main__":
    main()
