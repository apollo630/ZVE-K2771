; ---------------------------------------------------------------------------------------------------------------------
; Tables
; ---------------------------------------------------------------------------------------------------------------------
        .even
marchtab:                           ; routine, expected word, new word, 1 = from the end to the begin
        .word   mup_w,0,0xa55a,0
        .word   mup_rw,0xa55a,0x5aa5,0
        .word   mup_rw,0x5aa5,0xa55a,0
        .word   mdn_rw,0xa55a,0x5aa5,1
        .word   mdn_rw,0x5aa5,0xa55a,1
        .word   mup_rw,0xa55a,0x9494,0
        .word   mup_brw,0x9494,0xa5a5,0
        .word   mdn_rw,0xa5a5,0x6b6b,1
        .word   mdn_brw,0x6b6b,0x5a5a,1
        .word   mup_r,0x5a5a,0,0
marchtab9:
bwtab:                              ; source, destination, 1 = bytes
        .word   0x40,0x80,0
        .word   0x41,0x80,0
        .word   0x40,0x81,0
        .word   0x41,0x81,0
        .word   0x41,0x80,1
        .word   0x40,0x81,1
bwtab9:
zpstab:                             ; bytes with wrong parity (1 low, 2 high), control byte, expected bits 6 and 7 of port A,
        .byte   0,0x0e,0xc0,0       ; number of NMIs
        .byte   1,0x06,0x40,0
        .byte   2,0x06,0x80,0
        .byte   3,0x06,0x00,0
        .byte   3,0x00,0xc0,0
        .byte   1,0x0e,0x40,1
        .byte   2,0x0e,0x80,1
        .byte   3,0x0e,0x00,1
        .byte   1,0x08,0xc0,1
        .byte   2,0x08,0xc0,1
        .byte   3,0x08,0xc0,1
zpstab9:
printertab:                         ; data, status lines with the test plug
        .byte   0x55,0x0f, 0xaa,0x00, 0xee,0x0a, 0xbb,0x05
printertab9:
perports:                           ; ports of the parity error registers
        .byte   0x00,0x02,0x40,0x42

; ---------------------------------------------------------------------------------------------------------------------
; Variables with a value at the start
; ---------------------------------------------------------------------------------------------------------------------
        .even
mixes:  .word   0                   ; test 32: values of counter 0 latched during a count, in this run
mixall: .word   0                   ; the same since the start
clk:    .word   0                   ; clock for the test: 0 slow, 2 fast
isfast: .byte   0                   ; 1: the fast clock may be on
wasfast: .byte  0                   ; 1: the fast clock was on at the start
haside: .byte   0                   ; what is in the computer
haszps: .byte   0
haskes: .byte   0
hasasp: .byte   0
isv30:  .byte   0
pers:   .byte   0                   ; bit n = 1: there is a parity error register at perports[n]
clocks: .byte   1                   ; bit 0: test with the slow clock, bit 1: with the fast one
halt:   .byte   0                   ; 1: stop after an error
repeat: .byte   0
stopped: .byte  0
single: .byte   0                   ; 1: tests selected by their numbers
plug:   .byte   0
keepfast: .byte 0                   ; 1: do not switch the clock to measure the time
timefast: .byte 0
ispending: .byte 0                  ; 1: [pending] is a key that has not been used yet
pending: .byte  0
inlow:  .byte   0                   ; 1: the memory of the monitor is being tested, no output
nmis:   .byte   0
opsnorm: .byte  1                   ; value of the parity ports of the OPS cards outside of a test of wrong parity
zpsnorm: .byte  0                   ; the same for bit 0 of the control byte of the ZPS
addrbad: .byte  0                   ; 1: test 01 has found an error
col:    .byte   0                   ; column on the screen
width:  .byte   0
digits: .byte   0
        .blkb   16                  ; digits of a number
numend:
progend:

; ---------------------------------------------------------------------------------------------------------------------
; Variables without a value at the start, behind the end of the file
; ---------------------------------------------------------------------------------------------------------------------
vars        =   (progend+15)/16*16
ccb         =   vars                ; control blocks of the KES
cib         =   vars+0x10
iopb        =   vars+0x20
IDONE       =   iopb+4
IDEVICE     =   iopb+8              ; 0 = the card itself, 3 = floppy
IUNIT       =   iopb+10
IFUNC       =   iopb+11
IMOD        =   iopb+12             ; bit 0 = 1: no interrupt
ICYL        =   iopb+14
IHEAD       =   iopb+16
ISECTOR     =   iopb+17
IBUFFER     =   iopb+18
ICOUNT      =   iopb+22
vectors     =   vars+0x40           ; interrupt vectors of the monitor
stats       =   vectors+0x400       ; for every test: runs, failed runs, errors, 0
list        =   stats+8*NTESTS      ; tests of this command
input       =   list+2*NTESTS+2     ; line from the keyboard
results     =   input+64
savebuf     =   results+64
cpubuf      =   savebuf+64
STRSRC      =   cpubuf              ; source and destination for the string instructions
STRDST      =   cpubuf+32
merrors     =   cpubuf+64           ; the first errors of a memory test: segment, offset, expected, read, kind (see memnote)
kerror      =   merrors+80          ; error status of the KES
inttab      =   kerror+16
buffer1     =   inttab+768
buffer2     =   buffer1+512
words       =   buffer2+512
oldfl       =   words
oldss       =   words+2
oldsp       =   words+4
unit        =   words+6
memtop      =   words+8             ; segment of the end of the memory
cur         =   words+10            ; present test
passes      =   words+12
runs        =   words+14
failed      =   words+16
skipped     =   words+18
errs        =   words+20            ; errors of the present test
skip        =   words+22            ; reason if it cannot run
testsp      =   words+24
since       =   words+26            ; 4 bytes
limit       =   words+30            ; 4 bytes
lasttime    =   words+34
ints        =   words+36
badints     =   words+38
temp        =   words+40
sum         =   words+42
count       =   words+44
mstart      =   words+46            ; memory test: segments, number of blocks of 16 KByte
mend        =   words+48
mcount      =   words+50
lowrout     =   words+52
regsp       =   words+54
intno       =   words+56
fdformat    =   words+58
cylinder    =   words+60
retries     =   words+62
errcount    =   words+64
stuck       =   words+66            ; so many times has counter 1 had the same value
mblocks     =   words+68
mdotsum     =   words+70
mstored     =   words+72            ; length of the used part of merrors
mbits       =   words+74            ; all wrong bits, all wrong parity bits
mparity     =   words+76
mlow        =   words+78            ; lowest and highest address with an error: segment, offset
mhigh       =   words+82
parcount    =   words+86            ; NMIs
bytes       =   words+92            ; words+90: used by t_kes
oldmask     =   bytes
oldpc       =   bytes+1
card        =   bytes+2
oddmove     =   bytes+3
usart       =   bytes+4
usartc      =   bytes+5
drive       =   bytes+6
head        =   bytes+7
found       =   bytes+8
device      =   bytes+9
lba         =   bytes+10
cmdst       =   bytes+11
cmder       =   bytes+12
mdots       =   bytes+13            ; dots for each phase
mphase      =   bytes+14            ; number of the phase, ASCII
mdown       =   bytes+15            ; 1: from the end to the begin
hasparity   =   bytes+16            ; not 0: memory with parity
parity      =   bytes+17            ; not 0: NMI for parity errors
skiplow     =   bytes+18            ; not 0: leave out some addresses, see marchblock
cardport    =   bytes+20            ; for each OPS: number of its parity port
termtype    =   bytes+24            ; digit in the identification: 1 = ABS, 3 = KGS
varsend     =   bytes+26
IF varsend > 0xf800
FAIL
ENDIF
