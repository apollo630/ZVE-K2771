; Timer test floppy for the A7100_V30IDE
;
; Description:
; - Starts from a floppy drive like an operating system, compares the three timers of the PIT 8253 again and again, and
;   returns to the monitor after about 60 s. RESET stops it earlier.
; - Purpose: show that the timer error of the self test comes from the order of the accesses. Version 1.1 has shown on
;   2026-12-25 that the timers count correctly, but that the PIT on the card holds only one value at a time. This version
;   compares two ways to read the timers: ALL = latch all three timers, then read them (ROM V2.3 to V2.5), and
;   ONE = latch and read one timer after the other (since ROM V2.6).
; - One run: start all timers, then read them 9 times at intervals of about 1 ms. 250 runs for each row of the table.
; - README.md in this folder explains the output. Nothing is written to a floppy or to an IDE device.
;
; Assembler: as86 (Ubuntu package bin86). Build: ./build.sh
; ---------------------------------------------------------------------------------------------------------------------

PROGSEG     =   0x1000              ; the program, its variables and its stack

KESSEG      =   0xfd0d              ; segment of the KES driver in the ROM
KES_READ    =   0x0381              ; kes_read (far): unit, record (2 words), address of the buffer (2 words)
CO_SEG      =   0xfffb              ; character output of the monitor (far): character on the stack
CO_OFF      =   0x0020

; Ports of the ZVE
PIC1        =   0xc2                ; mask of the interrupt controller
PPIA        =   0xc8                ; bit 4 = clock (0 fast, 1 slow), bit 5 = soft reset
PPICTL      =   0xce
CNT0        =   0xd0                ; 1.2288 MHz. Timer 1: port D2, 153.6 kHz. Timer 2: port D4, 1.2288 MHz
CNT2        =   0xd4
PITCTL      =   0xd6

ROUNDS      =   3                   ; rounds of 4 rows
RUNS        =   250                 ; runs for each row
SAMPLES     =   9                   ; the last one is only used to judge the one before
RUNSIZE     =   SAMPLES*6           ; bytes of one run: 9 times the timers 0, 1, 2
LIMIT2      =   3                   ; allowed difference between the timers 2 and 0: two unrelated clocks, +/- 1 or 2
LIMIT1      =   12                  ; timer 1 has steps of 8
REST        =   16                  ; see round_wait

; Memory behind the program
samples     =   0x2000              ; RUNS * RUNSIZE bytes
firsts      =   0x6000              ; RUNS words
histogram   =   0x6400              ; 1024 words: errors with the size -512 to 511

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
        .ascii  "V30TIMER  "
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
        mov     ss,bx
        mov     sp,#0xfffe
        in      al,#PPIA
        mov     oldclk,al
        call    slow                ; isfast is 1 at the start, so this always sets the slow clock
        in      al,#PIC1
        mov     oldmask,al
        mov     al,#0xff            ; no interrupts from the timers
        out     #PIC1,al

        mov     ax,#txt_title
        call    puts

round:
        mov     word ptr way,#0
round_way:
        call    measure
        mov     ax,rounds           ; start of the round in seconds
        mov     cx,#20
        mul     cx
        mov     cx,#3
        call    prword
        mov     al,#4
        call    tab
        mov     bx,way
        mov     ax,txt_ways[bx]
        call    puts
        mov     word ptr pair,#0
        mov     al,#13
        call    judge
        mov     word ptr pair,#2
        mov     al,#46
        call    judge
        call    newline
        inc     word ptr way
        inc     word ptr way
        cmp     word ptr way,#8
        jb      round_way

        inc     word ptr rounds
        cmp     word ptr rounds,#ROUNDS
        jnb     result
        mov     dx,#REST            ; rest of the 20 s: turns of 65536 LOOP with the slow clock, 0.284 s each
round_wait:
        xor     cx,cx
round_wait1:
        loop    round_wait1
        dec     dx
        jne     round_wait
        j       round

; ---------------------------------------------------------------------------------------------------------------------
; The first run with an error for each of the four rows: size of the difference in all samples, values of the timers
; ---------------------------------------------------------------------------------------------------------------------
result:
        mov     word ptr way,#0
result_way:
        call    example
        cmp     word ptr [di],#0
        je      result_next
        push    di
        mov     bx,way
        mov     ax,txt_ways[bx]
        call    puts
        mov     al,#10
        call    tab
        pop     si
        lodsw                       ; pair + 1
        mov     bx,ax
        dec     bx
        mov     ax,txt_pairs[bx]
        call    puts
        mov     cx,#SAMPLES
result_value:
        lodsw
        push    cx
        mov     cx,#5
        call    print
        pop     cx
        loop    result_value
        mov     ax,#txt_at
        call    puts
        lodsw
        mov     cx,#1
        call    print
        mov     al,#0x3a
        call    putc
        mov     cx,#3
result_raw:
        mov     al,#0x20
        call    putc
        lodsw
        push    cx
        call    prhex
        pop     cx
        loop    result_raw
        call    newline
result_next:
        inc     word ptr way
        inc     word ptr way
        cmp     word ptr way,#8
        jb      result_way
        mov     ax,#txt_all         ; all errors of both ways to read the timers
        call    puts
        mov     ax,totals
        mov     cx,#1
        call    prword
        mov     ax,#txt_one
        call    puts
        mov     ax,totals+2
        mov     cx,#1
        call    prword
        call    newline

; ---------------------------------------------------------------------------------------------------------------------
; Back to the monitor through the vector of INT 3, as the IDE boot loader does it
; ---------------------------------------------------------------------------------------------------------------------
exit:
        cli
        call    slow
        mov     al,#0x30            ; stop the timers 0 and 1
        out     #PITCTL,al
        call    pause
        mov     al,#0x70
        out     #PITCTL,al
        call    pause
        mov     al,#0xb6            ; timer 2: clock of the USART for the keyboard, 9600 baud * 16
        out     #PITCTL,al
        call    pause
        mov     al,#8
        out     #CNT2,al
        call    pause
        xor     al,al
        out     #CNT2,al
        call    pause
        mov     al,oldmask
        out     #PIC1,al
        test    byte ptr oldclk,#0x10
        jne     exit_slow
        mov     word ptr clk,#2     ; the clock as before
        call    go
exit_slow:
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
; 250 runs. [way] = 0 and 2: latch all timers, then read them. 4 and 6: latch and read one timer after the other.
; 0 and 4: slow clock, 2 and 6: 15 MHz
; ---------------------------------------------------------------------------------------------------------------------
measure:
        mov     di,#samples
        mov     word ptr runs,#RUNS
        mov     word ptr clk,#0
        test    byte ptr way,#2
        je      measure_run
        mov     word ptr clk,#2
        call    go                  ; stays on
measure_run:
        mov     dx,#CNT0
        xor     si,si
measure_mode:
        mov     al,ctl[si]
        or      al,#0x30            ; mode 0, low and high byte
        out     #PITCTL,al
        call    pause
        inc     si
        cmp     si,#3
        jb      measure_mode
measure_start:
        xor     al,al               ; from 0 = 65536 downwards
        out     dx,al
        call    pause
        out     dx,al
        call    pause
        inc     dx
        inc     dx
        cmp     dx,#CNT2
        jbe     measure_start
        mov     bp,#SAMPLES
measure_sample:
        mov     bx,way
        mov     cx,waits[bx]        ; about 1 ms
measure_wait:
        loop    measure_wait
        xor     si,si
        cmp     bx,#4
        jnb     measure_one
measure_latch:
        mov     al,ctl[si]          ; keep the values of all timers for reading
        out     #PITCTL,al
        call    pause
        inc     si
        cmp     si,#3
        jb      measure_latch
        mov     dx,#CNT0
measure_get:
        in      al,dx
        mov     ah,al
        call    pause
        in      al,dx
        call    pause
        xchg    al,ah
        stosw
        inc     dx
        inc     dx
        cmp     dx,#CNT2
        jbe     measure_get
        j       measure_next
measure_one:
        mov     dx,#CNT0
measure_one_timer:
        mov     al,ctl[si]          ; keep the value of this timer and read it at once
        out     #PITCTL,al
        call    pause
        in      al,dx
        mov     ah,al
        call    pause
        in      al,dx
        call    pause
        xchg    al,ah
        stosw
        inc     dx
        inc     dx
        inc     si
        cmp     si,#3
        jb      measure_one_timer
measure_next:
        dec     bp
        jne     measure_sample
        dec     word ptr runs
        je      measure_end
        br      measure_run
measure_end:
        br      slow

; ---------------------------------------------------------------------------------------------------------------------
; Judge the runs for one pair of timers and print the result. AL = column. [pair] = 0: timers 2 and 0, 2: 1 and 0
; The usual difference is the median of the first samples. A sample is wrong if it differs by more than the limit:
;   START  from the first sample on
;   JUMP   only in this sample, the next one is right again: a wrong value was read
;   STEP   from this sample on: a timer has lost or gained clocks
; ---------------------------------------------------------------------------------------------------------------------
judge:
        push    ax
        mov     di,#histogram
        mov     cx,#1024
        xor     ax,ax
        rep
        stosw
        mov     counts,ax
        mov     counts+2,ax
        mov     counts+4,ax
        mov     usual,ax
        mov     level,ax

        mov     si,#samples         ; first samples, sorted while they are inserted
        mov     bx,#firsts
judge_first:
        call    delta
        mov     di,bx
judge_sort:
        cmp     di,#firsts
        je      judge_insert
        mov     dx,-2[di]
        cmp     dx,ax
        jle     judge_insert
        mov     [di],dx
        dec     di
        dec     di
        j       judge_sort
judge_insert:
        mov     [di],ax
        inc     bx
        inc     bx
        add     si,#RUNSIZE
        cmp     bx,#firsts+2*RUNS
        jb      judge_first
        mov     ax,firsts+RUNS/2*2
        mov     usual,ax

        mov     si,#samples
judge_run:
        mov     word ptr level,#0
        mov     word ptr number,#0
judge_sample:
        call    delta               ; AX = difference to the expected value
        call    wrong
        jnb     judge_next
        mov     bx,ax               ; BX = size of the error
        add     si,#6
        call    delta
        sub     si,#6
        mov     di,#2               ; JUMP: the next sample is right
        call    wrong
        jnb     judge_count
        mov     di,#0               ; START
        cmp     word ptr number,#0
        je      judge_level
        mov     di,#4               ; STEP
judge_level:
        add     level,bx
judge_count:
        inc     word ptr counts[di]
        call    keep
        cmp     bx,#-512
        jge     judge_low
        mov     bx,#-512
judge_low:
        cmp     bx,#511
        jle     judge_high
        mov     bx,#511
judge_high:
        shl     bx,#1
        inc     word ptr histogram+1024[bx]
judge_next:
        add     si,#6
        inc     word ptr number
        cmp     word ptr number,#SAMPLES-1
        jb      judge_sample
        add     si,#6               ; the last sample
        cmp     si,#samples+RUNS*RUNSIZE
        jb      judge_run

        mov     ax,counts
        add     ax,counts+2
        add     ax,counts+4
        mov     bx,way
        shr     bx,#1
        and     bl,#2
        add     totals[bx],ax
        pop     ax                  ; print the three numbers and the two most frequent sizes
        push    ax
        call    tab
        mov     ax,counts
        mov     cx,#5
        call    prword
        mov     ax,counts+2
        mov     cx,#5
        call    prword
        mov     ax,counts+4
        mov     cx,#5
        call    prword
        pop     ax
        add     al,#16
        call    often
        add     al,#9
often:                              ; print the most frequent size at column AL and remove it. Keeps AX
        push    ax
        call    tab
        xor     dx,dx               ; DX = number, DI = place
        mov     si,#histogram
often_next:
        lodsw
        cmp     ax,dx
        jbe     often_less
        mov     dx,ax
        mov     di,si
often_less:
        cmp     si,#histogram+2048
        jb      often_next
        or      dx,dx
        je      often_end
        dec     di
        dec     di
        mov     word ptr [di],#0
        mov     ax,di
        sub     ax,#histogram+1024
        sar     ax,#1
        push    dx
        jle     often_sign
        push    ax
        mov     al,#0x2b
        call    putc
        pop     ax
often_sign:
        mov     cx,#1
        call    print
        mov     al,#0x2a
        call    putc
        pop     ax
        mov     cx,#1
        call    prword
often_end:
        pop     ax
        ret

; Difference of the sample at SI for [pair], without the usual one and [level]. The timers count down. Changes AX, DX
delta:
        mov     ax,[si]             ; timer 0
        mov     dx,4[si]            ; timer 2
        cmp     word ptr pair,#0
        je      delta_pair
        mov     dx,2[si]            ; timer 1 has one eighth of the frequency
        shl     dx,#1
        shl     dx,#1
        shl     dx,#1
delta_pair:
        sub     ax,dx
        sub     ax,usual
        sub     ax,level
        ret

; CF = 1: AX is larger than the limit for [pair]. Changes DX
wrong:
        mov     dx,#LIMIT2
        cmp     word ptr pair,#0
        je      wrong_pair
        mov     dx,#LIMIT1
wrong_pair:
        push    ax
        or      ax,ax
        jns     wrong_compare
        neg     ax
wrong_compare:
        cmp     dx,ax
        pop     ax
        ret

; DI = place of the example for [way]: pair + 1 (0 = no example), 9 differences, number of the wrong sample, 3 values
example:
        mov     ax,way
        mov     cx,#14
        mul     cx
        mov     di,ax
        add     di,#examples
        ret

; Keep the run with the wrong sample at SI if it is the first one for [way]. Keeps BX and SI
keep:
        push    bx
        push    si
        push    level
        call    example
        cmp     word ptr [di],#0
        jne     keep_end
        mov     ax,pair
        inc     ax
        stosw
        mov     word ptr level,#0
        push    si
        mov     ax,number
        mov     cx,#6
        mul     cx
        sub     si,ax
        mov     cx,#SAMPLES
keep_next:
        call    delta
        cmp     ax,#999             ; no more than 3 digits, otherwise the line is too long
        jle     keep_low
        mov     ax,#999
keep_low:
        cmp     ax,#-999
        jge     keep_high
        mov     ax,#-999
keep_high:
        stosw
        add     si,#6
        loop    keep_next
        pop     si
        mov     ax,number
        stosw
        movsw
        movsw
        movsw
keep_end:
        pop     level
        pop     si
        pop     bx
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Clock switch: bit 4 of port A of the PPI
; The mode word 84H makes port A an output and clears it, this selects the fast clock at once. 94H makes it an input
; again, and a resistor on the V30IDE board keeps the level. Bit 5 has to stay 0 (soft reset).
; go: clock under test. slow: slow clock. Both keep all registers and flags.
; ---------------------------------------------------------------------------------------------------------------------
go:
        pushf
        cmp     word ptr clk,#0
        je      go9
        push    ax
        mov     byte ptr isfast,#1
        mov     al,#0x84
        out     #PPICTL,al
        call    pause
        mov     al,#0x94
        out     #PPICTL,al
        call    pause
        mov     al,#9               ; PC4 = 1 as in the monitor; every mode word clears port C
        out     #PPICTL,al
        pop     ax
go9:
        popf
        ret

slow:
        pushf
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
        mov     al,#9
        out     #PPICTL,al
        mov     byte ptr isfast,#0
        pop     ax
slow9:
        popf
pause:                              ; pause between two accesses to a chip: CALL and RET take about 3 us at 15 MHz
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Output through the monitor
; ---------------------------------------------------------------------------------------------------------------------
putc:
        push    ax
        call    #CO_SEG:#CO_OFF     ; takes the character from the stack, keeps all registers
        inc     byte ptr col
        ret

newline:
        mov     al,#13
        call    putc
        mov     al,#10
        call    putc
        mov     byte ptr col,#0
        ret

tab:                                ; print blanks up to column AL
        cmp     col,al
        jnb     tab_end
        push    ax
        mov     al,#0x20
        call    putc
        pop     ax
        j       tab
tab_end:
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

print:                              ; print AX as a decimal number with a sign. CX = width, filled with blanks
        mov     byte ptr minus,#0
        or      ax,ax
        jns     prword1
        neg     ax
        inc     byte ptr minus
        j       prword1
prword:                             ; the same without a sign
        mov     byte ptr minus,#0
prword1:
        push    di
        mov     bx,#10
        mov     di,#numend
prword2:
        xor     dx,dx
        div     bx
        add     dl,#0x30
        dec     di
        mov     [di],dl
        dec     cx
        or      ax,ax
        jne     prword2
        cmp     byte ptr minus,#0
        je      prword3
        dec     di
        mov     byte ptr [di],#0x2d
        dec     cx
prword3:
        or      cx,cx
        jle     prword4
        dec     di
        mov     byte ptr [di],#0x20
        dec     cx
        j       prword3
prword4:
        mov     ax,di
        call    puts
        pop     di
        ret

prhex:                              ; print AX as 4 hexadecimal digits
        mov     cx,#4
prhex1:
        rol     ax,#1
        rol     ax,#1
        rol     ax,#1
        rol     ax,#1
        push    ax
        and     al,#0x0f
        cmp     al,#10
        jb      prhex2
        add     al,#7
prhex2:
        add     al,#0x30
        call    putc
        pop     ax
        loop    prhex1
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Texts and data
; ---------------------------------------------------------------------------------------------------------------------
txt_title:
        .ascii  "TIMER TEST 1.2 FOR THE A7100_V30IDE: READING THE TIMERS 0, 1, 2. STOP = RESET"
        .byte   10
        .ascii  "ALL = LATCH ALL TIMERS, THEN READ THEM. ONE = LATCH AND READ ONE BY ONE"
        .byte   10
        .ascii  "250 RUNS IN EACH ROW. NUMBER OF ERRORS, THEN SIZE*NUMBER, SIZE IN 1/1.2288 us"
        .byte   10
        .ascii  "             TIMER 2 AGAINST 0                TIMER 1 AGAINST 0"
        .byte   10
        .ascii  "  s          START JUMP STEP                  START JUMP STEP"
        .byte   10,0
txt_ways:
        .word   txt_all_slow,txt_all_fast,txt_one_slow,txt_one_fast
txt_all_slow:
        .asciz  "ALL SLOW"
txt_all_fast:
        .asciz  "ALL 15MHz"
txt_one_slow:
        .asciz  "ONE SLOW"
txt_one_fast:
        .asciz  "ONE 15MHz"
txt_pairs:
        .word   txt_pair2,txt_pair1
txt_pair2:
        .asciz  "2-0"
txt_pair1:
        .asciz  "1-0"
txt_at:
        .asciz  " AT "
txt_all:
        .asciz  ">>> ERRORS WITH ALL: "
txt_one:
        .asciz  ", WITH ONE: "

ctl:    .byte   0,0x40,0x80         ; mode words of the timers
        .even
waits:  .word   230,715,230,715     ; turns of LOOP for about 1 ms
clk:    .word   0                   ; clock for "go": 0 slow, 2 fast
rounds: .word   0
totals: .word   0,0                 ; errors with ALL and ONE
examples:
        .word   0,0,0,0,0,0,0,0,0,0,0,0,0,0
        .word   0,0,0,0,0,0,0,0,0,0,0,0,0,0
        .word   0,0,0,0,0,0,0,0,0,0,0,0,0,0
        .word   0,0,0,0,0,0,0,0,0,0,0,0,0,0
isfast: .byte   1                   ; 1: the fast clock may be on
oldclk: .byte   0
col:    .byte   0                   ; column on the screen
minus:  .byte   0
        .blkb   8                   ; digits of a number
numend: .byte   0
progend:
IF * > 0x1f00
FAIL
ENDIF

; ---------------------------------------------------------------------------------------------------------------------
; Variables without a value at the start, behind the end of the file
; ---------------------------------------------------------------------------------------------------------------------
way         =   (progend+15)/16*16
runs        =   way+2
pair        =   way+4
counts      =   way+6               ; START, JUMP, STEP
usual       =   way+12              ; median of the first samples
level       =   way+14              ; size of the errors that stay
number      =   way+16              ; number of the sample
oldss       =   way+18
oldsp       =   way+20
oldfl       =   way+22
oldmask     =   way+24
