#!/usr/bin/env python3
"""Self test of the original ROM (V1.1) with the card in the CPU socket (task C5).

Like ../../../original/sim/cosim.py, but the board has no CPU: the FPGA design sits in the socket and at X1, and every port
access, interrupt acknowledge, HALT and EPROM read goes over the link of the Raspberry Pi. The RAM is in the emulator, as
interfaces.md says; there is no memory card in the machine. The disk controller reaches it only through the FPGA (X1,
/XACK, queue, link). The parity error registers of the OPS cards are emulated, ROM V1.1 tests them.

Needs Python with unicorn. Usage: selftest.py [--progress] [other options of cosim.py]
"""
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
SIM = os.path.normpath(os.path.join(HERE, "../../../original/sim"))
sys.path.insert(0, SIM)
import cosim  # noqa: E402
from cosim import FETCH, IOR, IOW, MEMR, MEMW  # noqa: E402

ROM = 0xF8000
PER = {0x00: 0, 0x02: 1, 0x40: 2, 0x42: 3}                 # parity error registers of the OPS cards


class Card(cosim.Board):
    """The board with the FPGA; memory and parity registers are in the emulator."""

    def __init__(self, plusargs, folder):
        ops = int(next(p for p in plusargs if p.startswith("+ops="))[5:])
        super().__init__(["+ops=0"] + [p for p in plusargs if not p.startswith("+ops=")] + ["+ram=%d" % (ops * 64)], folder)
        self.top = min(ROM, ops * 0x40000)
        self.ram = bytearray(0x100000)
        self.mode = bytearray(0x100000)                    # 1 = byte written with inverted parity
        self.inv, self.err, self.irq = [0] * 4, [0] * 4, [0] * 4
        self.pc7 = self.level = 0
        self.ppi_mode = 0
        name = re.search(r'`define ROM_ALL "(.*)"', open(os.path.join(SIM, "config.vh")).read()).group(1)
        self.rom = open(os.path.join(SIM, name), "rb").read()
        self.checked = self.kes_bytes = self.kes_wrong = 0

    # ---- parity registers, as in backplane.v
    def parity_nmi(self):
        level = int(any(self.irq))
        if level and not self.level and self.pc7:
            self.nmi = True
        self.level = level

    def parity_read(self, a):
        c = a >> 18
        if self.mode[a] != self.inv[c] and not self.irq[c]:
            self.err[c] = (a >> 17 & 1) << 2 | 1 << (a & 1)
            self.irq[c] = 1
            self.parity_nmi()

    def poke(self, c, a, d):
        if c == "P":
            self.ram[a:a + 2] = d.to_bytes(2, "little")
            self.mode[a] = self.mode[a | 1] = 0
        else:
            super().poke(c, a, d)

    def cycle(self, st, a, bhe_n, d=0):
        lanes = [n for n in (0, 1) if (n == 0 and not a & 1) or (n == 1 and not bhe_n)]
        w = a & ~1
        if st in (FETCH, MEMR, MEMW):
            if a < self.top:
                self.cycles["memory in the emulator"] += 1
                self.debt += 4                             # the time of a memory cycle passes on the board, too (timer, keyboard)
                if self.debt > 1000:
                    self.cmd("N")
                for n in lanes:
                    if st == MEMW:
                        self.ram[w + n], self.mode[w + n] = d >> 8 * n & 0xFF, self.inv[a >> 18]
                    else:
                        self.parity_read(w + n)
                return int.from_bytes(self.ram[w:w + 2], "little")
            if a < ROM or st == MEMW:
                self.debt += 49152                         # no memory: the emulator answers itself, after 10 ms like the time-out of the ZVE
                self.cmd("N")
                return 0
            i = w - ROM
            v = int.from_bytes(self.rom[i:i + 2], "little")
            if (i >> 1) % 16 == 0:                         # a sample of the EPROMs is read through the socket
                self.checked += 1
                r = super().cycle(st, w, 0)
                if r != v:
                    print("EPROM %05X: %04X, file %04X" % (w, r, v))
            return v
        if (a & 0xFFFF) in PER:
            n = PER[a & 0xFFFF]
            if n < self.top >> 18:
                v = 0xFF08 | (~self.err[n] & 7)
                if st == IOW:
                    self.inv[n], self.err[n] = ~d & 1, 0
                self.irq[n] = 0
                self.parity_nmi()
                return v
        r = super().cycle(st, a, bhe_n, d)
        if st == IOW and a & 0xFF in (0xCC, 0xCE) and a < 0x100:
            v = d & 0xFF
            if a & 0xFF == 0xCC:
                self.pc7 = v >> 7
            elif v & 0x80:
                self.pc7 = 0
            elif v >> 1 & 7 == 7:
                self.pc7 = v & 1
        return r

    def master2(self, we, a, word, d=0):
        """The disk controller at X1: the byte must come out of, or arrive in, the memory of the emulator."""
        self.kes_bytes += 1
        if not we:
            super().poke("P", a & ~1, int.from_bytes(self.ram[a & ~1:(a & ~1) + 2], "little"))
            self.parity_read(a)
            r = super().master2(we, a, word)
            if r != self.ram[a]:
                self.kes_wrong += 1
            return r
        super().master2(we, a, word, d)
        self.ram[a] = int(self.cmd("G", 0, a), 16) & 0xFF
        self.mode[a] = self.inv[a >> 18]
        if self.ram[a] != d & 0xFF:
            self.kes_wrong += 1
        return 0


def build(args, folder):
    """cosim.v with the card: memory commands go to the Raspberry Pi model, results are what its link thread sees."""
    text = open(os.path.join(SIM, "cosim.v")).read()
    a = text.index('        "P":'), text.index('        "I": begin')
    text = text[:a[0]] + """        "P": {`CPU.mem[b[19:0] | 20'd1], `CPU.mem[b[19:0]]} = d[15:0];
        "G": begin repeat (200) if (`CPU.fpga.reg_ok && (`CPU.attn || `CPU.status[0])) #100; #2000 r = `CPU.mem[b[19:0]]; end
""" + text[a[1]:]
    for old, new in (("    `CPU.nmi_seen = 0;\n    forever begin",
                      "    if ($value$plusargs(\"ram=%d\", f)) begin `CPU.setting(16'h1003); `CPU.setting(16'h2000 + f); end\n"
                      "    `CPU.nmi_seen = 0; `CPU.may_sleep = 1;\n    forever begin"),
                     ("`CPU.tw, `CPU.p18, `CPU.nmi_seen", "`CPU.tw, `CPU.pi_intr, `CPU.nmi_seen")):
        assert old in text
        text = text.replace(old, new)
    open(os.path.join(folder, "selftest.v"), "w").write(text)
    board = os.path.join(folder, "board.v")
    subprocess.run([sys.executable, "gen_verilog.py", "jumpers_K2771.10.txt"], stdout=open(board, "w"), stderr=subprocess.DEVNULL, check=True)
    subprocess.run("iverilog -g2012 -I . -DBP=cosim.bp -s cosim -s x1_side -o %s/cosim.vvp config.vh models_ttl.v models_lsi.v %s/*.v %s/socket.v %s backplane.v "
                   "%s/selftest.v %s/x1_side.v 2>/dev/null" % (folder, os.path.join(HERE, "../rtl"), HERE, board, folder, HERE), shell=True, check=True)


if __name__ == "__main__":
    cards = []

    class Recorded(Card):
        def __init__(self, *a):
            super().__init__(*a)
            cards.append(self)

    cosim.Board, cosim.build = Recorded, build
    sys.argv[1:1] = ["--terminal", "kgs", "--ops", "3"]
    cosim.main()
    b = cards[0]
    print("%d words of the EPROMs read through the socket; %d bytes of the disk controller through the FPGA, %d wrong" % (b.checked, b.kes_bytes, b.kes_wrong))
