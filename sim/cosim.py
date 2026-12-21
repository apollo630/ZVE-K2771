#!/usr/bin/env python3
"""Runs the original A7100 monitor ROM on the simulated board.

Unicorn executes the 8086 instructions; code fetches, memory and I/O accesses, interrupts and NMI are bus
cycles of the board simulation (cosim.v). The instruction bytes and data the CPU works with are what the board
returns, so a wiring error shows up as wrong program flow.
To keep the run time short, a word that was fetched or read through the board --repeat times without a change
is taken from a copy afterwards, and of the memory above 16 KB only every 32nd word is used; I/O always goes through the board.

Needs: iverilog, pip install unicorn. Usage: cosim.py [--progress] [--trace] [--stop-at ADDRESS]
"""
import argparse
import collections
import os
import subprocess
import sys
import time

from unicorn import Uc, UcError, UC_ARCH_X86, UC_MODE_16, UC_HOOK_CODE, UC_HOOK_MEM_READ, UC_HOOK_MEM_WRITE, UC_HOOK_INSN
from unicorn.x86_const import (UC_X86_INS_IN, UC_X86_INS_OUT, UC_X86_REG_CS, UC_X86_REG_IP, UC_X86_REG_SP,
                               UC_X86_REG_SS, UC_X86_REG_CX, UC_X86_REG_CL, UC_X86_REG_EFLAGS)

HERE = os.path.dirname(os.path.abspath(__file__))
IOR, IOW, FETCH, MEMR, MEMW = 1, 2, 4, 5, 6


class Board:
    def __init__(self, zps=False):
        for n in ("cmd", "rsp"):
            p = os.path.join(HERE, "build", n)
            if os.path.exists(p):
                os.remove(p)
            os.mkfifo(p)
        self.proc = subprocess.Popen(["vvp", "-n", "build/cosim.vvp", "+ops"] + (["+zps"] if zps else []), cwd=HERE,
                                     stdout=open(os.path.join(HERE, "build", "cosim.log"), "w"))
        self.tx = open(os.path.join(HERE, "build", "cmd"), "w", buffering=1 << 16)
        self.rx = open(os.path.join(HERE, "build", "rsp"))
        self.intr = self.nmi = False
        self.time = 0
        self.debt = 0
        self.cycles = collections.Counter()
        self.serial = []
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
                continue
            r, self.tw, self.intr, nmi, self.time = f[1], int(f[2]), f[3] == "1", f[4] == "1", int(f[5])
            self.nmi |= nmi
            return r

    def cycle(self, st, a, bhe_n, d=0):
        self.cycles[st] += 1
        r = self.cmd("C", st, a | bhe_n << 31, d)
        if st in (IOR, FETCH, MEMR):
            return int(r, 16) if "x" not in r.lower() and "z" not in r.lower() else self.undefined(st, a, r)
        return 0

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


class Machine:
    RAM_TOP = 0x40000

    def __init__(self, args):
        self.args = args
        self.b = Board()
        self.uc = uc = Uc(UC_ARCH_X86, UC_MODE_16)
        uc.mem_map(0, 0x200000)
        self.seen = collections.Counter()
        self.insns = self.mismatch = 0
        self.io_log = collections.deque(maxlen=4)
        self.screen = []
        self.abs_out, self.abs_mode, self.abs_last = collections.deque([0]), "test", 0
        self.abs_irq = False
        self.kbd_in, self.kbd_out, self.kbd_seen, self.kbd_next = b"", bytearray(), 0, 0
        self.inhibit = 0
        self.delay = collections.Counter()
        self.halted = False
        self.t_print = time.time()
        uc.hook_add(UC_HOOK_CODE, self.on_code)
        uc.hook_add(UC_HOOK_MEM_READ, self.on_read)
        uc.hook_add(UC_HOOK_MEM_WRITE, self.on_write)
        uc.hook_add(UC_HOOK_INSN, self.on_in, None, 1, 0, UC_X86_INS_IN)
        uc.hook_add(UC_HOOK_INSN, self.on_out, None, 1, 0, UC_X86_INS_OUT)
        self.last = collections.deque(maxlen=40)

    # ---- memory
    # The self test compares the speed of the memory at 10000 and 20000 (loops at FC3CA and FC3F4, 53 ms each): here the
    # two reads use the board every time; the rest of a pass is counted with 95 clocks.
    SPEED_LOOPS = {0xFC3CA, 0xFC3CE, 0xFC3F4, 0xFC3F8}

    def refresh(self, a, st):
        """Brings the word at a (even) from the board into the memory of the instruction simulator."""
        if self.seen[a] >= self.args.repeat:
            return
        self.seen[a] += 1
        w = self.b.cycle(st, a & 0xFFFFF, 0).to_bytes(2, "little")
        if w != bytes(self.uc.mem_read(a, 2)):
            self.mismatch += 1
            if self.mismatch < 20:
                print("fetch at %05X: board %s, expected %s" % (a, w.hex(), bytes(self.uc.mem_read(a, 2)).hex()))
            self.uc.mem_write(a, w)

    def on_code(self, uc, addr, size, _):
        self.insns += 1
        self.b.debt += self.args.clk
        n = min(size, 8) if size < 0x100 else 6
        for a in range(addr & ~1, addr + n, 2):
            self.refresh(a, FETCH)
        self.last.append(addr)
        if addr == self.args.stop_at:
            print("stop at %05X" % addr)
            self.args.insns = 0
            uc.emu_stop()
        op = uc.mem_read(addr, 1)[0]
        if addr in self.SPEED_LOOPS:
            self.b.debt += 48
            self.seen[0x10000] = self.seen[0x20000] = 0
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
        elif 0xD8 <= op <= 0xDF:                                  # no 8087 on the board: ESC does nothing
            uc.reg_write(UC_X86_REG_IP, (uc.reg_read(UC_X86_REG_IP) + size) & 0xFFFF)
        if self.insns >= self.limit:
            uc.emu_stop()
        elif (self.b.intr or self.b.nmi) and not self.inhibit:
            uc.emu_stop()
        self.inhibit = max(0, self.inhibit - 1)
        if self.args.progress and self.insns % 4096 == 0 and time.time() > self.t_print + 10:
            self.t_print = time.time()
            print("%9d %9.3f ms  at %05X, %d bus cycles" % (self.insns, self.b.time / 1e6, addr, sum(self.b.cycles.values())), flush=True)

    MEASURE = {0xFCA6E, 0xFCABA, 0xFCB06}         # delays that the self test measures with the PIT, always in full length

    def wait(self, addr, clocks):
        """Lets board time pass for a delay loop; long nested delays are not simulated in full."""
        self.delay[addr] += clocks
        if self.delay[addr] < self.args.delay or addr in self.MEASURE:
            self.b.debt += clocks
            if self.b.debt > 2000:
                self.b.cmd("N")
                self.keyboard()

    # ---- keyboard with serial interface (9600 Bd): answers as the self test expects them
    def keyboard(self):
        while self.b.serial[self.kbd_seen:]:
            self.kbd_in += bytes([self.b.serial[self.kbd_seen]])
            self.kbd_seen += 1
            if self.kbd_in.endswith(b"\x1bc"):                    # reset
                self.kbd_out += b"\x11"
            elif self.kbd_in.endswith(b"\x1b[5n"):                # status report
                self.kbd_out += b"\x1b[0n"
        if self.kbd_out and self.b.time > self.kbd_next:
            self.b.cmd("K", 0, self.kbd_out.pop(0))
            self.kbd_next = self.b.time + 1_500_000               # one character takes 1.04 ms

    def on_board(self, a):
        """Large memory tests: above 16 KB only every 32nd word (scattered) uses the board."""
        return a < 0x4000 or a >= self.RAM_TOP or ((a >> 1) * 40503 >> 7) % 32 == 0

    def on_read(self, uc, access, addr, size, value, _):
        a, end = addr, addr + size
        while a < end:
            n = 1 if (a & 1 or a + 1 >= end) else 2
            w = a & ~1
            if self.RAM_TOP <= w < 0xF8000 or (self.seen[w] < self.args.repeat and (self.on_board(w) or w in (0x10000, 0x20000))):
                self.seen[w] += 1
                uc.mem_write(a, self.b.read(MEMR, a & 0xFFFFF, n).to_bytes(n, "little"))
            a += n

    def on_write(self, uc, access, addr, size, value, _):
        value &= (1 << 8 * size) - 1
        key = ("w", addr & ~1)
        self.seen[key] += 1
        if self.on_board(addr & ~1) and (self.seen[key] <= 4 * self.args.repeat or self.seen[key] % 64 == 0):
            for i in range(0, size, 2):
                n = min(2, size - i)
                self.b.write(MEMW, (addr + i) & 0xFFFFF, n, value >> 8 * i & (0xFFFF if n == 2 else 0xFF))
            if self.seen[key] <= 2 * self.args.repeat:
                for x in range(addr & ~1, addr + size, 2):
                    self.seen[x] = 0                      # new data: read it back through the board
        else:
            for i in range(size):
                if addr + i < self.RAM_TOP:
                    self.b.poke("P", addr + i, value >> 8 * i & 0xFF)

    # ---- ports
    def on_in(self, uc, port, size, _):
        self.device_before_read(port)
        self.keyboard()
        v = self.b.read(IOR, port, size)
        self.log("in ", port, v)
        return v

    def on_out(self, uc, port, size, value, _):
        self.b.write(IOW, port, size, value & (0xFFFF if size == 2 else 0xFF))
        if port == 0xC2 and value & 0xFF == 0xBF:                 # self test waits for a key interrupt: press one
            self.kbd_out += b"5"
        self.log("out", port, value)
        self.device_after_write(port, value & 0xFF)

    def log(self, k, port, v):
        self.io_log.append((k, port, v))
        if self.args.trace and list(self.io_log)[-2:-1] != [(k, port, v)]:      # polling loops are shown once
            cs, ip = self.uc.reg_read(UC_X86_REG_CS), self.uc.reg_read(UC_X86_REG_IP)
            print("%9d %8.3f ms %04X:%04X %s %04X = %02X  (%d wait states)" % (self.insns, self.b.time / 1e6, cs, ip, k, port, v, self.b.tw))

    # ---- terminal interface ABS on the system bus: 0200 status (bit 0 = data for the CPU, bit 1 = busy), 0202 data.
    # The self test expects: a byte at power-on, AA -> 55, 55 -> status bits 2 and 7, FF to 0200 -> result 00.
    def device_before_read(self, port):
        if port == 0x200:
            self.b.poke("I", 0, (1 if self.abs_out else 0) | (0x84 if self.abs_mode == "55" else 4 if self.abs_irq else 0))
        elif port == 0x202:
            if self.abs_out:
                self.abs_last = self.abs_out.popleft()
            self.b.poke("I", 2, self.abs_last)

    def device_after_write(self, port, v):
        if port == 0 and v == 0:                                  # memory test with wrong parity: read again through the board
            self.seen[0x20000] = 0
        if port == 0x200:
            if v == 0xFF:
                self.abs_out.append(0)
            self.abs_mode, self.abs_irq = "on", False
            self.b.cmd("L", 0, 0)
        elif port == 0x202:
            if self.abs_mode == "test" and v == 0xAA:
                self.abs_out.append(0x55)
            elif self.abs_mode == "test" and v == 0x55:
                self.abs_mode = "55"
            else:
                self.screen.append(v)
                self.abs_irq = True                               # character taken: /INT7 until 0200 is written
                self.b.cmd("L", 0, 0x80)
                if v == 10 and self.args.progress:
                    line = text(self.screen).split("\n")[-2]
                    print("%9d %9.3f ms  screen: %s" % (self.insns, self.b.time / 1e6, line), flush=True)

    # ---- interrupts
    def interrupt(self, n):
        uc = self.uc
        fl, cs, ip = uc.reg_read(UC_X86_REG_EFLAGS) & 0xFFFF, uc.reg_read(UC_X86_REG_CS), uc.reg_read(UC_X86_REG_IP)
        ss, sp = uc.reg_read(UC_X86_REG_SS), uc.reg_read(UC_X86_REG_SP)
        new = [self.b.read(MEMR, n * 4 + i, 2) for i in (0, 2)]
        for v in (fl, cs, ip):
            sp = (sp - 2) & 0xFFFF
            a = (ss << 4) + sp
            self.b.write(MEMW, a & 0xFFFFF, 2, v)
            uc.mem_write(a, v.to_bytes(2, "little"))
        uc.reg_write(UC_X86_REG_SP, sp)
        uc.reg_write(UC_X86_REG_EFLAGS, fl & ~0x300)
        uc.reg_write(UC_X86_REG_CS, new[1])
        uc.reg_write(UC_X86_REG_IP, new[0])

    def run(self):
        uc = self.uc
        uc.reg_write(UC_X86_REG_CS, 0xF000)
        uc.reg_write(UC_X86_REG_IP, 0xFFF0)
        # Unicorn translates ahead, so the EPROM contents must be there before: read all of it through the board
        for a in range(0xF8000, 0x100000, 2):
            uc.mem_write(a, self.b.cycle(FETCH, a, 0).to_bytes(2, "little"))
        self.b.cycles.clear()
        self.limit = 0
        self.vectors = collections.Counter()
        while self.insns < self.args.insns:
            self.limit = self.args.insns
            pc = (uc.reg_read(UC_X86_REG_CS) << 4) + uc.reg_read(UC_X86_REG_IP)
            try:
                uc.emu_start(pc, 0x1FFFFF)
            except UcError as e:
                print("instruction simulator: %s at %05X" % (e, pc))
                break
            iflag = uc.reg_read(UC_X86_REG_EFLAGS) & 0x200
            if self.halted:                        # HLT: wait for an interrupt
                self.halted = False
                while not (self.b.nmi or (self.b.intr and iflag)) and self.b.time < self.args.ms * 1e6:
                    self.b.debt += 200
                    self.b.cmd("N")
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
            if self.b.time > self.args.ms * 1e6:
                break


def text(l):
    return "".join(chr(c & 0x7F) if 32 <= (c & 0x7F) < 127 or c in (10, 13) else "<%02X>" % c for c in l).replace("\r", "")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--insns", type=int, default=50_000_000)
    ap.add_argument("--ms", type=float, default=20_000)
    ap.add_argument("--clk", type=int, default=0, help="CPU clocks per instruction between bus cycles")
    ap.add_argument("--delay", type=int, default=200_000, help="CPU clocks simulated per delay loop, the rest is skipped")
    ap.add_argument("--repeat", type=int, default=1)
    ap.add_argument("--stop-at", type=lambda x: int(x, 16), default=0xFCE2E,
                    help="stop at this physical address (hex); default: test of the storage devices, which are not simulated")
    ap.add_argument("--progress", action="store_true", help="print screen lines as they come")
    ap.add_argument("--trace", action="store_true")
    args = ap.parse_args()
    os.chdir(HERE)
    os.makedirs("build", exist_ok=True)
    subprocess.run([sys.executable, "gen_verilog.py"], stdout=open("build/board.v", "w"), stderr=subprocess.DEVNULL, check=True)
    subprocess.run("iverilog -g2012 -I . -s cosim -o build/cosim.vvp config.vh models_ttl.v models_lsi.v cpu_bfm.v "
                   "build/board.v backplane.v cosim.v", shell=True, check=True)
    m = Machine(args)
    try:
        m.run()
    except (EOFError, KeyboardInterrupt, BrokenPipeError) as e:
        print(e)
    print("fetch mismatches: %d" % m.mismatch)
    print("%d instructions, %.1f ms board time, bus cycles: %d fetch, %d read, %d write, %d in, %d out, interrupts %s"
          % (m.insns, m.b.time / 1e6, m.b.cycles[FETCH], m.b.cycles[MEMR], m.b.cycles[MEMW], m.b.cycles[IOR], m.b.cycles[IOW], dict(m.vectors)))
    print("last instructions:", " ".join("%05X" % a for a in list(m.last)[-12:]))
    print("---- screen (port 0202)\n" + text(m.screen))
    print("---- serial line\n" + text(m.b.serial))
    m.b.proc.terminate()


if __name__ == "__main__":
    main()
