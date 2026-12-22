"""The cards and devices of an A7100 that the self test of the ROM talks to: terminal card, keyboard, disk controller.

Sources: manual of the A7100 (Betriebsdokumentation, volume 1, sections 2.6 and 2.7) and the manuals of the cards KES K5170,
ABS K7071 and KGS K7070. The keyboard follows what the ROM sends and expects, because its manual is not available.
"""
import os


def text(l):
    """Characters as readable text. Control sequences of the terminal (ESC [ ... letter) are shown as <1B>[..."""
    return "".join(chr(c & 0x7F) if 32 <= (c & 0x7F) < 127 or c in (10, 13) else "<%02X>" % c for c in l).replace("\r", "")


class Terminal:
    """Terminal card at I/O address 0200 (status) and 0202 (data): ABS K7071 (alphanumeric) or KGS K7070 (graphics).

    Registers (ABS manual, section 3.2.2.6; KGS manual, section 3.1.3): status bit 0 OBF, a byte for the CPU is waiting,
    cleared by reading it; bit 1 IBF, the card has not yet taken the last byte; bit 2 INT, set by the firmware when it has
    dealt with a byte or has sent one, connected to /INT7; bit 7 ERR, the last byte was not valid. Writing the status
    address clears INT and ERR.

    Start (KGS manual, section 3.2.2, "Kontaktaufnahme zur ZVE A 7100"): /INIT sets OBF and IBF although no byte is there.
    Both sides check that and read the empty registers. Then the CPU sends AA and gets 55, sends 55 and gets INT and ERR,
    clears them and gets the error byte of the card: bits 0..3 = OBF, IBF, INT, ERR wrong, 4 = wrong data,
    5 = self test, 6 = EPROM, 7 = graphics memory (ABG)."""

    READY = {"abs": 1000, "kgs": 9000}                     # ms for the self test of the card: KGS manual; ABS assumed
    PROCESSING = 0.02                                      # ms for one character (assumed)

    def __init__(self, machine, kind, error_byte, fault):
        self.m, self.error_byte, self.fault = machine, error_byte, fault
        self.screen = []
        self.out = [0xFF]                                  # OBF after /INIT, contents undefined
        self.last = 0xFF
        self.ibf, self.int, self.err = True, False, False
        self.step = "reset"
        self.input = None
        self.due = self.READY[kind]                        # time of the next action of the card, None = nothing to do

    def run(self):
        """Actions of the firmware of the card; called after every instruction while there is something to do."""
        if self.due is None or self.m.ms < self.due:
            return
        self.due = None
        if self.fault not in ("abs-ibf", "abs-both"):
            self.ibf = False
        v, self.input = self.input, None
        if self.step == "reset":
            self.step = "AA"
        elif self.step == "cleared":
            self.out.append(self.error_byte)
            self.step = "on"
        elif self.step == "AA" and v == 0xAA:
            self.out.append(0x54 if self.fault in ("abs-data", "abs-both") else 0x55)
            self.step = "55"
        elif self.step == "55" and v == 0x55:
            self.interrupt(True, True)
            self.step = "clear"
        elif v is not None:
            self.screen.append(v)
            self.m.quiet = 0
            self.interrupt(True, False)
            if v == 10 and self.m.args.progress:
                print("%9d %9.3f ms  screen: %s" % (self.m.insns, self.m.b.time / 1e6, text(self.screen).split("\n")[-2]), flush=True)

    def interrupt(self, on, err):
        self.int, self.err = on, err
        self.m.int_line(7, on)

    def before_read(self, port):
        if port == 0x200:
            self.m.b.poke("I", 0, len(self.out[:1]) | self.ibf << 1 | self.int << 2 | self.err << 7)
        elif port == 0x202:
            if self.out:
                self.last = self.out.pop(0)
            self.m.b.poke("I", 2, self.last)

    def write(self, port, v):
        if port == 0x200:
            self.interrupt(False, False)
            if self.step == "clear":
                self.step, self.due = "cleared", self.m.ms + self.PROCESSING
        else:
            if self.ibf:
                print("terminal card: byte %02X written while IBF = 1" % v)
            self.input, self.ibf, self.due = v, True, max(self.due or 0, self.m.ms + self.PROCESSING)

    def at_prompt(self):
        """The monitor has introduced itself."""
        return b"MONITOR  A 7100" in bytes(self.screen[-200:])


class Keyboard:
    """Serial keyboard, 9600 Bd. The operating manual names the K7637.9x and the flat K7672; the ROM knows two dialogues.

    K7672: answers ESC c (reset) with 11 at the end of its self test and ESC [ 5 n (status request) with ESC [ 0 n. It does not
    react to 00. Source: training material of the A7150, tables 1.5.5.1.3.-1 and -2.

    K7637.9x: has no serial receiver. It counts the High-Low edges of a command and acts when the count has not changed for
    1.3 ms (operating manual of the K7637). One edge = command 00 = reset, four edges = 52H = R. The ROM switches the test loop of the
    USART on and off just before the keyboard test. That interrupts the current loop once, which is one edge, so the keyboard
    starts again and reports with FF 11. On R it sends FF ESC [ 0 n. These answers are known only from the ROM."""

    BYTE = 1_500_000                                       # ns from character to character (one takes 1.15 ms)
    SETTLE = 1_300_000                                     # ns, K7637: a command is complete
    EDGES = {1: b"\xff\x11", 4: b"\xff\x1b[0n", 6: b"\xff\x11"}   # K7637: 00, R, and 55 00 (basic state), the same count as ESC c

    def __init__(self, machine, kind, key):
        self.m, self.kind, self.key = machine, kind, key
        self.seen, self.got, self.out, self.next = 0, b"", bytearray(), 0
        self.break_sent = False

    def receive(self):
        b = self.m.b
        if self.kind == "k7637":
            if b.edges:
                self.m.live_until = max(self.m.live_until, b.edges[-1] + 2 * self.SETTLE)
                if b.time > b.edges[-1] + self.SETTLE:
                    self.out += self.EDGES.get(len(b.edges), b"")
                    b.edges.clear()
            return
        while b.serial[self.seen:]:
            self.got += bytes([b.serial[self.seen]])
            self.seen += 1
            if self.got.endswith(b"\x1bc"):
                self.out += b"\x11"
            elif self.got.endswith(b"\x1b[5n"):
                self.out += b"\x1b[0n"

    def run(self):
        b = self.m.b
        self.receive()
        if self.key == "break" and not self.break_sent and self.m.beeps and self.m.beeps[-1][2] > 10000 and self.m.ms > self.m.beeps[-1][1] + 100:
            self.break_sent = True                         # "BREAK after TONE": skips the initialisation of the memory
            b.cmd("B", 0, 5000)
            self.m.live_until = b.time + 7_000_000
        if self.out and b.time > self.next:
            b.cmd("K", 0, self.out.pop(0))
            self.next = b.time + self.BYTE
            self.m.live_until = b.time + 3_000_000

    def port_written(self, port, v):
        if port == 0xD8:                                   # a character is on its way to the keyboard
            self.m.live_until = self.m.b.time + 4_000_000
        elif port == 0xC2 and v == 0xBF and self.key not in ("none", "break"):      # the self test waits for the operator
            self.out += self.key.encode()
            self.m.live_until = self.m.b.time + 4_000_000


class Kes:
    """Disk controller KES K5170 with four 5.25" drives (KES manual, section 3; compatible with Intel iSBC 215A/218).

    The CPU writes a command block into memory and wakes the controller up through I/O address 0100 (01 = start, 02 = reset,
    00 = end of reset and interrupt off). The controller reads the blocks and moves the data as bus master, always byte by
    byte because its data path to the system bus is 8 bits wide, and reports with /INT5.

    Blocks: wake-up block at port address * 16 = 01000 -> channel control block (CCB) -> controller invocation block (CIB)
    -> I/O parameter block (IOPB). At the end of an operation: number of bytes -> status -> semaphore -> BUSY -> interrupt."""

    WAKE_UP = 0x01000
    VERSIONS = b"\x10\xff\x10\xff"                        # EPROMs 1+2, 3+4, floppy, hard disk firmware; FF = not fitted

    def __init__(self, machine, drives):
        self.m = machine
        self.disk = []
        for d in drives.split(","):
            self.disk.append(None if d == "none" else b"" if d == "zero" else open(d, "rb").read())
        self.sram = bytearray(0x10000)
        self.reset = True
        self.ccb = None
        self.error = 0                                     # bytes 0 and 1 of the error status buffer
        self.result = None                                 # finished operation, waits for the status semaphore

    def word(self, a):
        return int.from_bytes(self.m.dma_read(a, 2), "little")

    def pointer(self, a):
        return self.word(a) + (self.word(a + 2) << 4)

    def wake_up(self, v):
        if v == 2:
            self.reset, self.ccb, self.result = True, None, None
        elif v == 0:
            self.reset = False
            self.m.int_line(5, False)
        elif v == 1 and not self.reset:
            if self.ccb is None:                           # first start after a reset: only the block addresses are read
                self.ccb = self.pointer(self.WAKE_UP + 2)
                self.m.dma_write(self.ccb + 1, b"\0")
            elif self.result is None:
                self.m.dma_write(self.ccb + 1, b"\xff")     # BUSY
                self.operation()
                self.run()

    def run(self):
        """End of an operation. The status is only written when the program has cleared the semaphore of the last one."""
        if self.result is None:
            return
        cib, status, modifier = self.result
        if self.m.dma_read(cib + 3, 1)[0]:
            return
        self.result = None
        self.m.dma_write(cib + 1, bytes([status]))
        self.m.dma_write(cib + 3, b"\xff")
        self.m.dma_write(self.ccb + 1, b"\0")
        if not modifier & 1:
            self.m.int_line(5, True)

    def operation(self):
        cib = self.pointer(self.ccb + 2) - 4               # the pointer leads to the fifth byte of the block
        iopb = self.pointer(cib + 8)
        unit, func = self.m.dma_read(iopb + 0x0A, 2)
        modifier, cylinder = self.word(iopb + 0x0C), self.word(iopb + 0x0E)
        head, sector = self.m.dma_read(iopb + 0x10, 2)
        buf, count = self.pointer(iopb + 0x12), self.word(iopb + 0x16)
        if self.m.args.progress:
            print("%9d %9.3f ms  KES: unit %02X function %02X modifier %04X cylinder %d head %02X sector %d buffer %05X count %04X"
                  % (self.m.insns, self.m.b.time / 1e6, unit, func, modifier, cylinder, head, sector, buf, count), flush=True)
        done, error = bytes(4), 0
        if func == 0x01:                                   # transfer error status: 12 bytes
            self.m.dma_write(buf, self.error.to_bytes(2, "little") + bytes(10))
            done = (12).to_bytes(4, "little")
        elif func == 0x00:                                 # initialise: takes the drive parameters and checks if the drive is ready
            self.m.dma_read(buf, 8)
            done = self.VERSIONS if unit & 3 == 0 else (8).to_bytes(4, "little")
            if self.disk[unit & 3] is None:
                error = 0x4000
        elif func == 0x0F:                                 # diagnostic: no error
            pass
        elif func == 0x0E:                                 # buffer I/O: memory <-> SRAM of the controller
            if head == 0xFF:
                self.sram[cylinder:cylinder + count] = self.m.dma_read(buf, count)
            else:
                self.m.dma_write(buf, self.sram[cylinder:cylinder + count])
            done = count.to_bytes(4, "little")
        elif func == 0x04:                                 # read data
            disk = self.disk[unit & 3] if unit & 0x10 else None
            if disk is None:
                error = 0x4000                             # drive not ready
            else:
                at = ((cylinder * 2 + head) * 16 + max(sector, 1) - 1) * 256      # 80 tracks, 2 heads, 16 sectors of 256
                self.m.dma_write(buf, disk[at:at + count].ljust(count, b"\0"))
                done = count.to_bytes(4, "little")
        else:
            error = 0x0800                                 # function or parameter error
        if func != 0x01:
            self.error = error
        self.m.dma_write(iopb + 4, done)
        # status: bit 0 operation complete, 3 floppy disk, 4 and 5 drive, 6 hard error, 7 error
        self.result = cib, 0x01 | (unit & 0x10) >> 1 | (unit & 3) << 4 | (0xC0 if error else 0), modifier
