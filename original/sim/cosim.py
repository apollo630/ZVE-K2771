#!/usr/bin/env python3
"""Runs the original A7100 monitor ROM on the simulated board, in an A7100 as the manual describes it.

Unicorn executes the 8086 instructions; code fetches, memory and I/O accesses, interrupts, HALT and NMI are bus
cycles of the board simulation (cosim.v). The instruction bytes and data the CPU works with are what the board
returns, so a wiring error shows up as wrong program flow. The disk controller is a real second bus master.
The other cards (keyboard, terminal, disk controller) are in peripherals.py.

Default set-up = figure 2.6-1 of the manual: ZPS (128 KB dual-port memory), 2 OPS cards (256 KB each), terminal card,
serial keyboard, KES with four drives; the operator presses "C".

To keep the run time short, a word that was fetched or read through the board --repeat times without a change
is taken from a copy afterwards, and of the memory above 16 KB only every 32nd word is used. Long delay loops are cut
unless something is measured with them. While a parity test runs, every access uses the board; I/O always does.

Needs: iverilog, pip install unicorn. Usage: cosim.py [--progress] [--trace] [--fault NAME] [--ops N] [--no-zps] ...
"""
import argparse
import array
import collections
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time

from unicorn import Uc, UcError, UC_ARCH_X86, UC_MODE_16, UC_HOOK_CODE, UC_HOOK_MEM_READ, UC_HOOK_MEM_WRITE, UC_HOOK_INSN
from unicorn.x86_const import (UC_X86_INS_IN, UC_X86_INS_OUT, UC_X86_REG_CS, UC_X86_REG_IP, UC_X86_REG_SP,
                               UC_X86_REG_SS, UC_X86_REG_CX, UC_X86_REG_CL, UC_X86_REG_EFLAGS)

from peripherals import Kes, Keyboard, Terminal, text

HERE = os.path.dirname(os.path.abspath(__file__))
IOR, IOW, FETCH, MEMR, MEMW = 1, 2, 4, 5, 6
CLK_MS = 3 * 2 * 33.908e-6                        # one CPU clock in ms (14.7456 MHz / 3)


class Board:
    """The simulated board behind two named pipes."""

    def __init__(self, plusargs, folder):
        cmd, rsp = os.path.join(folder, "cmd"), os.path.join(folder, "rsp")
        os.mkfifo(cmd)
        os.mkfifo(rsp)
        self.proc = subprocess.Popen(["vvp", "-n", os.path.join(folder, "cosim.vvp"), "+pipes=" + folder] + plusargs, cwd=HERE,
                                     stdout=open(os.path.join(folder, "cosim.log"), "w"))
        self.tx = open(cmd, "w", buffering=1 << 16)
        self.rx = open(rsp)
        self.intr = self.nmi = False
        self.time = 0                             # simulated time in ns
        self.debt = 0                             # clocks to let pass before the next command
        self.cycles = collections.Counter()
        self.waits = collections.Counter()        # (part of the machine, wait states) -> bus cycles
        self.zps = "+zps" in plusargs
        self.serial = []                          # characters sent to the keyboard
        self.edges = []                           # High-Low edges on the same line (time)
        self.tone = []                            # new edges of the TONE signal
        self.tw = 0

    def poke(self, c, a, d):
        self.tx.write("%s 0 %x %x 0\n" % (c, a, d))

    def cmd(self, c, a=0, b=0, d=0):
        k, self.debt = self.debt, 0
        self.tx.write("%s %x %x %x %x\n" % (c, a, b, d, k))
        self.tx.flush()
        while True:
            f = self.rx.readline().split()
            if not f:
                raise EOFError("board simulation ended")
            if f[0] == "T":
                self.serial.append(int(f[1]))
            elif f[0] == "E":
                self.edges.append(int(f[1]))
            elif f[0] == "S":
                self.tone.append((int(f[2]), f[1]))
            elif f[0] == "V":
                return f[1:]
            else:
                r, self.tw, self.intr, nmi, self.time = f[1], int(f[2]), f[3] == "1", f[4] == "1", int(f[5])
                self.nmi |= nmi
                return r

    def cycle(self, st, a, bhe_n, d=0):
        self.cycles[st] += 1
        r = self.cmd("C", st, a | bhe_n << 31, d)
        self.waits[self.part(st, a), self.tw] += 1
        if st in (IOR, FETCH, MEMR):
            return int(r, 16) if "x" not in r.lower() and "z" not in r.lower() else self.undefined(st, a, r)
        return 0

    def part(self, st, a):
        if st in (IOR, IOW):
            return "ports of the board" if 0xC0 <= a < 0xE0 else "ports on the system bus"
        return "EPROM" if a >= 0xF8000 else "ZPS" if self.zps and a < 0x20000 else "system bus memory"

    def wait_states(self):
        parts = sorted({p for p, _ in self.waits})
        return "; ".join("%s %s" % (p, ", ".join("%d (%.0f %%)" % (w, 100 * n / sum(m for (q, _), m in self.waits.items() if q == p))
                                                 for (q, w), n in sorted(self.waits.items()) if q == p)) for p in parts)

    def undefined(self, st, a, r):
        print("undefined data %s at %05X (status %d)" % (r, a, st))
        return 0xFFFF

    def read(self, st, a, size):
        if size == 1:
            r = self.cycle(st, a, 1 - (a & 1))
            return r >> 8 if a & 1 else r & 0xFF
        if a & 1:
            return self.cycle(st, a, 0) >> 8 | (self.cycle(st, (a + 1) & 0xFFFFF, 1) & 0xFF) << 8
        return self.cycle(st, a, 0)

    def write(self, st, a, size, v):
        if size == 1:
            self.cycle(st, a, 1 - (a & 1), (v & 0xFF) * 0x101)
        elif a & 1:
            w = (v & 0xFF) << 8 | v >> 8
            self.cycle(st, a, 0, w)
            self.cycle(st, (a + 1) & 0xFFFFF, 1, w)
        else:
            self.cycle(st, a, 0, v)

    def master2(self, we, a, word, d=0):
        """One system bus cycle of the disk controller, with bus arbitration."""
        self.cycles["dma"] += 1
        return int(self.cmd("M", we | word << 1, a, d), 16)


class Machine:
    ROM = 0xF8000
    # Delays that are measured with the PIT or run beside it (GENERAL test, fatal error display): always in full length
    MEASURE = {0xFB964, 0xFCA6E, 0xFCABA, 0xFCB06, 0xFB4D7, 0xFB52D, 0xFB591}
    # The self test compares the speed of the memory at 10000 and 20000 (53 ms each): the two reads use the board every
    # time; the rest of a pass is counted with 95 clocks.
    SPEED_LOOPS = {0xFC3CA, 0xFC3CE, 0xFC3F4, 0xFC3F8}

    def __init__(self, args, plusargs, folder):
        self.args = args
        self.zps_ctl = 0x400 if args.zps else None         # address of the control byte of the ZPS
        self.ram_top = min(self.ROM, (0x20000 if args.zps else 0) + args.ops * 0x40000)   # the EPROM hides the RAM behind it
        self.stuck = int(STUCK.get(args.fault, "0"), 16)
        self.b = Board(plusargs, folder)
        self.uc = uc = Uc(UC_ARCH_X86, UC_MODE_16)
        uc.mem_map(0, 0x200000)
        # state of every memory word (index: address >> 1)
        self.reads = array.array("I", bytes(4 << 20))      # reads through the board since the last change
        self.writes = array.array("I", bytes(4 << 20))
        self.stale = bytearray(1 << 20)                    # 1 = the copy is newer than the memory of the board
        self.dma = bytearray(1 << 20)                      # 1 = written by the disk controller, not yet read by the CPU
        self.valid = bytearray(1 << 20)                    # 1 = the program has written this word
        self.fetch_errors = self.data_errors = 0
        self.insns = 0
        self.est = 0.0                                     # estimated clocks of a real CPU, delays in full length
        self.est_offset = 0.0
        self.io_log = collections.deque(maxlen=4)
        self.inverted = set()                              # memory cards that work with inverted parity at the moment
        self.inhibit = 0
        self.delay = collections.Counter()
        self.live_until = 0                                # until this time delays are not cut (serial line active)
        self.halted = False
        self.far_return = None
        self.halts = []                                    # (start, end) of HALT states, estimated time in ms
        self.beeps = []                                    # [start, end, number of pulses]
        self.quiet = 0                                     # instructions since the last character on the screen
        self.t_print = time.time()
        self.irq = 0
        self.terminal = Terminal(self, args.terminal, args.terminal_error, args.fault)
        self.keyboard = Keyboard(self, args.keyboard, args.key)
        self.kes = Kes(self, args.drives) if args.kes else None
        self.last = collections.deque(maxlen=40)
        uc.hook_add(UC_HOOK_CODE, self.on_code)
        uc.hook_add(UC_HOOK_MEM_READ, self.on_read)
        uc.hook_add(UC_HOOK_MEM_WRITE, self.on_write)
        uc.hook_add(UC_HOOK_INSN, self.on_in, None, 1, 0, UC_X86_INS_IN)
        uc.hook_add(UC_HOOK_INSN, self.on_out, None, 1, 0, UC_X86_INS_OUT)

    @property
    def ms(self):
        """Estimated time since reset on a real machine."""
        return self.est * CLK_MS

    # ---- memory
    def copy(self, a, n=2):
        return bytes(self.uc.mem_read(a, n))

    def flush(self, w):
        """Brings a word that was only written to the copy into the memory of the board."""
        if self.stale[w >> 1]:
            self.stale[w >> 1] = 0
            self.b.poke("P", w, int.from_bytes(self.copy(w), "little"))

    def on_board(self, w):
        """Large memory tests: above 16 KB only every 32nd word (scattered) and a bad cell use the board."""
        return w < 0x4000 or self.ram_top <= w < self.ROM or w == self.stuck or ((w >> 1) * 40503 >> 7) % 32 == 0

    def refresh(self, a):
        """Code fetch of the word at a (even)."""
        if self.reads[a >> 1] >= self.args.repeat:
            return
        self.reads[a >> 1] += 1
        self.flush(a)
        w = self.b.cycle(FETCH, a & 0xFFFFF, 0).to_bytes(2, "little")
        if w != self.copy(a):
            self.fetch_errors += 1
            if self.fetch_errors < 20:
                print("fetch at %05X: board %s, expected %s" % (a, w.hex(), self.copy(a).hex()))
            self.uc.mem_write(a, w)

    def on_read(self, uc, access, addr, size, value, _):
        a, end = addr, addr + size
        while a < end:
            n = 1 if (a & 1 or a + 1 >= end) else 2
            w = a & ~1
            i = w >> 1
            missing = self.ram_top <= w < self.ROM
            if (missing or self.inverted or self.dma[i]
                    or (self.reads[i] < self.args.repeat and (self.on_board(w) or w in (0x10000, 0x20000)))):
                self.reads[i] += 1
                self.flush(w)
                if n == 2:
                    self.dma[i] = 0
                v = self.b.read(MEMR, a & 0xFFFFF, n).to_bytes(n, "little")
                if v != self.copy(a, n):
                    if self.valid[i] and not missing and self.args.fault is None:
                        self.data_errors += 1
                        if self.data_errors < 20:
                            print("read at %05X: board %s, expected %s" % (a, v.hex(), self.copy(a, n).hex()))
                    uc.mem_write(a, v)
            a += n

    def on_write(self, uc, access, addr, size, value, _):
        value &= (1 << 8 * size) - 1
        a, end = addr, addr + size
        while a < end:
            n = 1 if (a & 1 or a + 1 >= end) else 2
            w = a & ~1
            i = w >> 1
            v = value >> 8 * (a - addr) & (0xFFFF if n == 2 else 0xFF)
            self.writes[i] += 1
            count = self.writes[i]
            if w >= self.ram_top or w == self.zps_ctl or self.inverted or (self.on_board(w) and (count <= 4 * self.args.repeat or count % 64 == 0)):
                if n == 1:
                    self.flush(w)
                self.b.write(MEMW, a & 0xFFFFF, n, v)
                if n == 2:
                    self.stale[i] = 0
                if count <= 2 * self.args.repeat:
                    self.reads[i] = 0                      # new data: read it back through the board
            elif w < self.ram_top:
                self.stale[i] = 1
            if w < self.ram_top:
                self.valid[i] = 1
                if w == self.zps_ctl and not a & 1:
                    self.parity("ZPS", v & 1)
            a += n

    def parity(self, card, inverted):
        """Keeps track of the parity mode, so that a parity test sees every access."""
        (self.inverted.add if inverted else self.inverted.discard)(card)

    def dma_read(self, a, n):
        """The disk controller reads n bytes of memory over the system bus, byte by byte."""
        d = bytearray()
        while n:
            self.flush(a & ~1)
            d.append(self.b.master2(0, a, 0) & 0xFF)
            a, n = a + 1, n - 1
        return bytes(d)

    def dma_write(self, a, data):
        for n, v in enumerate(data):
            self.flush((a + n) & ~1)
            self.b.master2(1, a + n, 0, v)
            self.dma[(a + n) >> 1] = self.valid[(a + n) >> 1] = 1
        self.uc.mem_write(a, bytes(data))                  # what the CPU has to find: compared at the next read

    # ---- instructions
    def on_code(self, uc, addr, size, _):
        self.insns += 1
        self.quiet += 1
        self.est += 14                                     # rough average with code fetch
        self.b.debt += self.args.clk
        if self.terminal.due is not None:
            self.terminal.run()
        n = min(size, 8) if size < 0x100 else 6
        for a in range(addr & ~1, addr + n, 2):
            if self.reads[a >> 1] < self.args.repeat:
                self.refresh(a)
        self.last.append(addr)
        if addr == self.args.stop_at:
            self.stop("address %05X reached" % addr)
        op = uc.mem_read(addr, 1)[0]
        if addr in self.SPEED_LOOPS:
            self.b.debt += 48
            self.reads[0x8000] = self.reads[0x10000] = 0
        if op == 0xE2 and uc.mem_read(addr + 1, 1)[0] == 0xFE:    # "loop $": one step, time counted here
            t = uc.reg_read(UC_X86_REG_CX) * 20                   # 17 clocks + refetch with one wait state
            self.wait(addr, t)
            uc.reg_write(UC_X86_REG_CX, 1)
        elif op in (0xD2, 0xD3):                                  # the ROM uses "shr cl,cl" with CL=78h for delays
            self.wait(addr, 8 + 4 * uc.reg_read(UC_X86_REG_CL))
        elif op in (0xE4, 0xE5, 0xEC, 0xED):                      # polling loops: time of the instructions around IN
            self.wait(addr, 40)
        elif op == 0xF4:
            self.halted = True
        elif op in (0xCA, 0xCB):                                  # RETF: Unicorn 2.1 loses the new IP when reads are hooked
            self.far_return = 0 if op == 0xCB else int.from_bytes(self.copy(addr + 1), "little")
            uc.emu_stop()
        elif 0xD8 <= op <= 0xDF:                                  # no 8087 on the board: ESC does nothing
            uc.reg_write(UC_X86_REG_IP, (uc.reg_read(UC_X86_REG_IP) + size) & 0xFFFF)
        if self.insns >= self.limit or self.ms > self.args.seconds * 1000:
            self.stop("limit reached")
        elif self.quiet > 30_000 and self.terminal.at_prompt():
            self.stop("monitor waits for a command")
        elif (self.b.intr or self.b.nmi) and not self.inhibit:
            uc.emu_stop()
        self.inhibit = max(0, self.inhibit - 1)
        if self.args.progress and self.insns % 4096 == 0 and time.time() > self.t_print + 10:
            self.t_print = time.time()
            print("%9d %9.3f ms  at %05X, %d bus cycles, %.2f s of a real machine"
                  % (self.insns, self.b.time / 1e6, addr, sum(self.b.cycles.values()), self.ms / 1000), flush=True)

    def stop(self, reason):
        self.stopped = reason
        self.uc.emu_stop()

    def wait(self, addr, clocks):
        """Lets board time pass for a delay loop; long nested delays are not simulated in full."""
        self.est += clocks
        self.delay[addr] += clocks
        if self.delay[addr] < self.args.delay or addr in self.MEASURE or self.b.time < self.live_until:
            self.b.debt += clocks
            if self.b.debt > 2000:
                self.b.cmd("N")
                self.events()

    def events(self):
        """Work of the other cards between two bus cycles."""
        for t, level in self.b.tone:
            if level == "1":
                if not self.beeps or self.ms - self.beeps[-1][1] > 200:
                    self.beeps.append([self.ms, self.ms, 0])
                self.beeps[-1][1] = self.ms
                self.beeps[-1][2] += 1
        self.b.tone.clear()
        self.keyboard.run()
        if self.kes:
            self.kes.run()

    # ---- ports
    def on_in(self, uc, port, size, _):
        self.terminal.run()
        self.terminal.before_read(port)
        self.events()
        v = self.b.read(IOR, port, size)
        self.log("in ", port, v)
        return v

    def on_out(self, uc, port, size, value, _):
        value &= 0xFFFF if size == 2 else 0xFF
        self.b.write(IOW, port, size, value)
        self.log("out", port, value)
        self.events()
        if port in (0x00, 0x02, 0x40, 0x42):
            self.parity(port, not value & 1)
        elif port == 0x100 and self.kes:
            self.kes.wake_up(value & 0xFF)
        elif port in (0x200, 0x202):
            self.terminal.write(port, value & 0xFF)
        else:
            self.keyboard.port_written(port, value & 0xFF)

    def log(self, k, port, v):
        self.io_log.append((k, port, v))
        if self.args.trace and list(self.io_log)[-2:-1] != [(k, port, v)]:      # polling loops are shown once
            cs, ip = self.uc.reg_read(UC_X86_REG_CS), self.uc.reg_read(UC_X86_REG_IP)
            print("%9d %8.3f ms %04X:%04X %s %04X = %02X  (%d wait states)" % (self.insns, self.b.time / 1e6, cs, ip, k, port, v, self.b.tw))

    def int_line(self, n, active):
        """/INTn of the system bus."""
        new = self.irq | 1 << n if active else self.irq & ~(1 << n)
        if new != self.irq:
            self.irq = new
            self.b.cmd("L", 0, new)

    # ---- interrupts
    def interrupt(self, n):
        uc = self.uc
        fl, cs, ip = uc.reg_read(UC_X86_REG_EFLAGS) & 0xFFFF, uc.reg_read(UC_X86_REG_CS), uc.reg_read(UC_X86_REG_IP)
        ss, sp = uc.reg_read(UC_X86_REG_SS), uc.reg_read(UC_X86_REG_SP)
        new = []
        for a in (n * 4, n * 4 + 2):
            self.flush(a)
            new.append(self.b.read(MEMR, a, 2))
        for v in (fl, cs, ip):
            sp = (sp - 2) & 0xFFFF
            a = (ss << 4) + sp
            self.flush(a & ~1)
            self.b.write(MEMW, a & 0xFFFFF, 2, v)
            uc.mem_write(a, v.to_bytes(2, "little"))
        self.est += 61
        uc.reg_write(UC_X86_REG_SP, sp)
        uc.reg_write(UC_X86_REG_EFLAGS, fl & ~0x300)
        uc.reg_write(UC_X86_REG_CS, new[1])
        uc.reg_write(UC_X86_REG_IP, new[0])

    def retf(self, n):
        uc = self.uc
        sp = uc.reg_read(UC_X86_REG_SP)
        new = []
        for i in (0, 2):
            a = (uc.reg_read(UC_X86_REG_SS) << 4) + (sp + i & 0xFFFF)
            self.on_read(uc, None, a, 2, 0, None)
            new.append(int.from_bytes(self.copy(a), "little"))
        uc.reg_write(UC_X86_REG_SP, sp + 4 + n & 0xFFFF)
        uc.reg_write(UC_X86_REG_CS, new[1])
        uc.reg_write(UC_X86_REG_IP, new[0])

    def halt(self, iflag):
        """HLT: status code on the bus, then idle states until an interrupt comes."""
        t0, start = self.b.time, self.ms
        self.b.cmd("H")
        while not (self.b.nmi or (self.b.intr and iflag)) and self.b.time - t0 < 1e9:
            self.b.debt += 200
            self.b.cmd("N")
            self.events()
        if self.b.time - t0 >= 1e9:
            self.stop("HALT for ever")
        self.est += (self.b.time - t0) / 1e6 / CLK_MS
        self.halts.append((start, self.ms))

    def run(self):
        uc = self.uc
        uc.reg_write(UC_X86_REG_CS, 0xF000)
        uc.reg_write(UC_X86_REG_IP, 0xFFF0)
        # Unicorn translates ahead, so the EPROM contents must be there before: read all of it through the board
        for a in range(self.ROM, 0x100000, 2):
            uc.mem_write(a, self.b.cycle(FETCH, a, 0).to_bytes(2, "little"))
        self.b.cycles.clear()
        self.limit = self.args.insns
        self.stopped = None
        self.vectors = collections.Counter()
        while not self.stopped:
            pc = (uc.reg_read(UC_X86_REG_CS) << 4) + uc.reg_read(UC_X86_REG_IP)
            try:
                uc.emu_start(pc, 0x1FFFFF)
            except UcError as e:
                self.stop("instruction simulator: %s at %05X" % (e, pc))
            if self.far_return is not None:
                self.retf(self.far_return)
                self.far_return = None
            iflag = uc.reg_read(UC_X86_REG_EFLAGS) & 0x200
            if self.halted:
                self.halted = False
                self.halt(iflag)
            if self.b.nmi:
                self.b.nmi = False
                self.vectors["NMI"] += 1
                self.interrupt(2)
            elif self.b.intr and iflag:
                v = int(self.b.cmd("A"), 16)
                self.vectors[v] += 1
                self.interrupt(v)
            elif self.b.intr:
                self.inhibit = 200            # interrupts disabled: look again later


# ---- comparison with the manual

def expected_screen(args):
    """Screen of the self test for this set-up, after figure 2.6-1 and section 2.6 of the manual (without the monitor)."""
    kb = (128 if args.zps else 0) + 256 * args.ops
    key = "?" if args.key == "none" else args.key
    card = " ".join("?" if args.terminal_error >> i & 1 else "." for i in range(7, -1, -1))
    lines = ["USART/TIMER . . GO", "KEYBOARD . . . . . GO", "ABS or KGS/ABG %s %s" % (card, "NOGO <--------" if args.terminal_error else "GO"),
             "PIC . .*.%s. GO" % key]
    if args.key == "A":
        return lines + ["A C T ABORTED...AND EXIT TO MONITOR"]
    if kb > 896:                                                   # the EPROM ends the RAM at 992K, which no set of cards can have
        return lines + ["ROMCHECKSUM . GO", "RAM-TEST TOTAL MEMORY = 992K", "Bad RAM (SIZE,FREQUENCY) or bad CPU (FREQUENCY) !",
                        "A C T ABORTED...AND EXIT TO MONITOR"]
    lines += ["ROMCHECKSUM . GO", "RAM-TEST TOTAL MEMORY = %dK" % kb]
    base = 0
    if args.zps:
        lines.append("ZPS <= 128K . GO")
        base = 128
    lines += ["OPS <= %dK . . GO" % (base + 256 * (i + 1)) for i in range(args.ops)]
    # The ROM reads the first byte of every 16 KB before the word is written completely. The ZPS checks both bytes.
    lines += ["PARITY-TEST . . . . ? NOGO <--------" if args.cold and args.zps else "PARITY-TEST . . . . . GO"]
    lines += ["ZPS . . GO"] * args.zps
    lines += ["OPS PER %s . . GO" % p for p in ("00", "02", "40")[:args.ops]]
    lines += ["GENERAL . . . . . . . . . GO", "STORAGE-DEVICES"]
    if args.kes:
        lines.append("KES . . . . . . . GO")
        lines += [":F%d: . %s" % (i, "NOT READY" if d == "none" else "GO") for i, d in enumerate(args.drives.split(","))]
    return lines


def compare(args, screen):
    screen = re.sub(r"<1B>\[[0-9;?]*[a-z]", "", screen)           # control sequences of the terminal
    got = [l.replace(" ", "") for l in screen.split("\n")]
    bad = 0
    for want in expected_screen(args):
        if want.replace(" ", "") not in got:
            bad += 1
            name = want.split(" .")[0].split(" ?")[0].replace(" ", "")
            near = [" ".join(l.split()) for l in screen.split("\n") if l.replace(" ", "").startswith(name)]
            print("  manual: %-50s board: %s" % (want, near[0] if near else "(missing)"))
    print("screen compared with the manual (figure 2.6-1): %s" % ("%d lines differ" % bad if bad else "all lines agree"))


# Section 2.7.2 of the manual: programming of the peripheral chips after ACT and monitor
CHIP_STATE = [("USART mode", "ce"), ("USART command", "17"), ("PPI control", "94"), ("PIT counter 0", "30"), ("PIT counter 1", "70"),
              ("PIT counter 2", "b6"), ("PIT count 2 (baud rate)", "0008"), ("PIC ICW1", "17"), ("PIC ICW2", "20"),
              ("PIC ICW4", "1d"), ("PIC mask", "fd")]


def compare_chips(m):
    got = m.b.cmd("V")
    diff = ["%s = %s, manual %s" % (n, g.upper(), w.upper()) for (n, w), g in zip(CHIP_STATE, got) if g.lower() != w]
    print("chip registers compared with section 2.7.2 of the manual: %s" % ("; ".join(diff) if diff else "all agree"))
    types = [i for i in range(256) if int.from_bytes(m.copy(4 * i + 2), "little") >= 0xF800]
    print("interrupt types that point to monitor routines: %s" % " ".join("%02X" % i for i in types))


STUCK = {"cell-401": "00401", "low-memory": "00800", "ram": "30800", "ram-top": "E8800"}      # memory cells with a stuck bit
FAULTS = {
    "no-memory": "no memory card at all (manual 2.6.5, error 1)",
    "cell-401": "memory cell 00401 has a stuck bit (error 1)",
    "low-memory": "memory cell 00800 has a stuck bit (error 2)",
    "crystal": "CPU crystal 12 MHz instead of 14.7456 MHz (error 3)",
    "abs-ibf": "terminal card always busy: IBF error (error 4, one series of beeps)",
    "abs-data": "terminal card returns wrong data (error 4, two series)",
    "abs-both": "both errors of the terminal card (error 4, three series)",
    "ram": "memory cell 30800 has a stuck bit",
    "ram-top": "memory cell E8800 has a stuck bit (needs --ops 4)",
}


def main():
    ap = argparse.ArgumentParser(formatter_class=argparse.RawDescriptionHelpFormatter,
                                 epilog="faults:\n" + "\n".join("  %-11s %s" % f for f in FAULTS.items()))
    ap.add_argument("--ops", type=int, default=2, choices=range(5),
                    help="number of 256 KB memory cards on the system bus; 4 = RAM up to FFFFF, which the A7100 does not allow")
    ap.add_argument("--no-zps", dest="zps", action="store_false", help="without dual-port memory, always so with --terminal kgs")
    ap.add_argument("--no-kes", dest="kes", action="store_false", help="without disk controller")
    ap.add_argument("--drives", default="zero,zero,zero,zero", help="F0..F3: zero = diskette with empty sectors, none, or an image file")
    ap.add_argument("--keyboard", default="k7637", choices=("k7637", "k7672"), help="dialogue of the keyboard, see peripherals.py")
    ap.add_argument("--key", default="C", help="key pressed during the PIC test: a character, none, or break (after the long tone)")
    ap.add_argument("--terminal", default="abs", choices=("abs", "kgs"), help="terminal card: alphanumeric or graphics")
    ap.add_argument("--terminal-error", type=lambda x: int(x, 16), default=0, help="error byte (hex) the terminal card reports")
    ap.add_argument("--cold", action="store_true", help="after power-on: random parity bits (default: right parity, as after a reset)")
    ap.add_argument("--k7672-wiring", action="store_true",
                    help="interrupt wiring for the flat keyboard K7672: receiver OR transmitter at IR6 (manual, table 1.4.5.-1)")
    ap.add_argument("--fault", choices=FAULTS)
    ap.add_argument("--rom", help="other EPROM images: path without the ending 259.rom ... 262.rom, seen from this folder")
    ap.add_argument("--insns", type=int, default=200_000_000)
    ap.add_argument("--seconds", type=float, default=60, help="end of the run in seconds of a real machine")
    ap.add_argument("--clk", type=int, default=0, help="CPU clocks per instruction between bus cycles")
    ap.add_argument("--delay", type=int, default=20_000, help="CPU clocks simulated per delay loop, the rest is skipped")
    ap.add_argument("--repeat", type=int, default=1)
    ap.add_argument("--stop-at", type=lambda x: int(x, 16), help="stop at this physical address (hex)")
    ap.add_argument("--progress", action="store_true", help="print screen lines as they come")
    ap.add_argument("--trace", action="store_true", help="print all port accesses")
    args = ap.parse_args()
    if args.terminal == "kgs":
        args.zps = False                          # slots 6 and 7 hold KGS and ABG (edv-aspekte 1/1987, tables 6 and 7)
    if args.fault == "no-memory":
        args.ops, args.zps = 0, False
    os.chdir(HERE)
    os.makedirs("build", exist_ok=True)
    folder = tempfile.mkdtemp(prefix="cosim_", dir="build")          # several runs can work at the same time
    try:
        run(args, folder)
    finally:
        shutil.rmtree(folder, ignore_errors=True)


def build(args, folder):
    """Compiles the board simulation in this folder."""
    board = os.path.join(folder, "board.v")
    jumpers = "jumpers_K2771.10.txt"
    if args.k7672_wiring:
        wires = open(jumpers).read()
        assert "X814 X830 " in wires
        jumpers = os.path.join(folder, "jumpers.txt")
        open(jumpers, "w").write(wires.replace("X814 X830 ", "X830 X817\nX840 X833\nX801 X814 "))
    subprocess.run([sys.executable, "gen_verilog.py", jumpers], stdout=open(board, "w"), stderr=subprocess.DEVNULL, check=True)
    rom = "'-DROMDIR=\"%s\"'" % args.rom if args.rom else ""
    subprocess.run("iverilog -g2012 %s -I . -s cosim -o %s/cosim.vvp config.vh models_ttl.v models_lsi.v cpu_bfm.v %s backplane.v cosim.v"
                   % (rom, folder, board), shell=True, check=True)


def run(args, folder):
    build(args, folder)
    plusargs = ["+ops=%d" % args.ops] + ["+zps"] * args.zps + ["+kes"] * args.kes + ["+cold"] * args.cold
    if args.fault in STUCK:
        plusargs.append("+stuck=" + STUCK[args.fault])
    elif args.fault == "crystal":
        plusargs.append("+xtal_cpu=41667")
    m = Machine(args, plusargs, folder)
    try:
        m.run()
    except (EOFError, KeyboardInterrupt, BrokenPipeError) as e:
        m.stopped = repr(e)
    print("stopped: %s" % m.stopped)
    print("words that came back wrong from the board: %d of the code, %d of the data" % (m.fetch_errors, m.data_errors))
    print("%d instructions, %.1f ms board time, about %.1f s on a real machine" % (m.insns, m.b.time / 1e6, m.ms / 1000))
    print("bus cycles: %d fetch, %d read, %d write, %d in, %d out, %d of the disk controller; interrupts %s"
          % tuple([m.b.cycles[i] for i in (FETCH, MEMR, MEMW, IOR, IOW, "dma")] + [dict(m.vectors)]))
    print("wait states (share of the bus cycles): " + m.b.wait_states())
    print("last instructions:", " ".join("%05X" % a for a in list(m.last)[-12:]))
    if m.terminal.screen:
        print("---- screen (port 0202)\n" + text(m.terminal.screen))
    print("---- keyboard line, sent by the board\n" + text(m.b.serial))
    print("---- TONE pulses (start and end in s, number)")
    print("\n".join("%9.3f %9.3f %6d" % (a / 1000, b / 1000, n) for a, b, n in m.beeps[:20]))
    if m.halts:
        print("---- HALT states (start in s, length in ms)")
        print("\n".join("%9.3f %8.1f" % (a / 1000, b - a) for a, b in m.halts[:40]))
    print("----")
    if m.terminal.at_prompt():
        if args.fault is None:
            compare(args, text(m.terminal.screen))
        compare_chips(m)
    m.b.proc.terminate()


if __name__ == "__main__":
    main()
