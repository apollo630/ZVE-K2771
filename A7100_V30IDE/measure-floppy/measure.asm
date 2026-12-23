; Measuring floppy for the A7100_V30IDE
;
; Description:
; - Starts from a floppy drive like an operating system, measures times and counts errors, and returns to the monitor.
; - Every line of the table is measured twice: with the slow clock (3.6864 MHz) and with the fast clock (15 MHz).
; - Purpose: find out why the floppy driver of the ROM fails at 15 MHz, and get the numbers that a new ROM needs.
;   What each line means: README.md in this folder.
; - Nothing is written to a floppy or to an IDE device.
;
; Rules of this program:
; - The timer is only read with the slow clock, because it is not certain that it can be read at 15 MHz. While the fast
;   clock is on, long times are counted in turns of a loop, and the length of one turn is measured before.
; - The screen is only used with the slow clock.
; - Routines of the ROM that could hang run under a watchdog (interrupt of timer 0).
;
; Assembler: as86 (Ubuntu package bin86). Build: ./build.sh
; ---------------------------------------------------------------------------------------------------------------------
; Memory:
;   10000-1FFFF   this program, its variables and its stack
;   20000-27FFF   copy of the EPROMs
;   28000-28546   copy of the KES driver of the ROM
;   30000-3FFFF   RAM test, block A
;   40000-4FFFF   RAM test, block B
;   50000-50FFF   data from the floppy, read with the slow clock
;   52000-52FFF   data from the floppy, read with the clock under test
; ---------------------------------------------------------------------------------------------------------------------

PROGSEG     =   0x1000
SEG_ROM     =   0x2000
SEG_DRV     =   0x2800
SEG_A       =   0x3000
SEG_B       =   0x4000
SEG_SLOW    =   0x5000
SEG_FAST    =   0x5200

; ROM V1.1, equal in the original and in the patched version. Names: original/roms/ROM_A7100/src
ROMSEG      =   0xf800
ROM_WAIT    =   0x3bb6              ; keyb_wait_short (near): waits for a key, nominal 20 ms, with LOOP in the EPROM
ROM_RETF    =   0x5565              ; a RETF in the ROM: makes the near routine callable from here
KESSEG      =   0xfd0d              ; segment of the KES driver, its offset 0 is F800:50D0
KES_OPEN    =   0x01b9              ; kes_open (far): unit on the stack -> AX = block size, 0 = not ready
KES_READ    =   0x0381              ; kes_read (far): unit, record (2 words), address of the buffer (2 words)
KES_RESET   =   0x0482              ; kes_reset_far (far): resets the KES, ZF = 1: it answered
KES_LIMIT   =   0x01ab              ; operand of MOV CX,#200 in kes_reset: number of turns to wait for the KES
KES_SIZE    =   0x0547
CO_SEG      =   0xfffb              ; character output of the monitor (far): character on the stack
CO_OFF      =   0x0020

; Ports of the ZVE
PIC0        =   0xc0
PIC1        =   0xc2                ; mask
PPIA        =   0xc8                ; bit 4 = clock (0 fast, 1 slow), bit 5 = soft reset
PPIB        =   0xca
PPICTL      =   0xce
CNT0        =   0xd0                ; 1.2288 MHz
CNT1        =   0xd2                ; 153.6 kHz
PITCTL      =   0xd6
USARTD      =   0xd8
USARTS      =   0xda                ; status

KESPORT     =   0x0100              ; 2 = reset on, 0 = reset off, 1 = start
WAKEUP      =   0x0100              ; segment of the wake-up block

; IDE registers
IDATA       =   0xe010
ISCNT       =   0xe014
ISECT       =   0xe016
IDHEAD      =   0xe01c
ICMD        =   0xe01e              ; write: command, read: status
ICTL        =   0xe02c              ; device control: 4 = reset, 2 = no interrupts

COL1        =   46                  ; columns of the table
COL2        =   62

; ---------------------------------------------------------------------------------------------------------------------
; First record (256 bytes). The ROM calls it with the unit (8 to 11 = F0 to F3) on the stack.
; It loads the complete program to PROGSEG:0
; ---------------------------------------------------------------------------------------------------------------------
org 0
        mov     bp,sp
        mov     di,6[bp]            ; unit: behind the return address and the record size
        xor     si,si               ; record
load:
        push    si                  ; the routine of the ROM changes SI and DI
        push    di
        push    di                  ; unit
        xor     ax,ax               ; record, high and low word
        push    ax
        push    si
        mov     ax,#PROGSEG         ; buffer: record * 256
        push    ax
        mov     ax,si
        xchg    al,ah
        push    ax
        call    #KESSEG:#KES_READ   ; takes the five words from the stack
        pop     di
        pop     si
        inc     si
        cmp     si,#(progend+255)/256
        jb      load
        jmp     #PROGSEG:#main

; ---------------------------------------------------------------------------------------------------------------------
; Volume label: tells the ROM the format of the floppy, as on a MUTOS floppy
; ---------------------------------------------------------------------------------------------------------------------
IF * > 0x180
FAIL
ENDIF
org 0x180
        .ascii  "V30MEASURE"
        .byte   0x0f                ; valid label, 5.25 inch, MFM, two sides. Track 0 side 0 is always FM
        .byte   5,0,1,0,0,0x0a,0,0,0,0,0,0,0,0,0,0,0
        .word   256                 ; bytes per record
        .byte   0,0,0,0,0x30,0,0,0,0,0,0,0,0,0,0,0,0,0
        .byte   0x50,0,0,2,0x10,0,1,1   ; drive parameters: 80 cylinders, 2 heads, 16 sectors of 256 bytes, MFM
IF * > 0x1c0
FAIL
ENDIF
org 0x1c0

; ---------------------------------------------------------------------------------------------------------------------
; Main program
; ---------------------------------------------------------------------------------------------------------------------
main:
        pushf
        pop     ax
        cli
        cld
        mov     bx,cs
        mov     ds,bx
        mov     es,bx
        mov     oldfl,ax            ; keep the state for the way back to the monitor
        mov     oldss,ss
        mov     oldsp,sp
        mov     unit,di
        mov     ss,bx
        mov     sp,#0xfffe
        call    slow
        in      al,#PIC1
        mov     oldmask,al

        mov     ax,#txt_title
        call    puts
        mov     ax,unit
        add     al,#0x28            ; 8 -> "0"
        call    putc
        call    newline

        xor     al,al               ; test for the V30, as in the IDE boot loader: its MUL does not change the zero flag
        mov     al,#0x40
        mul     al,al
        jz      is_v30
        mov     ax,#txt_8086
        call    puts
        br      exit

is_v30:
        call    prepare
        call    ide
        mov     ax,#txt_head
        call    puts

        mov     bx,#txt_clock       ; CPU, chips and memory
        mov     si,#t_clock
        call    line
        mov     bx,#txt_loop
        mov     si,#t_loop
        call    line
        mov     bx,#txt_wait
        mov     si,#t_wait
        call    line
        mov     bx,#txt_chips
        mov     si,#t_chips
        call    line
        mov     bx,#txt_rom
        mov     si,#t_rom
        call    line
        mov     bx,#txt_ram
        mov     si,#t_ram
        call    line

        mov     byte ptr mode,#0    ; KES with the routines of this program
        mov     bx,#txt_ready
        mov     si,#t_ready
        call    line
        mov     byte ptr mode,#1
        mov     bx,#txt_long
        mov     si,#t_ready
        call    line
        mov     byte ptr mode,#2
        mov     bx,#txt_late
        mov     si,#t_ready
        call    line
        mov     byte ptr mode,#3
        mov     bx,#txt_busy
        mov     si,#t_busy
        call    line
        mov     bx,#txt_pause
        mov     si,#t_pause
        call    line
        mov     bx,#txt_own
        mov     si,#t_own
        call    line

        mov     word ptr drvopen+2,#SEG_DRV     ; driver of the ROM: copy in the RAM with a longer limit in kes_reset
        mov     word ptr drvread+2,#SEG_DRV
        mov     bx,#txt_open2
        mov     si,#t_open
        call    line
        mov     bx,#txt_read2
        mov     si,#t_read
        call    line
        mov     word ptr drvopen+2,#KESSEG      ; the original in the EPROM. If it crashes, only these lines are missing
        mov     word ptr drvread+2,#KESSEG
        mov     bx,#txt_reset
        mov     si,#t_reset
        call    line
        mov     bx,#txt_open
        mov     si,#t_open
        call    line
        mov     bx,#txt_read
        mov     si,#t_read
        call    line

        mov     ax,#txt_end
        call    puts

; ---------------------------------------------------------------------------------------------------------------------
; Back to the monitor through the vector of INT 3, as the IDE boot loader does it
; ---------------------------------------------------------------------------------------------------------------------
exit:
        cli
        call    slow
        mov     dx,#KESPORT         ; clear the interrupt request of the KES
        xor     al,al
        out     dx,al
        mov     al,#0x30            ; stop the timers 0 and 1
        out     #PITCTL,al
        mov     al,#0x70
        out     #PITCTL,al
        mov     al,oldmask
        out     #PIC1,al
        mov     ss,oldss
        mov     sp,oldsp
        push    oldfl               ; stack frame of the interrupt: the monitor shows the address of "exit"
        push    cs
        mov     ax,#exit
        push    ax
        xor     ax,ax
        mov     ds,ax
        push    [0x0e]
        push    [0x0c]
        retf

; ---------------------------------------------------------------------------------------------------------------------
; One line of the table: BX = text, SI = routine for one column
; The routine is called twice, with [clk] = 0 (slow) and 2 (fast). It starts with the slow clock, changes to the clock
; under test with "go" and back with "slow", and prints its result.
; ---------------------------------------------------------------------------------------------------------------------
line:
        push    si
        mov     ax,bx
        call    puts
        mov     al,#COL1
        call    tab
        mov     word ptr clk,#0
        call    column
        mov     al,#COL2
        call    tab
        mov     word ptr clk,#2
        pop     si
        push    si
        call    column
        pop     si
        br      newline

column:
        push    ds
        call    si
        cli
        call    slow
        cld
        pop     ds
        push    ds
        pop     es
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Clock switch: bit 4 of port A of the PPI
; The mode word 84H makes port A an output and clears it, this selects the fast clock at once. 94H makes it an input
; again, and a resistor on the V30IDE board keeps the level. Bit 5 has to stay 0 (soft reset).
; go: clock under test. slow: slow clock. Both keep all registers and flags.
; ---------------------------------------------------------------------------------------------------------------------
go:
        pushf
        seg     cs
        cmp     byte ptr clk,#0
        je      go9
        push    ax
        seg     cs
        mov     byte ptr isfast,#1
        mov     al,#0x84
        out     #PPICTL,al
        call    pause
        mov     al,#0x94
        out     #PPICTL,al
        pop     ax
go9:
        popf
        ret

slow:
        pushf
        seg     cs
        cmp     byte ptr isfast,#0
        je      slow9
        push    ax
        mov     al,#0x84
        out     #PPICTL,al
        call    pause
        mov     al,#0x10
        out     #PPIA,al
        call    pause
        mov     al,#0x94
        out     #PPICTL,al
        call    pause
        mov     al,#9               ; PC4 = 1 as in the monitor; every mode word clears port C
        out     #PPICTL,al
        seg     cs
        mov     byte ptr isfast,#0
        pop     ax
slow9:
        popf
pause:                              ; pause between two accesses to a chip: CALL and RET take about 3 us at 15 MHz
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Timers, only used with the slow clock
; t0start, t0get: counter 0. AX = time in 1/1.2288 us, at most 53 ms, without the time for the clock switch
; t1start, t1get: counter 1. AX = time in 1/153.6 ms, at most 426 ms
; waitms: wait AX milliseconds (at most 400) with counter 1
; ---------------------------------------------------------------------------------------------------------------------
t0start:
        mov     al,#0x30            ; mode 0, starts with the second byte
        out     #PITCTL,al
        xor     al,al
        out     #CNT0,al
        out     #CNT0,al
        ret

t0read:
        xor     al,al
        out     #PITCTL,al          ; latch the counter
        in      al,#CNT0
        mov     ah,al
        in      al,#CNT0
        xchg    al,ah
        neg     ax
        ret

t0get:
        call    t0read
        push    bx
        mov     bx,clk
        sub     ax,over0[bx]
        pop     bx
        ret

t1start:
        mov     al,#0x70
        out     #PITCTL,al
        xor     al,al
        out     #CNT1,al
        out     #CNT1,al
        ret

t1get:
        mov     al,#0x40
        out     #PITCTL,al
        in      al,#CNT1
        mov     ah,al
        in      al,#CNT1
        xchg    al,ah
        neg     ax
        ret

waitms:
        push    bx
        push    dx
        mov     bx,#154
        mul     bx
        mov     bx,ax
        call    t1start
waitms1:
        call    t1get
        cmp     ax,bx
        jb      waitms1
        pop     dx
        pop     bx
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Waiting loops that count their turns
; poll0: wait until bit 0 of the byte DS:SI is 0. poll1: until it is 1. BX = limit in units of 65536 turns
; Out: DX:AX = turns. CF = 1: limit reached. One turn takes the same time in both loops, see "calibrate"
; ---------------------------------------------------------------------------------------------------------------------
poll0:
        xor     cx,cx
poll0cx:                            ; entry for the calibration: CX turns
        xor     dx,dx
poll01:
        test    byte ptr [si],#1
        loopne  poll01
        je      polled
        inc     dx
        cmp     dx,bx
        jb      poll01
        stc
        ret

poll1:
        xor     cx,cx
        xor     dx,dx
poll11:
        test    byte ptr [si],#1
        loope   poll11
        jne     polled
        inc     dx
        cmp     dx,bx
        jb      poll11
        stc
        ret

polled:
        mov     ax,cx               ; turns = DX * 65536 + (65536 - CX)
        neg     ax
        jne     polled9
        inc     dx
polled9:
        clc
        ret

to_ns:                              ; DX:AX = turns -> nanoseconds (at most 4.2 s)
        push    bx
        mov     bx,clk
        mov     bx,turn[bx]
        call    mul32
        pop     bx
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Preparation
; ---------------------------------------------------------------------------------------------------------------------
prepare:
        mov     ax,#ROMSEG          ; copy of the EPROMs
        mov     ds,ax
        mov     ax,#SEG_ROM
        mov     es,ax
        xor     si,si
        xor     di,di
        mov     cx,#0x4000
        rep
        movsw

        mov     ax,#KESSEG          ; copy of the KES driver, the limit of kes_reset is 65535 turns instead of 200
        mov     ds,ax
        mov     ax,#SEG_DRV
        mov     es,ax
        xor     si,si
        xor     di,di
        mov     cx,#KES_SIZE
        rep
        movsb
        seg     es
        mov     word ptr [KES_LIMIT],#0xffff

        mov     ax,#SEG_A           ; pseudo-random numbers for the RAM test
        mov     es,ax
        xor     di,di
        mov     cx,#0x8000
        mov     ax,#0xace1
prep1:
        stosw
        shr     ax,#1
        jnb     prep2
        xor     ax,#0xb400
prep2:
        loop    prep1
        mov     ax,cs
        mov     ds,ax

        mov     ax,#ROMSEG          ; is this the ROM V1.1? The routines are called with fixed addresses
        mov     es,ax
        mov     si,#romcheck
        mov     cx,#6
prep3:
        lodsw
        mov     bx,ax
        lodsw
        seg     es
        cmp     ax,[bx]
        jne     prep4
        loop    prep3
        mov     byte ptr romok,#1
prep4:
        push    ds
        pop     es

        mov     word ptr clk,#0
        call    calibrate
        mov     word ptr clk,#2

; Measure for the clock under test: duration of the clock switch, of one turn of poll0, and of kblocks
calibrate:
        call    t0start
        call    go
        call    slow
        call    t0read
        mov     bx,clk
        mov     over0[bx],ax

        mov     si,#one             ; a byte with bit 0 = 1: poll0 makes 4000H turns
        mov     bx,#1
        call    t1start
        call    go
        mov     cx,#0x4000
        call    poll0cx
        call    slow
        call    t1get               ; T * 6510.42 ns / 16384 = T * 78125 / 65536 / 3
        xor     dx,dx
        mov     bx,#15625
        call    mul32
        mov     bx,#5
        call    mul32
        mov     ax,dx
        xor     dx,dx
        mov     bx,#3
        div     bx
        mov     bx,clk
        mov     turn[bx],ax         ; ns per turn
        mov     cx,ax
        mov     ax,#45776           ; limit of about 3 s: 3E9 / 65536 = 45776
        xor     dx,dx
        div     cx
        inc     ax
        mov     limit[bx],ax

        call    t0start             ; the time for the control blocks passes between the reset and the start of the KES
        call    go
        call    kblocks
        call    slow
        call    t0get
        xor     dx,dx               ; 813.8 ns per count
        mov     bx,#814
        call    mul32
        mov     bx,clk
        add     bx,bx
        mov     setup[bx],ax
        mov     setup+2[bx],dx
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Line 1: clock of the CPU
; SHR AX,CL takes 7 + CL clocks on a V30. 250 shifts by 255 and 250 by 55 differ by 50,000 clocks, everything else is the
; same, also the fetching of the instructions. Clock = 50,000 / (T / 1.2288 MHz) = 61440 / T MHz
; ---------------------------------------------------------------------------------------------------------------------
t_clock:
        mov     cl,#255
        call    shifts
        push    ax
        mov     cl,#55
        call    shifts
        pop     bx
        sub     bx,ax
        mov     dx,#0x005d          ; 6,144,000: result in 0.01 MHz
        mov     ax,#0xc000
        call    divround
        mov     cx,#0x0602
        br      prnum

shifts:
        call    t0start
        call    go
        mov     bx,#25
shifts1:
        shr     ax,cl
        shr     ax,cl
        shr     ax,cl
        shr     ax,cl
        shr     ax,cl
        shr     ax,cl
        shr     ax,cl
        shr     ax,cl
        shr     ax,cl
        shr     ax,cl
        dec     bx
        jne     shifts1
        call    slow
        br      t0get

; ---------------------------------------------------------------------------------------------------------------------
; Line 2: 2000H turns of LOOP in the RAM
; ---------------------------------------------------------------------------------------------------------------------
t_loop:
        call    t0start
        call    go
        mov     cx,#0x2000
        .even
loop1:
        loop    loop1
        call    slow
        call    t0get

prticks:                            ; print AX (1/1.2288 us) in ms: T * 125 / 1536 = 0.01 ms
        mov     bx,#125
        mul     bx
        mov     bx,#1536
        call    divround
        mov     cx,#0x0602
        br      prnum

; ---------------------------------------------------------------------------------------------------------------------
; Line 3: LOOP in the EPROM. The wait routine of the keyboard test makes 200 * 29 turns and reads the USART 200 times
; The routine is near. Its RET leads to a RETF in the ROM, and this one leads back here
; ---------------------------------------------------------------------------------------------------------------------
t_wait:
        cmp     byte ptr romok,#0
        jne     wait0
        br      otherrom
wait0:
        in      al,#USARTD          ; remove an old character
        call    t0start
        call    go
        push    cs
        mov     ax,#wait1
        push    ax
        mov     ax,#ROM_RETF
        push    ax
        jmp     #ROMSEG:#ROM_WAIT
wait1:
        call    slow
        call    t0get
        j       prticks

; ---------------------------------------------------------------------------------------------------------------------
; Line 4: registers of PIT, PPI, PIC and USART, 2000 times each, with pauses. Prints four numbers of errors
; ---------------------------------------------------------------------------------------------------------------------
t_chips:
        in      al,#USARTS
        mov     usart,al            ; right value: the status does not change as long as no key is pressed
        call    go
        xor     bp,bp               ; PIT: load counter 0, latch it and read it back
        mov     cx,#2000
chips1:
        mov     ax,#0x9e37          ; another number each time
        mul     cx
        or      ax,#0x0400
        mov     bx,ax
        mov     al,#0x30
        out     #PITCTL,al
        call    pause
        mov     al,bl
        out     #CNT0,al
        call    pause
        mov     al,bh
        out     #CNT0,al
        call    pause
        xor     al,al
        out     #PITCTL,al
        call    pause
        in      al,#CNT0
        mov     ah,al
        call    pause
        in      al,#CNT0
        xchg    al,ah
        sub     bx,ax               ; it has counted only a few steps
        cmp     bx,#0x0200
        jb      chips2
        inc     bp
chips2:
        loop    chips1
        push    bp

        xor     bp,bp               ; PPI: output register of port B, 55 and AA. Written only 16 times, because a printer
        mov     bx,#0x55aa          ; would print the characters. The ACT does the same
        mov     dx,#16
chips3:
        xchg    bl,bh
        mov     al,bl
        out     #PPIB,al
        mov     cx,#125
chips4:
        call    pause
        in      al,#PPIB
        cmp     al,bl
        je      chips5
        inc     bp
chips5:
        loop    chips4
        dec     dx
        jne     chips3
        push    bp

        xor     bp,bp               ; PIC: mask register
        mov     cx,#2000
chips6:
        mov     al,cl
        out     #PIC1,al
        call    pause
        in      al,#PIC1
        cmp     al,cl
        je      chips7
        inc     bp
chips7:
        call    pause
        loop    chips6
        push    bp

        xor     bp,bp               ; USART: only read, because the keyboard receives what is written
        mov     cx,#2000
        mov     bl,usart
chips8:
        in      al,#USARTS
        cmp     al,bl
        je      chips9
        inc     bp
chips9:
        call    pause
        loop    chips8
        push    bp

        call    slow
        mov     al,oldmask
        out     #PIC1,al
        mov     bp,sp               ; print the four numbers in the right order
        mov     si,#6
chipsa:
        mov     ax,[bp+si]
        mov     cx,#0x0400
        call    prword
        dec     si
        dec     si
        jns     chipsa
        add     sp,#8
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Line 5: compare the EPROMs 25 times with the copy in the RAM
; CMPSW reads EPROM and RAM in turn, so every access to the EPROM begins with its chip select. This is the slowest way
; ---------------------------------------------------------------------------------------------------------------------
t_rom:
        call    go
        mov     ax,#ROMSEG
        mov     ds,ax
        mov     ax,#SEG_ROM
        mov     es,ax
        mov     dx,#25
        xor     bp,bp
t_rom1:
        mov     cx,#0x4000
        call    cmpwords
        dec     dx
        jne     t_rom1

prerrors:                           ; print the number of errors in BP
        call    slow
        mov     ax,cs
        mov     ds,ax
        mov     ax,bp
        mov     cx,#0x0600
        br      prword

cmpwords:                           ; compare CX words at DS:0 and ES:0, add the number of differences to BP
        xor     si,si
        xor     di,di
cmpw1:
        repe
        cmpsw
        je      cmpw9
        inc     bp
        or      cx,cx
        jne     cmpw1
cmpw9:
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Line 6: RAM. Copy 64 KByte, compare, invert the source, 4 times. Then the same once with single bytes from odd to even
; addresses
; ---------------------------------------------------------------------------------------------------------------------
t_ram:
        call    go
        mov     ax,#SEG_A
        mov     ds,ax
        mov     ax,#SEG_B
        mov     es,ax
        mov     dx,#4
        xor     bp,bp
t_ram1:
        xor     si,si
        xor     di,di
        mov     cx,#0x8000
        rep
        movsw
        mov     cx,#0x8000
        call    cmpwords
        xor     di,di
        mov     cx,#0x8000
t_ram2:
        not     word ptr [di]
        inc     di
        inc     di
        loop    t_ram2
        dec     dx
        jne     t_ram1

        mov     si,#1
        xor     di,di
        mov     cx,#0xfff0
        rep
        movsb
        mov     si,#1
        xor     di,di
        mov     cx,#0xfff0
t_ram3:
        repe
        cmpsb
        je      prerrors
        inc     bp
        or      cx,cx
        jne     t_ram3
        j       prerrors

; ---------------------------------------------------------------------------------------------------------------------
; Control blocks for the KES (its manual, section 3.1.3): wake-up block at 01000, CCB, CIB and an empty IOPB
; ---------------------------------------------------------------------------------------------------------------------
kblocks:
        push    es
        mov     ax,#WAKEUP
        mov     es,ax
        seg     es
        mov     word ptr [0],#1
        seg     es
        mov     word ptr [2],#ccb
        seg     es
        mov     [4],ds
        push    ds
        pop     es
        mov     si,#ccbinit
        mov     di,#ccb
        mov     cx,#16
        rep
        movsw
        xor     ax,ax
        mov     cx,#15
        rep
        stosw
        pop     es
        mov     byte ptr iopb+8,#3  ; device code: 5.25 inch floppy
        mov     al,unit
        add     al,#8               ; unit of the KES: 10H to 13H
        mov     iopb+10,al
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Reset the KES as the ROM does it, but wait up to 3 s for BUSY = 0
; [mode] bit 0 = 1: long reset pulse, 2 ms. Bit 1 = 1: start command 100 ms after the reset instead of at once
; Out: DX:AX = ns from the end of the reset (bit 1 = 1: from the start command) to BUSY = 0. CF = 1: no answer
; ---------------------------------------------------------------------------------------------------------------------
kreset:
        test    byte ptr mode,#1
        je      kreset1
        mov     dx,#KESPORT
        mov     al,#2
        out     dx,al
        mov     ax,#2
        call    waitms
kreset1:
        call    go
        mov     dx,#KESPORT
        mov     al,#2               ; reset on
        out     dx,al
        mov     al,#0               ; reset off
        out     dx,al
        call    kblocks
        test    byte ptr mode,#2
        je      kreset2
        call    slow
        mov     ax,#100
        call    waitms
        call    go
kreset2:
        mov     dx,#KESPORT
        mov     al,#1               ; start: the KES reads the wake-up block and clears BUSY
        out     dx,al
        mov     si,#ccb+1
        mov     bx,clk
        mov     bx,limit[bx]
        call    poll0
        call    slow
        jb      kreset9
        call    to_ns
        test    byte ptr mode,#2
        jne     kreset9
        mov     bx,clk
        add     bx,bx
        add     ax,setup[bx]
        adc     dx,setup+2[bx]
kreset9:
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Execute the command in the IOPB with the present clock
; Out: AL = status, [tstatus] = turns until the status, [tbusy] = turns from there to BUSY = 0. CF = 1: no answer
; ---------------------------------------------------------------------------------------------------------------------
kcommand:
        mov     si,#cib+3           ; semaphore of the status
        mov     di,#ccb+1           ; BUSY
        mov     byte ptr [si],#0
        mov     byte ptr [di],#0xff
        mov     bx,clk
        mov     bx,limit[bx]
        mov     dx,#KESPORT
        mov     al,#1
        out     dx,al
        xor     dx,dx
kcomm0:
        xor     cx,cx
kcomm1:
        test    byte ptr [si],#1
        loope   kcomm1
        jne     kcomm2
        inc     dx
        cmp     dx,bx
        jb      kcomm1
        stc
        ret
kcomm2:
        mov     bp,cx               ; go on with BUSY at once
        xor     cx,cx
kcomm3:
        test    byte ptr [di],#1
        loopne  kcomm3
        lahf                        ; ZF = 0: not 0 after 65536 turns
        mov     al,cib+1
        test    al,#1
        jne     kcomm4
        mov     byte ptr [si],#0    ; not the end of the command, but another message such as "disk changed"
        j       kcomm0
kcomm4:
        neg     bp
        mov     tstatus,bp
        mov     tstatus+2,dx
        neg     cx
        mov     tbusy,cx
        sahf
        je      kcomm9              ; CF = 0 from TEST
        stc
kcomm9:
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Lines 7 to 9: reset the KES 20 times, shortest and longest time. What is measured: see kreset
; ---------------------------------------------------------------------------------------------------------------------
t_ready:
        call    minmax0
        mov     cx,#20
ready1:
        push    cx
        call    kreset
        pop     cx
        jb      noanswer
        call    minmax
        loop    ready1
        mov     bx,#10000           ; 0.01 ms
        mov     cx,#0x0602
        br      prrange

noanswer:
        mov     ax,#txt_none
        br      puts

; ---------------------------------------------------------------------------------------------------------------------
; Line 10: 50 commands "read error status": time between the status and BUSY = 0
; ---------------------------------------------------------------------------------------------------------------------
t_busy:
        call    kstatus
        jb      noanswer
        call    minmax0
        mov     cx,#50
busy1:
        push    cx
        call    go
        call    kcommand
        call    slow
        pop     cx
        jb      noanswer
        push    cx
        mov     ax,tbusy
        xor     dx,dx
        call    to_ns
        call    minmax
        pop     cx
        loop    busy1
        mov     bx,#1000            ; us
        mov     cx,#0x0600
        br      prrange

kstatus:                            ; reset the KES and prepare the command "read error status"
        call    kreset
        jb      kstatus9
kerrcmd:
        mov     byte ptr iopb+11,#1
        mov     word ptr iopb+18,#kerror
        mov     iopb+20,ds
        mov     word ptr iopb+22,#12
        clc
kstatus9:
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Line 11: the same command 50 times, but the next start follows directly on the status, without a look at BUSY
; Prints the number of commands without an answer. Three of them are enough
; ---------------------------------------------------------------------------------------------------------------------
t_pause:
        call    kstatus
        jb      noanswer
        mov     word ptr count,#0
        mov     bx,clk              ; limit about 1 s
        mov     ax,limit[bx]
        xor     dx,dx
        mov     bx,#3
        div     bx
        inc     ax
        mov     bx,ax
        mov     di,#50
        mov     si,#cib+3
        call    go
pause1:
        mov     byte ptr [si],#0
        mov     dx,#KESPORT
        mov     al,#1
        out     dx,al
        call    poll1
        jnb     pause2
        inc     word ptr count
        cmp     word ptr count,#3
        jnb     pause3
pause2:
        dec     di
        jne     pause1
pause3:
        call    slow
        mov     ax,#20              ; let the last command end
        call    waitms
        mov     ax,count
        mov     cx,#0x0600
        br      prword

; ---------------------------------------------------------------------------------------------------------------------
; Line 12: read 4 KByte with commands of this program: cylinder 1, side 0
; ---------------------------------------------------------------------------------------------------------------------
t_own:
        call    kreset
        jb      own8
        mov     word ptr iopb+18,#parameters    ; function 0: initialise the drive
        mov     iopb+20,ds
        call    go
        call    kcommand
        call    slow
        jb      own8
        test    al,#0xc0
        jne     own9
        mov     byte ptr iopb+11,#4             ; function 4: read
        mov     word ptr iopb+14,#1             ; cylinder 1
        mov     word ptr iopb+16,#0x0100        ; head 0, sector 1
        call    getbuf
        mov     word ptr iopb+18,#0
        mov     iopb+20,ax
        mov     word ptr iopb+22,#0x1000
        call    go
        call    kcommand
        call    slow
        jb      own8
        test    al,#0xc0
        jne     own9
        mov     cx,#0x0800
        call    cmpdata
        jne     baddata
        mov     ax,tstatus
        mov     dx,tstatus+2
        call    to_ns
        mov     bx,#50000                       ; ms
        call    div32
        mov     bx,#20
        call    divround
        mov     cx,#0x0600
        br      prnum
own8:
        br      noanswer
own9:                                           ; error: print the first two bytes of the error status
        call    kerrcmd
        call    kcommand
        mov     ax,#txt_kes
        call    puts
        mov     ax,kerror
        br      prhex

baddata:                                        ; print the number of wrong words in BP
        mov     ax,bp
        mov     cx,#0x0600
        call    prword
        mov     ax,#txt_bad
        br      puts

getbuf:                                         ; AX = segment for the data from the floppy
        mov     ax,#SEG_SLOW
        cmp     byte ptr clk,#0
        je      getbuf9
        mov     ax,#SEG_FAST
getbuf9:
        ret

cmpdata:                                        ; fast clock: compare CX words with those of the slow clock
        xor     bp,bp                           ; ZF = 1: equal. BP = number of differences
        cmp     byte ptr clk,#0
        je      cmpdata9
        push    ds
        push    es
        mov     ax,#SEG_SLOW
        mov     ds,ax
        mov     ax,#SEG_FAST
        mov     es,ax
        call    cmpwords
        pop     es
        pop     ds
        or      bp,bp
cmpdata9:
        ret

otherrom:                                       ; the addresses in the ROM are not known
        mov     ax,#txt_otherrom
        br      puts

; ---------------------------------------------------------------------------------------------------------------------
; Line 15: kes_reset of the ROM, 20 times. Prints how often the KES answered in time, and the longest duration
; ---------------------------------------------------------------------------------------------------------------------
t_reset:
        cmp     byte ptr romok,#0
        je      otherrom
        call    minmax0
        mov     word ptr count,#0
        mov     cx,#20
reset1:
        push    cx
        call    t1start
        call    go
        call    #KESSEG:#KES_RESET
        call    slow
        jne     reset2
        inc     word ptr count
reset2:
        call    t1get
        xor     dx,dx
        call    minmax
        mov     ax,#100             ; the KES can end its start in peace
        call    waitms
        pop     cx
        loop    reset1
        mov     ax,count
        mov     cx,#0x0600
        call    prword
        mov     ax,vmax             ; 1/153.6 ms = 625/960 * 0.01 ms
        mov     bx,#625
        mul     bx
        mov     bx,#960
        call    divround
        mov     cx,#0x0802
        br      prnum

; ---------------------------------------------------------------------------------------------------------------------
; Lines 13 and 16: kes_open. Finds the format of the floppy and reads the label. It begins with a reset of the KES
; Lines 14 and 17: kes_read. Reads 4 KByte: records 4 to 19, from the FM and from the MFM track
; ---------------------------------------------------------------------------------------------------------------------
t_open:
        cmp     byte ptr romok,#0
        je      otherrom
        mov     bx,#doopen
        call    guard
        jb      hangs
        cmp     word ptr blksize,#0
        je      notready

prtime:                             ; print [ticks] in ms: T / 1228.8 = T * 5 / 6144
        mov     ax,ticks
        mov     dx,ticks+2
        mov     bx,#5
        call    mul32
        mov     bx,#6144
        call    divround
        mov     cx,#0x0600
        br      prnum

notready:
        mov     ax,#txt_notready
        br      puts

hangs:                              ; no end within 8 s, or the routine gave up with INT 3
        mov     ax,#txt_hangs
        cmp     byte ptr broken,#0
        je      hangs9
        mov     ax,#txt_int3
hangs9:
        br      puts

t_read:
        cmp     byte ptr romok,#0
        jne     t_read1
        br      otherrom
t_read1:
        push    clk                 ; open the drive with the slow clock
        mov     word ptr clk,#0
        mov     bx,#doopen
        call    guard
        pop     clk
        jb      hangs
        cmp     word ptr blksize,#0
        je      notready
        mov     bx,#doread
        call    guard
        jb      hangs
        mov     cx,#0x0800
        call    cmpdata
        je      prtime
        br      baddata

doopen:
        push    ax                  ; three words of the caller: the routine changes the first of them
        push    ax
        push    ax
        push    unit
        call    far [drvopen]
        add     sp,#6
        mov     blksize,ax
        ret

doread:
        mov     si,#4
        xor     di,di
doread1:
        push    si
        push    di
        push    unit
        xor     ax,ax
        push    ax
        push    si
        call    getbuf
        push    ax
        push    di
        call    far [drvread]
        pop     di
        pop     si
        add     di,#0x0100
        inc     si
        cmp     si,#20
        jb      doread1
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Watchdog: call BX with the clock under test. Timer 0 interrupts every 53 ms
; Out: [ticks] = duration in 1/1.2288 us. CF = 1: no end within 8 s, or INT 3 ([broken] = 1)
; ---------------------------------------------------------------------------------------------------------------------
guard:
        mov     guardsp,sp
        mov     word ptr periods,#0
        mov     byte ptr broken,#0
        push    es                  ; exchange the vectors 3 and 22H (timer 0)
        xor     ax,ax
        mov     es,ax
        mov     ax,#onint3
        seg     es
        xchg    ax,[0x0c]
        mov     oldvec,ax
        mov     ax,cs
        seg     es
        xchg    ax,[0x0e]
        mov     oldvec+2,ax
        mov     ax,#ontimer
        seg     es
        xchg    ax,[0x88]
        mov     oldvec+4,ax
        mov     ax,cs
        seg     es
        xchg    ax,[0x8a]
        mov     oldvec+6,ax
        pop     es
        mov     al,#0xfb            ; all other interrupts are off
        out     #PIC1,al
        call    t0start
        call    go
        sti
        call    bx
        cli
        clc
guard1:                             ; CF = result, SP = guardsp
        mov     ax,cs
        mov     ds,ax
        cld
        call    slow
        pushf
        call    t0read
        mov     ticks,ax
        mov     ax,periods
        mov     ticks+2,ax
        mov     al,oldmask
        out     #PIC1,al
        mov     al,#0x30            ; stop the timer
        out     #PITCTL,al
        xor     ax,ax               ; old vectors
        mov     es,ax
        mov     ax,oldvec
        seg     es
        mov     [0x0c],ax
        mov     ax,oldvec+2
        seg     es
        mov     [0x0e],ax
        mov     ax,oldvec+4
        seg     es
        mov     [0x88],ax
        mov     ax,oldvec+6
        seg     es
        mov     [0x8a],ax
        push    ds
        pop     es
        popf
        ret

ontimer:                            ; interrupt of timer 0
        push    ax
        seg     cs
        inc     word ptr periods
        mov     al,#0x30            ; next period
        out     #PITCTL,al
        call    pause
        xor     al,al
        out     #CNT0,al
        call    pause
        out     #CNT0,al
        call    pause
        mov     al,#0x20            ; end of the interrupt
        out     #PIC0,al
        seg     cs
        cmp     word ptr periods,#150
        jnb     expired
        pop     ax
        iret

onint3:                             ; kes_read gives up with INT 3 after 5 errors
        seg     cs
        mov     byte ptr broken,#1
expired:                            ; leave the routine
        cli
        mov     ax,cs
        mov     ss,ax
        seg     cs
        mov     sp,guardsp
        stc
        j       guard1

; ---------------------------------------------------------------------------------------------------------------------
; IDE: for both devices the time from the end of the reset until the device is ready, its name and its size. Then the
; identification is read 50 times with the fast clock and compared
; ---------------------------------------------------------------------------------------------------------------------
ide:
        mov     word ptr clk,#2
        mov     byte ptr device,#0xa0
        call    select
        mov     dx,#ISCNT           ; is there a device? Two registers have to keep two values
        mov     al,#0x55
        out     dx,al
        mov     dx,#ISECT
        mov     al,#0xaa
        out     dx,al
        mov     dx,#ISCNT
        in      al,dx
        mov     ah,al
        mov     dx,#ISECT
        in      al,dx
        cmp     ax,#0x55aa
        je      ide1
        mov     ax,#txt_noide
        br      puts
ide1:
        mov     al,#0x30
        call    idedev
        mov     byte ptr device,#0xb0
        mov     al,#0x31
        call    idedev
        mov     byte ptr device,#0xa0

select:                             ; select the device
        mov     dx,#IDHEAD
        mov     al,device
        out     dx,al
wait400:                            ; at least 400 ns, for registers after a command or a selection
        mov     cl,#100
        shr     ah,cl
        ret

idedev:
        push    ax
        mov     ax,#txt_ide
        call    puts
        pop     ax
        call    putc
        mov     ax,#txt_colon
        call    puts
        mov     dx,#ICTL            ; reset of both devices
        mov     al,#6
        out     dx,al
        mov     ax,#2
        call    waitms
        mov     dx,#ICTL
        mov     al,#2
        out     dx,al
        mov     ax,#2               ; the status is valid after 2 ms
        call    waitms
        call    t1start
        mov     word ptr since,#308
        mov     word ptr since+2,#0
        mov     word ptr lasttime,#0
        call    idewait             ; device 0 is selected after the reset
        jb      idenone
        call    select
        call    idewait
        jb      idenone
        mov     di,#idbuf
        call    identify            ; with the slow clock
        jnb     ideok
idenone:
        mov     ax,#txt_nodev
        br      puts

ideok:
        mov     ax,#txt_after
        call    puts
        mov     ax,since            ; 1/153.6 ms = 10/1536 ms
        mov     dx,since+2
        mov     bx,#10
        call    mul32
        mov     bx,#1536
        call    div32
        mov     cx,#0x0100
        call    prnum
        mov     ax,#txt_ms
        call    puts

        mov     di,#idbuf+54+26     ; name: words 27 to 46, high byte first. At most 28 characters, without blanks at the end
        mov     cx,#14
ideok1:
        cmp     word ptr [di],#0x2020
        jne     ideok2
        dec     di
        dec     di
        loop    ideok1
        j       ideok5
ideok2:
        mov     si,#idbuf+54
ideok3:
        lodsw
        xchg    al,ah
        call    putprint
        mov     al,ah
        call    putprint
        loop    ideok3
ideok5:
        mov     ax,#txt_comma
        call    puts
        mov     ax,idbuf+120        ; words 60 and 61: number of sectors. 2048 are 1 MByte
        mov     dx,idbuf+122
        mov     bx,#2048
        call    div32
        mov     cx,#0x0100
        call    prnum
        mov     ax,#txt_mb
        call    puts

        xor     bp,bp
        mov     cx,#50
ideok6:
        push    cx
        mov     di,#idbuf2
        call    go
        call    identify            ; with the fast clock
        call    slow
        mov     cx,#256
        jnb     ideok7
        add     bp,cx               ; no data: all words are wrong
        j       ideok9
ideok7:
        mov     si,#idbuf
        mov     di,#idbuf2
ideok8:
        repe
        cmpsw
        je      ideok9
        inc     bp
        or      cx,cx
        jne     ideok8
ideok9:
        pop     cx
        loop    ideok6
        mov     ax,bp
        mov     cx,#0x0100
        call    prword
        mov     ax,#txt_iderr
        br      puts

idewait:                            ; wait for BSY = 0. CF = 1: still busy 10 s after the reset
        call    t1get               ; add the time since the last call to [since]
        mov     bx,ax
        sub     ax,lasttime
        mov     lasttime,bx
        add     since,ax
        adc     word ptr since+2,#0
        mov     dx,#ICMD
        in      al,dx
        test    al,#0x80
        je      idewait9
        cmp     word ptr since+2,#23
        jb      idewait
        stc
idewait9:
        ret

identify:                           ; command IDENTIFY DEVICE, 256 words to DS:DI. CF = 1: no data
        mov     dx,#ICMD
        mov     al,#0xec
        out     dx,al
        call    wait400
        mov     bx,#16              ; limit: 1 s or more
        xor     cx,cx
identify1:
        in      al,dx
        test    al,#0x80
        je      identify2
        loop    identify1
        dec     bx
        jne     identify1
        stc
        ret
identify2:
        and     al,#0x29            ; device fault, data request, error
        cmp     al,#8
        stc
        jne     identify9
        push    ds
        pop     es
        mov     dx,#IDATA
        mov     cx,#256
        rep
        .byte   0x6d                ; INSW, an instruction of the V30 that the assembler does not know for the 8086
        clc
identify9:
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Shortest and longest time (32 bits). minmax0: begin. minmax: new value DX:AX
; ---------------------------------------------------------------------------------------------------------------------
minmax0:
        mov     ax,#0xffff
        mov     vmin,ax
        mov     vmin+2,ax
        inc     ax
        mov     vmax,ax
        mov     vmax+2,ax
        ret

minmax:
        cmp     dx,vmin+2
        ja      minmax2
        jb      minmax1
        cmp     ax,vmin
        jnb     minmax2
minmax1:
        mov     vmin,ax
        mov     vmin+2,dx
minmax2:
        cmp     dx,vmax+2
        jb      minmax9
        ja      minmax3
        cmp     ax,vmax
        jb      minmax9
minmax3:
        mov     vmax,ax
        mov     vmax+2,dx
minmax9:
        ret

prrange:                            ; print "min - max", both divided by BX. CX as for prnum
        push    bx
        push    cx
        mov     ax,vmin
        mov     dx,vmin+2
        call    divround
        pop     cx
        push    cx
        call    prnum
        mov     ax,#txt_to
        call    puts
        pop     cx
        pop     bx
        push    cx
        mov     ax,vmax
        mov     dx,vmax+2
        call    divround
        pop     cx
        mov     ch,#1
        j       prnum

; ---------------------------------------------------------------------------------------------------------------------
; Arithmetic with 32 bits
; div32: DX:AX = DX:AX / BX, remainder in CX. divround: the same, rounded. mul32: DX:AX = DX:AX * BX, changes CX
; ---------------------------------------------------------------------------------------------------------------------
divround:
        mov     cx,bx
        shr     cx,#1
        add     ax,cx
        adc     dx,#0
div32:
        mov     cx,ax
        mov     ax,dx
        xor     dx,dx
        div     bx
        xchg    ax,cx
        div     bx
        xchg    cx,dx
        ret

mul32:
        mov     cx,dx
        mul     bx
        xchg    ax,cx
        push    dx
        mul     bx
        pop     dx
        add     dx,ax
        mov     ax,cx
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Output. putc and tab keep all registers except for AX, the others also SI, DI and BP
; ---------------------------------------------------------------------------------------------------------------------
putprint:                           ; print AL if it is a printable character
        cmp     al,#0x20
        jb      putc9
        cmp     al,#0x7f
        jnb     putc9
putc:
        push    ax
        call    #CO_SEG:#CO_OFF     ; takes the character from the stack, keeps all registers
        inc     byte ptr col
putc9:
        ret

newline:
        mov     al,#13
        call    putc
        mov     al,#10
        call    putc
        mov     byte ptr col,#0
        ret

puts:                               ; print the text AX, its end is 0. 10 = new line
        push    si
        mov     si,ax
puts1:
        lodsb
        or      al,al
        je      puts9
        cmp     al,#10
        je      puts2
        call    putc
        j       puts1
puts2:
        call    newline
        j       puts1
puts9:
        pop     si
        ret

tab:                                ; print blanks, at least one, up to column AL
        push    ax
        mov     al,#0x20
        call    putc
        pop     ax
        cmp     col,al
        jb      tab
        ret

prword:                             ; print AX, CX as for prnum
        xor     dx,dx

prnum:                              ; print DX:AX. CH = width, filled with blanks. CL = digits behind the point
        push    si
        push    di
        mov     width,ch
        mov     digits,cl
        mov     di,#numend
        mov     bx,#10
prnum1:
        call    div32
        add     cl,#0x30
        dec     di
        mov     [di],cl
        dec     byte ptr width
        dec     byte ptr digits
        jne     prnum2
        dec     di
        mov     byte ptr [di],#0x2e
        dec     byte ptr width
        j       prnum1              ; a digit has to stand before the point
prnum2:
        jns     prnum1              ; the point comes later
        mov     cx,ax
        or      cx,dx
        jne     prnum1
        j       prnum4
prnum3:
        mov     al,#0x20
        call    putc
        dec     byte ptr width
prnum4:
        cmp     byte ptr width,#0
        jg      prnum3
prnum5:
        mov     al,[di]
        call    putc
        inc     di
        cmp     di,#numend
        jne     prnum5
        pop     di
        pop     si
        ret

prhex:                              ; print AX as 4 hexadecimal digits
        mov     cx,#4
prhex1:
        push    cx
        mov     cl,#4
        rol     ax,cl
        push    ax
        and     al,#15
        add     al,#0x30
        cmp     al,#0x3a
        jb      prhex2
        add     al,#7
prhex2:
        call    putc
        pop     ax
        pop     cx
        loop    prhex1
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Texts
; ---------------------------------------------------------------------------------------------------------------------
txt_title:
        .byte   10
        .ascii  "V30IDE MEASURING FLOPPY 1.0, 2026-12-23, STARTED FROM F"
        .byte   0
txt_8086:
        .ascii  "No V30 found, this program needs one."
        .byte   10,0
txt_head:
        .ascii  "                                               SLOW CLOCK      FAST CLOCK"
        .byte   10,0
txt_clock:
        .ascii  " 1 CPU clock (MHz)"
        .byte   0
txt_loop:
        .ascii  " 2 2000H turns of LOOP in the RAM (ms)"
        .byte   0
txt_wait:
        .ascii  " 3 Wait loop of the ROM for 20 ms (ms)"
        .byte   0
txt_chips:
        .ascii  " 4 Errors of PIT, PPI, PIC, USART"
        .byte   0
txt_rom:
        .ascii  " 5 Errors of the EPROMs"
        .byte   0
txt_ram:
        .ascii  " 6 Errors of the RAM"
        .byte   0
txt_ready:
        .ascii  " 7 KES ready after a reset (ms)"
        .byte   0
txt_long:
        .ascii  " 8 KES ready after a long reset (ms)"
        .byte   0
txt_late:
        .ascii  " 9 KES answer 100 ms after a reset (ms)"
        .byte   0
txt_busy:
        .ascii  "10 KES from status to BUSY = 0 (us)"
        .byte   0
txt_pause:
        .ascii  "11 KES commands lost without a pause"
        .byte   0
txt_own:
        .ascii  "12 Own driver: read 4 KByte (ms)"
        .byte   0
txt_open2:
        .ascii  "13 ROM driver with longer limit: open (ms)"
        .byte   0
txt_read2:
        .ascii  "14 ROM driver with longer limit: read (ms)"
        .byte   0
txt_reset:
        .ascii  "15 ROM: KES resets ok of 20, time (ms)"
        .byte   0
txt_open:
        .ascii  "16 ROM: open the drive (ms)"
        .byte   0
txt_read:
        .ascii  "17 ROM: read 4 KByte (ms)"
        .byte   0
txt_ide:
        .ascii  "IDE "
        .byte   0
txt_colon:
        .ascii  ": "
        .byte   0
txt_after:
        .ascii  "ready after "
        .byte   0
txt_ms:
        .ascii  " ms, "
        .byte   0
txt_comma:
        .ascii  ", "
        .byte   0
txt_mb:
        .ascii  " MByte, "
        .byte   0
txt_iderr:
        .ascii  " errors"
        .byte   10,0
txt_nodev:
        .ascii  "no device"
        .byte   10,0
txt_noide:
        .ascii  "No IDE device found"
        .byte   10,0
txt_end:
        .ascii  "Ready. Please take a photo of the screen."
        .byte   0
txt_none:
        .ascii  "no answer"
        .byte   0
txt_notready:
        .ascii  "not ready"
        .byte   0
txt_hangs:
        .ascii  "hangs"
        .byte   0
txt_int3:
        .ascii  "read error"
        .byte   0
txt_otherrom:
        .ascii  "other ROM"
        .byte   0
txt_kes:
        .ascii  "error "
        .byte   0
txt_bad:
        .ascii  " wrong"
        .byte   0
txt_to:
        .ascii  " - "
        .byte   0

; ---------------------------------------------------------------------------------------------------------------------
; Data
; ---------------------------------------------------------------------------------------------------------------------
        .even
ccbinit:                            ; CCB, 16 bytes
        .byte   1,0xff              ; always 1, BUSY
        .word   cib+4               ; pointer to the CIB (to its fifth byte)
        .word   PROGSEG
        .word   0
        .byte   1,0
        .word   ccb+14              ; pointer to the control pointer
        .word   PROGSEG
        .word   4                   ; control pointer
        .byte   0,0,0,0             ; CIB, 16 bytes: status at +1, semaphore of the status at +3
        .byte   0,0,0,0
        .word   iopb                ; pointer to the IOPB
        .word   PROGSEG
        .word   0,0

parameters:                         ; drive parameters: 80 cylinders, 2 heads, 16 sectors of 256 bytes, MFM
        .byte   0x50,0,0,2,0x10,0,1,1

romcheck:                           ; offset in the ROM and expected word
        .word   ROM_WAIT,0x5153
        .word   ROM_RETF,0x55cb
        .word   0x50d0+KES_OPEN,0x8b55
        .word   0x50d0+KES_READ,0x8b55
        .word   0x50d0+KES_RESET,0x8b55
        .word   0x50d0+KES_LIMIT,0x00c8

drvopen:                            ; routines of the driver under test
        .word   KES_OPEN,KESSEG
drvread:
        .word   KES_READ,KESSEG

clk:    .word   0                   ; clock under test: 0 slow, 2 fast (index of the following words)
over0:  .word   0,0                 ; duration of the clock switch in 1/1.2288 us
turn:   .word   0,0                 ; duration of one turn of poll0 and poll1 in ns
limit:  .word   0,0                 ; number of 65536 turns in 3 s
setup:  .word   0,0,0,0             ; duration of kblocks in ns
count:  .word   0
isfast: .byte   1                   ; 1: the fast clock may be on
mode:   .byte   0                   ; kind of reset for the KES, see kreset
romok:  .byte   0                   ; 1: this is the ROM V1.1
broken: .byte   0                   ; 1: INT 3 inside the watchdog
device: .byte   0                   ; IDE: value for the device/head register
usart:  .byte   0
col:    .byte   0                   ; column on the screen
width:  .byte   0
digits: .byte   0
one:    .byte   1
        .blkb   12                  ; digits of a number
numend:
progend:

; ---------------------------------------------------------------------------------------------------------------------
; Variables without a value at the start, behind the end of the file
; ---------------------------------------------------------------------------------------------------------------------
ccb         =   (progend+15)/16*16
cib         =   ccb+16
iopb        =   ccb+32
kerror      =   ccb+64              ; error status of the KES, 12 bytes
unit        =   ccb+80
oldss       =   ccb+82
oldsp       =   ccb+84
oldfl       =   ccb+86
oldmask     =   ccb+88
oldvec      =   ccb+90              ; 4 words
vmin        =   ccb+98
vmax        =   ccb+102
tstatus     =   ccb+106
tbusy       =   ccb+110
blksize     =   ccb+112
guardsp     =   ccb+114
periods     =   ccb+116
ticks       =   ccb+118
since       =   ccb+122
lasttime    =   ccb+126
idbuf       =   ccb+128             ; identification of an IDE device
idbuf2      =   ccb+640
