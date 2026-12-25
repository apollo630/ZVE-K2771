#!/usr/bin/env python3
"""Makes kesz80.asm: the test program for the processor UA 880 of the KES (test 1E) with its table of instructions and checksums,
and the program for the interface AFS (test 14).

The checksums come from the package z80, an emulator that passes the usual instruction exercisers. Needs: pip install z80, and the assembler
z80asm (Ubuntu package). The output is in the repository, run this program only after a change of the list.

The program runs in the window of the KES (C000 to FFFF = 16 KByte of the system memory). Each instruction gets four sets of registers and
memory contents. The registers, the documented flags, the stack pointer and 16 bytes of memory go into a checksum."""
import os
import subprocess
import tempfile

import z80

PROGRAM = """
FRAG:   equ 2200h                       ; the instructions run here, in the RAM of the KES
IMAGE:  equ 2300h                       ; IY IX HL DE BC AF SP, memory
MEMORY: equ IMAGE+14
VARS:   equ 2340h                       ; seed, saved stack pointer, I, IFF
STACK:  equ 23f0h
        org 0c000h
        jp start
state:  defb 0                          ; 1 = good, 2 = error
where:  defw 0                          ; address of the row
sum:    defw 0                          ; its checksum
        defs 0c010h-$
start:  ld a,i                          ; the KES gets its interrupt register and its interrupt state back
        ld (VARS+4),a
        ld a,0
        jp po,start1
        inc a
start1: ld (VARS+5),a
        di
        ld (VARS+2),sp
        ld hl,5a17h
        ld (VARS),hl
        ld ix,table
        ld hl,0                         ; the second set of registers and everything that the first row could see
        ld de,0
        ld bc,0
        exx
        xor a
        defb 8                          ; ex af,af'
row:    ld (where),ix
        ld sp,STACK
        ld l,(ix+0)                     ; code to the RAM, a jump back behind it
        ld h,0
        ld a,l
        and 0fh
        ld c,a
        ld b,0
        push ix
        pop hl
        inc hl
        inc hl
        ld de,FRAG
        ldir
        ld a,0c3h
        ld (de),a
        inc de
        ld a,back & 0ffh
        ld (de),a
        inc de
        ld a,back / 256
        ld (de),a
        ld (VARS+6),hl                  ; address of the expected checksum
        ld hl,0
        ld (sum),hl
        ld a,4
round:  ld (VARS+8),a
        ld de,(VARS)                    ; fill the registers and the memory with random numbers
        ld hl,IMAGE
        ld b,30
fill:   ld a,d                          ; DE = DE * 5 + 3619H
        ld (hl),a
        inc hl
        push hl
        ld h,d
        ld l,e
        add hl,hl
        add hl,hl
        add hl,de
        ld de,3619h
        add hl,de
        ex de,hl
        pop hl
        djnz fill
        ld (VARS),de
        bit 4,(ix+0)                    ; addresses in HL, DE, IX, IY
        jr z,noaddr
        ld hl,MEMORY+4
        ld (IMAGE+4),hl
        ld hl,MEMORY+10
        ld (IMAGE+6),hl
        ld hl,MEMORY+8
        ld (IMAGE+0),hl
        ld (IMAGE+2),hl
noaddr: ld hl,MEMORY+2                  ; address in BC
        bit 5,(ix+0)
        jr nz,setbc
        ld hl,4                         ; small number in BC
        bit 6,(ix+0)
        jr z,nobc
setbc:  ld (IMAGE+8),hl
nobc:   ld sp,IMAGE
        pop iy
        pop ix
        pop hl
        pop de
        pop bc
        pop af
        ld sp,MEMORY+8
        jp FRAG
back:   ld (IMAGE+12),sp
        ld sp,IMAGE+12
        push af
        push bc
        push de
        push hl
        push ix
        push iy
        ld sp,STACK
        ld ix,(where)
        ld hl,IMAGE+10                  ; only the documented flags
        ld a,(hl)
        and (ix+1)
        ld (hl),a
        ld de,(sum)
        ld hl,IMAGE
        ld b,30
add1:   ld a,e                          ; DE = DE rotated by one bit + byte
        add a,a
        rl d
        adc a,(hl)
        ld e,a
        jr nc,add2
        inc d
add2:   inc hl
        djnz add1
        ld (sum),de
        ld a,(VARS+8)
        dec a
        jp nz,round
        ld hl,(VARS+6)
compare: ld a,(hl)
        cp e
        jr nz,bad
        inc hl
        ld a,(hl)
        cp d
        jr nz,bad
        inc hl
        push hl
        pop ix
        ld a,(hl)                       ; 0 = end of the table
        or a
        jp nz,row
        ld a,1
        jr finish
bad:    ld a,2
finish: ld (state),a
        ld a,(VARS+4)
        ld i,a
        ld sp,(VARS+2)
        ld a,(VARS+5)
        or a
        ret z
        ei
        ret
table:
"""

AFS = """
; Interface AFS. The SIO sits on its data bus in reversed order, so register 5 is A0. The outputs at 98 and 9C get the contents
; that the program in the ROM of the KES uses
RESULT: equ 2300h                       ; 1 = DTR wrong; characters received; CRC error; the three bytes begin with FF
        org 2100h
        ld hl,0ffh
        ld (RESULT),hl
        ld a,h
        ld (RESULT+2),a
        ld a,0f7h
        out (98h),a
        xor a
        out (9ch),a
        ld b,1                          ; DTR of channel B comes back as bit 3 of port 94
        call dtr
        jr z,dtrbad
        ld b,0
        call dtr
        jr nz,dtrbad
        xor a
        ld (RESULT),a
        ld a,18h                        ; channel A: synchronous, transmitter and receiver, characters go in a loop
        out (92h),a
        ld a,65h
        out (98h),a
        ld hl,init
        ld bc,0c92h
        otir
        ld d,9
        ld hl,data
send:   ld c,90h
        outi
        call clock
        call look
        dec d
        jr nz,send
        call clock
        call look
        ld a,80h                        ; register 1: CRC error
        out (92h),a
        in a,(92h)
        and 2
        ld (RESULT+2),a
        jr finish
dtrbad: ld a,1
        ld (RESULT),a
finish: ld a,18h                        ; reset both channels
        out (92h),a
        ld a,0f7h
        out (98h),a
        xor a
        out (9ch),a
        ret
dtr:    ld a,0a0h
        out (93h),a
        ld a,b
        out (93h),a
        nop
        in a,(94h)
        and 8
        ret
clock:  ld a,64h                        ; bit 0 of the port 98: next byte
        out (98h),a
        nop
        nop
        ld a,65h
        out (98h),a
        ret
look:   in a,(92h)                      ; has a character come?
        and 80h
        ld b,a
        ld a,80h
        out (92h),a
        in a,(92h)
        and 2
        or b
        rlca
        ld e,a
        out (9ch),a
        rra
        ret nc
        ld a,(RESULT+1)
        inc a
        ld (RESULT+1),a
        in a,(92h)
        ld a,e
        and 0feh
        out (9ch),a
        ret
init:   defb 82h,0,20h,0,0e0h,9dh,60h,0,0a0h,16h,0c0h,93h       ; registers 1, 4, 7, 6, 5, 3
data:   defb 9dh,84h,0cfh,55h,0ebh,0a0h,0,0,0
"""

HL_, BC_, COUNT = 1, 2, 4                                   # addresses in HL, DE, IX, IY; address in BC; BC = 4
ALL, BITS = 0xD7, 0x53
REGS = "b c d e h l a".split()


def rows():
    """(kind of the operands, mask of the flags, instructions)"""
    for op in ("add a,", "adc a,", "sub ", "sbc a,", "and ", "xor ", "or ", "cp "):
        yield from ((0, ALL, op + r) for r in REGS + ["0c5h"])
        yield from ((HL_, ALL, op + m) for m in ("(hl)", "(ix+3)", "(iy-5)"))
    for op in ("inc ", "dec "):
        yield from ((0, ALL, op + r) for r in REGS + "bc de hl sp ix iy".split())
        yield from ((HL_, ALL, op + m) for m in ("(hl)", "(ix-8)", "(iy+7)"))
        yield 0, ALL, "ld a,%s|%sa" % ("7fh" if op == "inc " else "80h", op)
    for a in REGS:
        yield from ((0, ALL, "ld %s,%s" % (a, b)) for b in REGS)
        yield from ((HL_, ALL, "ld %s,%s" % (a, m)) for m in ("(hl)", "(ix-1)", "(iy+2)"))
        yield from ((HL_, ALL, "ld %s,%s" % (m, a)) for m in ("(hl)", "(ix+4)", "(iy-6)"))
        yield 0, ALL, "ld %s,96h" % a
    yield from ((HL_, ALL, "ld %s,3ch" % m) for m in ("(hl)", "(ix+0)", "(iy+1)"))
    yield from ((BC_ | HL_, ALL, op) for op in ("ld a,(bc)", "ld a,(de)", "ld (bc),a", "ld (de),a"))
    yield from ((0, ALL, op) for op in ("ld a,(MEMORY+5)", "ld (MEMORY+6),a"))
    for op in "rlc rrc rl rr sla sra srl".split():
        yield from ((0, ALL, op + " " + r) for r in REGS)
        yield from ((HL_, ALL, op + " " + m) for m in ("(hl)", "(ix+2)", "(iy-3)"))
    for b in range(8):
        yield from ((0, BITS, "bit %d,%s" % (b, r)) for r in REGS)
        yield from ((HL_, BITS, "bit %d,%s" % (b, m)) for m in ("(hl)", "(ix+5)", "(iy-7)"))
        for op in ("res", "set"):
            yield 0, ALL, "|".join("%s %d,%s" % (op, b, r) for r in REGS[:4])
            yield 0, ALL, "|".join("%s %d,%s" % (op, b, r) for r in REGS[4:])
            yield HL_, ALL, "|".join("%s %d,%s" % (op, b, m) for m in ("(hl)", "(ix+6)", "(iy-1)"))
    yield from ((0, ALL, op) for op in "rlca rrca rla rra cpl neg scf ccf nop".split())
    yield from ((0, 0xC7, op) for op in ("daa", "add a,b|daa", "sub c|daa", "adc a,d|daa", "sbc a,e|daa"))
    yield from ((HL_, ALL, op) for op in ("rld", "rrd"))
    for a, group in (("hl", "bc de hl sp"), ("ix", "bc de ix sp"), ("iy", "bc de iy sp")):
        yield from ((0, ALL, "add %s,%s" % (a, b)) for b in group.split())
    yield from ((0, ALL, "%s hl,%s" % (op, b)) for op in ("adc", "sbc") for b in "bc de hl sp".split())
    for r in "bc de hl ix iy".split():
        yield 0, ALL, "ld %s,0a53ch" % r
        yield 0, ALL, "ld %s,(MEMORY+3)" % r
        yield 0, ALL, "ld (MEMORY+9),%s" % r
        yield 0, ALL, "push " + r
        yield 0, ALL, "pop " + r
    yield from ((0, ALL, op) for op in ("push af", "pop af", "ld (MEMORY+1),sp", "ld sp,MEMORY+2", "ld sp,(MEMORY+7)", "ld sp,hl", "ld sp,ix", "ld sp,iy"))
    # defb 8 = ex af,af'
    yield from ((0, ALL, op) for op in ("ex de,hl", "ex (sp),hl", "ex (sp),ix", "ex (sp),iy", "defb 8", "defb 8|inc a|defb 8", "exx", "exx|pop hl|pop de|pop bc", "exx"))
    yield from ((HL_ | COUNT, ALL, op) for op in "ldi ldd cpi cpd ldir lddr cpir cpdr".split())
    yield HL_ | COUNT, ALL, "ld a,(MEMORY+6)|cpir"                      # ends at the third byte
    yield HL_ | COUNT, ALL, "ld a,(MEMORY+2)|cpdr"
    for c in "nz z nc c po pe p m".split():
        yield 0, ALL, "jp %s,FRAG+4|inc a" % c
        yield 0, ALL, "call %s,FRAG+4|inc a" % c
        yield 0, ALL, "ld hl,FRAG+6|push hl|ret %s|inc a" % c           # 3 + 1 + 1 + 1 bytes
    for c in ("nz,", "z,", "nc,", "c,", ""):
        yield 0, ALL, "jr %s$+3|inc a" % c
    yield 0, ALL, "jp FRAG+4|inc a"
    yield 0, ALL, "call FRAG+4|inc a"
    yield 0, ALL, "ld hl,FRAG+6|push hl|ret|inc a"
    yield 0, ALL, "ld hl,FRAG+7|push hl|retn|inc a"
    yield 0, ALL, "ld hl,FRAG+5|jp (hl)|inc a"
    yield 0, ALL, "ld ix,FRAG+7|jp (ix)|inc a"
    yield 0, ALL, "ld iy,FRAG+7|jp (iy)|inc a"
    yield 0, ALL, "ld b,5|inc a|djnz $-1"
    yield 0, ALL, "djnz $+3|inc a"
    yield 0, ALL, "di|ld i,a|xor a|ld a,i"
    yield 0, ALL, "di|ld r,a|xor a|ld a,r"


def z80asm(text):
    with tempfile.TemporaryDirectory() as d:
        open(d + "/p.z80", "w").write(text)
        subprocess.run(["z80asm", "-o", d + "/p.bin", "-L", "-i", d + "/p.z80"], stderr=open(d + "/labels", "w"))
        lines = open(d + "/labels").read().splitlines()
        errors = [x for x in lines if ":\tequ" not in x]
        if errors or not os.path.exists(d + "/p.bin"):
            raise SystemExit("z80asm: " + "\n".join(errors))
        labels = {x.split()[0].rstrip(":"): int(x.split()[2].strip("$"), 16) for x in lines}
        return open(d + "/p.bin", "rb").read(), labels


def assemble(sums):
    text = PROGRAM
    for n, (kind, mask, code) in enumerate(rows()):
        text += "r%d: defb %d+(s%d-c%d),%d\nc%d: %s\ns%d: defw %d\n" % (n, kind << 4, n, n, mask, n, "\n ".join(code.split("|")), n, sums[n])
    return z80asm(text + "        defb 0\nlast:\n")


def run(image, labels, limit=60000000):
    """runs the program on the emulator and collects the checksum of every row. The sum goes into the table just before the comparison"""
    m = z80.Z80Machine()
    m.set_memory_block(0xC000, image)
    m.set_memory_block(0, b"\\x76")
    m.pc, m.sp = 0xC000, 0x20EE
    m.set_memory_block(0x20EE, b"\\0\\0")
    m.set_breakpoint(labels["compare"])
    sums = {}
    while limit > 0:
        m.ticks_to_stop = 1000000
        m.run()
        limit -= 1000000 - m.ticks_to_stop
        if m.pc < 0x2000:
            break
        if m.pc == labels["compare"]:
            sums[m.hl] = m.memory[labels["sum"]] | m.memory[labels["sum"] + 1] << 8
            m.set_memory_block(m.hl, bytes((sums[m.hl] & 255, sums[m.hl] >> 8)))
            m.clear_breakpoint(m.pc)
            m.ticks_to_stop = 1
            m.run()
            m.set_breakpoint(labels["compare"])
    return list(sums.values()), m.memory[labels["state"]], limit


if __name__ == "__main__":
    n = sum(1 for _ in rows())
    image, labels = assemble([0] * n)
    sums, state, left = run(image, labels)
    assert len(sums) == n and state == 1, (len(sums), n, state)
    image, labels = assemble(sums)
    check, state, left = run(image, labels)
    assert check == sums and state == 1
    out = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "kesz80.asm"), "w")
    print("; Test program for the processor UA 880 of the KES: %d rows. Made by gen_kesz80.py, do not edit" % n, file=out)
    print("; Layout: +3 state (1 = good, 2 = error), +4 address of the row, +6 its checksum. Row: length of the code (low half), flags, code, checksum", file=out)
    for name, data in (("kesz80", image), ("afsz80", z80asm(AFS)[0])):
        print(name + ":", file=out)
        for i in range(0, len(data), 16):
            print("        .byte   " + ",".join("0x%02x" % b for b in data[i:i + 16]), file=out)
        print(name + "end:\n        .even", file=out)
    print(n, "rows,", len(image), "bytes")
