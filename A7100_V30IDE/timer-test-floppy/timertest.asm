; Timer test floppy for the A7100_V30IDE
;
; Description:
; - Starts from a floppy drive like an operating system, tests the timer chip (PIT 8253) again and again with the slow
;   clock and at 15 MHz, and returns to the monitor after 2 minutes. RESET stops it earlier.
; - Purpose: find out why the self test reports a timer error after a cold start. Does a single access fail (writing or
;   reading), or does a timer count wrong? Which timer? Only at 15 MHz? Does the error vanish while the card gets warm?
; - Every row of the table is one round of tests, one round starts every 15 s. README.md in this folder explains it.
; - Nothing is written to a floppy or to an IDE device.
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

ROUNDS      =   8                   ; rows of the table
ACCESSES    =   999                 ; tests of the access in one round, for each timer and clock
COUNTS      =   250                 ; tests of counting in one round, for each clock
REST        =   24                  ; see round_wait
LIM0S       =   96                  ; largest difference between the written number and the value, ticks (simulation: 48 and 40)
LIM0F       =   96
LIM1S       =   12                  ; timer 1 (simulation: 6 and 5)
LIM1F       =   12
EXAMPLES    =   4                   ; errors that are shown with their values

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
        mov     di,#errors          ; no errors in this round
        mov     cx,#18
        xor     ax,ax
        rep
        stosw

        mov     word ptr clk,#0
        call    test_access
        call    test_count
        mov     word ptr clk,#2
        call    test_access
        call    test_count

        mov     ax,rounds           ; start of the round in seconds
        mov     cx,#15
        mul     cx
        mov     cx,#0x0300
        call    prword
        mov     bx,#errors
        mov     bp,#totals
round_number:
        mov     ax,[bx]
        seg     ds
        add     [bp],ax
        mov     cx,#0x0400
        push    bx
        call    prword
        pop     bx
        inc     bp
        inc     bp
        inc     bx
        inc     bx
        cmp     bx,#errors+18       ; a blank between the two clocks
        jne     round_same
        mov     al,#0x20
        call    putc
round_same:
        cmp     bx,#errors+36
        jb      round_number
        call    newline

        inc     word ptr rounds
        cmp     word ptr rounds,#ROUNDS
        jnb     result
        mov     dx,#REST            ; rest of the 15 s: turns of 65536 LOOP with the slow clock, 0.284 s each
round_wait:
        xor     cx,cx
round_wait1:
        loop    round_wait1
        dec     dx
        jne     round_wait
        br      round

; ---------------------------------------------------------------------------------------------------------------------
; Result: totals, one line for each clock, values of the first errors
; ---------------------------------------------------------------------------------------------------------------------
result:
        mov     ax,#txt_sum
        call    puts
        mov     bx,#totals
        call    judge
        mov     ax,#txt_sum15
        call    puts
        mov     bx,#totals+18
        call    judge

        mov     si,#examples
        mov     cx,used
        jcxz    exit
        push    cx
        mov     ax,#txt_examples
        call    puts
        pop     cx
result_example:
        push    cx
        lodsw                       ; clock
        mov     bx,ax
        mov     ax,txt_clocks[bx]
        call    puts
        lodsw                       ; timer
        add     al,#0x30
        call    putc
        mov     ax,#txt_written
        call    puts
        lodsw
        call    prhex
        mov     ax,#txt_read
        call    puts
        lodsw
        call    prhex
        mov     ax,#txt_again
        call    puts
        lodsw
        call    prhex
        call    newline
        pop     cx
        loop    result_example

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
; Print the judgement for the nine numbers at BX: write, read, count for the timers 0, 1, 2
; ---------------------------------------------------------------------------------------------------------------------
judge:
        mov     ax,[bx]             ; accesses
        or      ax,2[bx]
        or      ax,4[bx]
        or      ax,6[bx]
        or      ax,8[bx]
        or      ax,10[bx]
        mov     dx,12[bx]           ; counting
        or      dx,14[bx]
        or      dx,16[bx]
        mov     bx,ax
        or      bx,dx
        mov     cx,#txt_good
        je      judge_print
        mov     cx,#txt_access
        or      dx,dx
        je      judge_print
        mov     cx,#txt_count
        or      ax,ax
        je      judge_print
        mov     cx,#txt_both
judge_print:
        mov     ax,cx
        br      puts

; ---------------------------------------------------------------------------------------------------------------------
; Test of the access with the clock under test: load a timer with changing numbers, keep the value, read it at once.
; It must be a little smaller than the number. If not, the timer is read once more with the slow clock: if this value
; is right, the reading was wrong, otherwise the writing.
; ---------------------------------------------------------------------------------------------------------------------
test_access:
        mov     word ptr timer,#0
access_timer:
        mov     cx,#ACCESSES
        call    go
access_next:
        mov     ax,#0x9e37          ; another number each time
        mul     cx
        or      ax,#0x0400
        mov     bx,ax               ; BX = number
        mov     si,timer
        mov     ah,ctl[si]          ; AH = mode word without the mode
        mov     dx,si
        shl     dx,#1
        add     dx,#CNT0            ; DX = port of the timer
        mov     al,ah
        or      al,#0x30            ; mode 0, low and high byte
        out     #PITCTL,al
        call    pause
        mov     al,bl
        out     dx,al
        call    pause
        mov     al,bh
        out     dx,al
        mov     di,cx
        mov     si,clk
        mov     cx,settle[si]
access_wait:                        ; the 8253 shows the new number only after one or two periods of its clock
        loop    access_wait
        mov     cx,di
        call    latch               ; AX = value
        mov     di,bx
        sub     di,ax
        mov     si,timer            ; largest difference for this timer and clock
        add     si,si
        add     si,si
        add     si,clk
        cmp     di,limits[si]
        ja      access_bad
access_good:
        loop    access_next
        call    slow
        inc     word ptr timer
        cmp     word ptr timer,#3
        jb      access_timer
        ret

access_bad:
        mov     value,ax
        call    slow
        mov     si,timer
        mov     ah,ctl[si]
        call    latch
        mov     value2,ax
        mov     bp,#3               ; index of the error: 3 to 5 = reading, 0 to 2 = writing
        call    access_near
        jb      access_count
        xchg    al,ah               ; a lost read exchanges the two bytes of all following ones
        call    access_near
        jb      access_count
        xor     bp,bp
access_count:
        add     bp,timer
        call    count_error
        mov     ax,used             ; keep the values of the first errors
        cmp     ax,#EXAMPLES
        jnb     access_kept
        inc     word ptr used
        mov     si,cx
        mov     dx,#10
        mul     dx
        mov     cx,si
        mov     di,ax
        add     di,#examples
        mov     ax,clk
        stosw
        mov     ax,timer
        stosw
        mov     ax,bx
        stosw
        mov     ax,value
        stosw
        mov     ax,value2
        stosw
access_kept:
        call    go
        br      access_good

access_near:                        ; CF = 1: AX is the number BX or up to 1FF smaller
        push    bx
        sub     bx,ax
        cmp     bx,#0x0200
        pop     bx
        ret

; AH = number of the timer * 40H, DX = its port. Out: AX = its value
latch:
        mov     al,ah
        out     #PITCTL,al
        call    pause
        in      al,dx
        mov     ah,al
        call    pause
        in      al,dx
        xchg    al,ah
        ret

; ---------------------------------------------------------------------------------------------------------------------
; One more error with the index BP (0 to 8) for the clock under test
; ---------------------------------------------------------------------------------------------------------------------
count_error:
        push    si
        mov     si,bp
        add     si,si
        cmp     word ptr clk,#0
        je      count_error1
        add     si,#18
count_error1:
        inc     word ptr errors[si]
        pop     si
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Test of counting: all accesses to the timers with the slow clock, in between a wait with the clock under test. The
; differences between a long and a short wait must agree: timer 0 = timer 2 = 8 * timer 1
; ---------------------------------------------------------------------------------------------------------------------
test_count:
        mov     cx,#COUNTS
count_next:
        push    cx
        mov     cx,#16              ; short wait
        call    count_run
        mov     ax,ticks
        mov     ticks0,ax
        mov     ax,ticks+2
        mov     ticks0+2,ax
        mov     ax,ticks+4
        mov     ticks0+4,ax
        mov     si,clk
        mov     cx,long[si]         ; long wait: about 9 ms
        call    count_run
        mov     ax,ticks0           ; the timers count down
        sub     ax,ticks            ; AX, BX, DX = ticks of the timers 0, 1 and 2, all in 1/1.2288 us
        mov     bx,ticks0+2
        sub     bx,ticks+2
        shl     bx,#1
        shl     bx,#1
        shl     bx,#1
        mov     dx,ticks0+4
        sub     dx,ticks+4
        xor     si,si               ; differences: bit 0 = 0-1, bit 1 = 0-2, bit 2 = 1-2
        mov     di,ax
        sub     di,bx
        add     di,#24
        cmp     di,#48
        jbe     count_02
        or      si,#1
count_02:
        mov     di,ax
        sub     di,dx
        add     di,#6
        cmp     di,#12
        jbe     count_12
        or      si,#2
count_12:
        mov     di,bx
        sub     di,dx
        add     di,#24
        cmp     di,#48
        jbe     count_judge
        or      si,#4
count_judge:
        mov     al,verdict[si]      ; bad timers
        mov     bp,#6
count_bit:
        shr     al,#1
        jnb     count_bit1
        call    count_error
count_bit1:
        inc     bp
        cmp     bp,#9
        jb      count_bit
        pop     cx
        dec     cx
        je      count_end
        br      count_next
count_end:
        ret

; Start all timers, wait CX turns of LOOP with the clock under test, [ticks] = values of the timers
count_run:
        mov     dx,#CNT0
        xor     si,si
count_mode:
        mov     al,ctl[si]
        or      al,#0x30
        out     #PITCTL,al
        call    pause
        inc     si
        cmp     si,#3
        jb      count_mode
count_start:
        xor     al,al
        out     dx,al
        call    pause
        out     dx,al
        call    pause
        inc     dx
        inc     dx
        cmp     dx,#CNT2
        jbe     count_start
        call    go
count_wait:
        loop    count_wait
        call    slow
        xor     si,si
count_latch:
        mov     al,ctl[si]
        out     #PITCTL,al
        call    pause
        inc     si
        cmp     si,#3
        jb      count_latch
        mov     dx,#CNT0
        mov     di,#ticks
count_read:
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
        jbe     count_read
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
        ret

newline:
        mov     al,#13
        call    putc
        mov     al,#10
        br      putc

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

prword:                             ; print AX as a decimal number. CH = width, filled with blanks
        mov     bx,#10
        mov     cl,ch
        mov     ch,#0
        mov     di,#numend
prword1:
        xor     dx,dx
        div     bx
        add     dl,#0x30
        dec     di
        mov     [di],dl
        dec     cx
        or      ax,ax
        jne     prword1
prword2:
        or      cx,cx
        jle     prword3
        dec     di
        mov     byte ptr [di],#0x20
        dec     cx
        j       prword2
prword3:
        mov     ax,di
        br      puts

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
        .ascii  "TIMER TEST 1.0 FOR THE A7100_V30IDE: ERRORS OF THE TIMERS 0, 1, 2"
        .byte   10
        .ascii  "EACH ROW: 999 TESTS OF WRITE + READ FOR EACH TIMER, 250 OF COUNT. STOP = RESET"
        .byte   13
        .byte   10
        .ascii  "    ------------ SLOW CLOCK ------------ -------------- 15 MHz --------------"
        .byte   10
        .ascii  " s     WRITE       READ        COUNT        WRITE       READ        COUNT"
        .byte   10
        .ascii  "      0   1   2   0   1   2   0   1   2    0   1   2   0   1   2   0   1   2"
        .byte   10,0
txt_sum:
        .asciz  ">>> SLOW CLOCK: "
txt_sum15:
        .asciz  ">>> 15 MHz:     "
txt_good:
        .ascii  "NO ERRORS"
        .byte   10,0
txt_access:
        .ascii  "ACCESSES FAIL, COUNTING IS GOOD"
        .byte   10,0
txt_count:
        .ascii  "TIMERS COUNT WRONG, ACCESSES ARE GOOD"
        .byte   10,0
txt_both:
        .ascii  "ACCESSES FAIL AND TIMERS COUNT WRONG"
        .byte   10,0
txt_examples:
        .ascii  "FIRST ACCESS ERRORS:"
        .byte   10,0
txt_clocks:
        .word   txt_slow,txt_fast
txt_slow:
        .asciz  "SLOW,   TIMER "
txt_fast:
        .asciz  "15 MHz, TIMER "
txt_written:
        .asciz  ": WRITTEN "
txt_read:
        .asciz  ", READ "
txt_again:
        .asciz  ", AGAIN WITH THE SLOW CLOCK "

ctl:    .byte   0,0x40,0x80         ; mode words of the timers
verdict:
        .byte   0,0,5,1,0,2,4,7     ; differences 0-1, 0-2, 1-2 -> bad timers, bit n = timer n (5: 0 or 2, not clear)
        .even
limits:                             ; largest difference between the written number and the value: slow, fast
        .word   LIM0S,LIM0F         ; timer 0
        .word   LIM1S,LIM1F
        .word   LIM0S,LIM0F
long:   .word   2000,6300           ; the same for 9 ms
settle: .word   5,14                ; turns of LOOP for about 20 us: slow, fast
clk:    .word   0                   ; clock under test: 0 slow, 2 fast
timer:  .word   0
rounds: .word   0
used:   .word   0                   ; number of examples
isfast: .byte   1                   ; 1: the fast clock may be on
oldclk: .byte   0
totals: .word   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        .blkb   6                   ; digits of a number
numend: .byte   0
progend:

; ---------------------------------------------------------------------------------------------------------------------
; Variables without a value at the start, behind the end of the file
; ---------------------------------------------------------------------------------------------------------------------
errors      =   (progend+15)/16*16  ; slow and fast: write, read, count for the timers 0, 1, 2
examples    =   errors+36           ; clock, timer, number, value, value with the slow clock
value       =   examples+10*EXAMPLES
value2      =   value+2
ticks       =   value+4
ticks0      =   value+10
oldss       =   value+16
oldsp       =   value+18
oldfl       =   value+20
oldmask     =   value+22
