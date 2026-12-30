; Hardware test floppy for the A7100 and the A7100_V30IDE
;
; Description:
; - Starts from a floppy drive like an operating system, finds out which cards are in the computer, and offers a
;   collection of tests. The numbers of the tests are the ones of the LACS floppy of the A7100 where the purpose is the same.
; - What each test does, commands and messages: README.md in this folder.
; - Nothing is written to a floppy or to an IDE device, except by test 15 after a question.
;
; Files: hwtest.asm (this file: start, commands, order of the tests), lib.asm (output, clock, time, interrupts), and the
;   tests t_mem.asm (memory), t_cpu.asm, t_cpu2.asm (CPU), t_zve.asm (chips of the ZVE), t_asp.asm, t_sio.asm (ASP), t_kes.asm (disk controller),
;   t_ide.asm (V30IDE), t_term.asm (terminal card), t_user.asm (keyboard), then texts.asm and vars.asm.
;
; Rules of this program:
; - Interrupts are disabled except inside the tests that need them.
; - Every wait has a limit, measured with the timer, so it does not depend on the clock of the CPU.
; - The clock switch is only used if the IDE interface of the A7100_V30IDE answers. The screen is used with the slow clock.
; - A test calls "error", "fail2" or "faila" for every error. It can print a short remark before its result.
; - DS = ES = CS inside and after every routine, unless its description says something else.
;
; Assembler: as86 (Ubuntu package bin86). Build: ./build.sh
; ---------------------------------------------------------------------------------------------------------------------
; Memory:
;   00000-0FFFF   vectors and variables of the monitor. The tests 03, 05 and 07 save and restore them
;   10000-1FFFF   this program, its variables and its stack
;   20000-2FFFF   copy of the program while the memory below 20000 is tested
;   30000-3FFFF   copy of 00000-0FFFF while the memory below 20000 is tested
; ---------------------------------------------------------------------------------------------------------------------

PROGSEG     =   0x1000
COPYSEG     =   0x2000
SAVESEG     =   0x3000
FREESEG     =   0x2000              ; begin of the memory that the tests can use
ROMSEG      =   0xf800

KESSEG      =   0xfd0d              ; segment of the KES driver in the ROM, the same in all versions
KES_READ    =   0x0381              ; kes_read (far): unit, record (2 words), address of the buffer (2 words)
CO_SEG      =   0xfffb              ; character output of the monitor (far): character on the stack
CO_OFF      =   0x0020

; Ports of the ZVE
PIC0        =   0xc0
PIC1        =   0xc2                ; mask
PPIA        =   0xc8                ; bit 4 = clock (0 fast, 1 slow), bit 5 = soft reset, bits 6 and 7 = parity error of the ZPS
PPIB        =   0xca
PPIC        =   0xcc
PPICTL      =   0xce
CNT0        =   0xd0                ; 1.2288 MHz
CNT1        =   0xd2                ; 153.6 kHz
CNT2        =   0xd4                ; 1.2288 MHz, clock of the USART
PITCTL      =   0xd6
USARTD      =   0xd8                ; keyboard
USARTS      =   0xda                ; status, command

; Ports of other cards
KESPORT     =   0x0100              ; 2 = reset on, 0 = reset off, 1 = start
WAKEUP      =   0x0100              ; segment of the wake-up block of the KES
TERM        =   0x0200              ; ABS or KGS: status, data at 0202
ASPEI       =   0x0300              ; ASP: end of the interrupt lock
ASPRETI     =   0x0302
ASPTEST     =   0x0304              ; 1 = internal test loop of the serial interfaces
ASPS        =   0x0306              ; signals S1 to S5 of the parallel interface
PIOAD       =   0x0308
PIOBD       =   0x030a
PIOAC       =   0x030c
PIOBC       =   0x030e
CTC0        =   0x0310              ; counters at 0310, 0312, 0314, 0316
CTC1        =   0x0312
CTC2        =   0x0314
SIOAD       =   0x0318
SIOBD       =   0x031a
SIOAC       =   0x031c
SIOBC       =   0x031e

; IDE registers
IDATA       =   0xe010
IERR        =   0xe012              ; read: error, write: features
ISCNT       =   0xe014
ISECT       =   0xe016
ICYLL       =   0xe018
ICYLH       =   0xe01a
IDHEAD      =   0xe01c
ICMD        =   0xe01e              ; write: command, read: status
ICTL        =   0xe02c              ; device control: 4 = reset, 2 = no interrupts

; Flags of a test in the table
AUTO        =   1                   ; part of "all tests"
CLOCK       =   2                   ; runs once with each selected clock
PLUG        =   4                   ; asks for a test plug if it is selected by its number

COLCLK      =   36                  ; columns of the screen: clock, remark, result
COLREM      =   42
COLRES      =   64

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
        .ascii  "A7100TEST "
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
; Start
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
        mov     ax,di
        mov     unit,ax
        in      al,#PIC1
        mov     oldmask,al
        in      al,#PPIC            ; no NMI for parity errors
        mov     oldpc,al
        mov     al,#0x0e
        out     #PPICTL,al
        push    ds                  ; keep the interrupt vectors
        xor     ax,ax
        mov     ds,ax
        xor     si,si
        mov     di,#vectors
        mov     cx,#0x200
        rep
        movsw
        pop     ds
        mov     di,#stats           ; no test has run yet
        mov     cx,#4*NTESTS
        xor     ax,ax
        rep
        stosw
        call    findide             ; before the first output, because of the clock switch
        mov     ax,#txt_title
        call    puts
        call    detect
        mov     ax,#txt_help
        call    puts

; ---------------------------------------------------------------------------------------------------------------------
; Commands
; ---------------------------------------------------------------------------------------------------------------------
command:
        call    newline
        mov     ax,#txt_prompt
        call    puts
        call    getline
        mov     si,#input
        call    nextchar
        jb      command             ; empty line
        mov     di,#commands
command1:
        cmp     byte ptr [di],#0
        je      command2
        cmp     al,[di]
        je      command3
        add     di,#3
        j       command1
command2:
        mov     ax,#txt_unknown
        call    puts
        j       command
command3:
        call    [di+1]
        j       command

commands:                           ; letter, routine. SI = rest of the line
        .byte   0x54                ; T
        .word   cmd_test
        .byte   0x52                ; R
        .word   cmd_repeat
        .byte   0x4c                ; L
        .word   cmd_list
        .byte   0x43                ; C
        .word   cmd_clock
        .byte   0x48                ; H
        .word   cmd_halt
        .byte   0x53                ; S
        .word   cmd_summary
        .byte   0x49                ; I
        .word   cmd_info
        .byte   0x3f                ; ?
        .word   cmd_help
        .byte   0x45                ; E
        .word   exit
        .byte   0

cmd_help:
        mov     ax,#txt_help
        br      puts

cmd_info:
        call    newline
        br      detect

cmd_halt:                           ; stop after an error: on, off
        xor     byte ptr halt,#1
        mov     ax,#txt_halt1
        jne     cmd_halt1
        mov     ax,#txt_halt0
cmd_halt1:
        call    newline
        br      puts

cmd_clock:                          ; C S, C F, C B
        cmp     byte ptr haside,#0
        je      cmd_clock8
        call    nextchar
        mov     bl,#1
        cmp     al,#0x53            ; S
        je      cmd_clock1
        inc     bx
        cmp     al,#0x46            ; F
        je      cmd_clock1
        inc     bx
        cmp     al,#0x42            ; B
        jne     cmd_clock2
cmd_clock1:
        mov     clocks,bl
cmd_clock2:
        call    newline
        mov     ax,#txt_clocks
        call    puts
        mov     al,clocks
        mov     bx,#txt_slowonly
        dec     al
        je      cmd_clock3
        mov     bx,#txt_fastonly
        dec     al
        je      cmd_clock3
        mov     bx,#txt_both
cmd_clock3:
        mov     ax,bx
        br      puts
cmd_clock8:
        mov     ax,#txt_noclock
        br      puts

cmd_list:                           ; two columns
        mov     si,#tests
        mov     cx,#NTESTS
cmd_list1:
        push    cx
        mov     al,cl               ; the first one is on the left, whatever the number of tests is
        xor     al,#NTESTS
        test    al,#1
        mov     al,#40
        jne     cmd_list2
        call    newline
        mov     al,#1
cmd_list2:
        call    tab
        mov     al,[si]
        call    prbyte
        mov     al,#0x20
        test    byte ptr 1[si],#AUTO
        jne     cmd_list3
        mov     al,#0x2a            ; "*": only by its number
cmd_list3:
        call    putc
        mov     al,#0x20
        call    putc
        mov     ax,4[si]
        call    puts
        add     si,#TESTSIZE
        pop     cx
        loop    cmd_list1
        call    newline
        mov     ax,#txt_star
        br      puts

cmd_summary:
        call    newline
        mov     ax,#txt_sumhead
        call    puts
        mov     si,#tests
        mov     di,#stats
        mov     cx,#NTESTS
        mov     bl,#20              ; lines until the screen is full
cmd_sum1:
        push    cx
        mov     ax,[di]
        or      ax,ax
        je      cmd_sum2
        dec     bl
        jne     cmd_sum11
        mov     bl,#20
        call    newline
        mov     ax,#txt_more
        call    puts
        call    waitkey
cmd_sum11:
        call    newline
        mov     al,[si]
        call    prbyte
        mov     al,#4
        call    tab
        mov     ax,4[si]
        call    puts
        mov     al,#COLCLK-2
        call    tab
        mov     ax,[di]
        mov     cx,#0x0600
        call    prword
        mov     ax,2[di]
        mov     cx,#0x0900
        call    prword
        mov     ax,4[di]
        mov     cx,#0x0900
        call    prword
cmd_sum2:
        add     si,#TESTSIZE
        add     di,#8
        pop     cx
        loop    cmd_sum1
        ret

; ---------------------------------------------------------------------------------------------------------------------
; T: all automatic tests. T 02 0A: these tests. R: the same again and again until a key is pressed
; ---------------------------------------------------------------------------------------------------------------------
cmd_repeat:
        mov     byte ptr repeat,#1
        j       cmd_test1
cmd_test:
        mov     byte ptr repeat,#0
cmd_test1:
        mov     word ptr passes,#0
        mov     word ptr runs,#0
        mov     word ptr failed,#0
        mov     word ptr skipped,#0
        mov     byte ptr stopped,#0
        mov     byte ptr single,#0
        mov     bx,#tests           ; forget the answers about test plugs
        mov     cx,#NTESTS
cmd_test12:
        mov     byte ptr 6[bx],#0
        add     bx,#TESTSIZE
        loop    cmd_test12
        mov     di,#list
cmd_test2:
        call    nexthex             ; AL = number. CF = 1: end of the line
        jb      cmd_test4
        mov     byte ptr single,#1
        push    si
        call    findtest
        mov     ax,si
        pop     si
        jb      cmd_test3
        cmp     di,#list+2*NTESTS
        jnb     cmd_test4
        stosw
        j       cmd_test2
cmd_test3:
        mov     ax,#txt_notest
        br      puts
cmd_test4:
        xor     ax,ax
        stosw
        cmp     byte ptr single,#0
        jne     cmd_test8
        mov     di,#list            ; no number: all automatic tests
        mov     si,#tests
        mov     cx,#NTESTS
cmd_test5:
        test    byte ptr 1[si],#AUTO
        je      cmd_test6
        mov     ax,si
        stosw
cmd_test6:
        add     si,#TESTSIZE
        loop    cmd_test5
        xor     ax,ax
        stosw

cmd_test8:                          ; one pass
        inc     word ptr passes
        mov     si,#list
cmd_test9:
        lodsw
        or      ax,ax
        je      cmd_test10
        push    si
        mov     si,ax
        call    runtest
        pop     si
        cmp     byte ptr stopped,#0
        jne     cmd_test11
        call    getkey
        jb      cmd_test9
        mov     byte ptr stopped,#1
        j       cmd_test11
cmd_test10:
        cmp     byte ptr repeat,#0
        je      cmd_test11
        call    newline
        call    total
        mov     byte ptr single,#0  ; no more questions
        j       cmd_test8
cmd_test11:
        call    newline
        cmp     byte ptr stopped,#0
        je      total
        mov     ax,#txt_stopped
        call    puts

total:                              ; print the number of runs and errors
        mov     ax,#txt_passes
        call    puts
        mov     ax,passes
        mov     cx,#0x0100
        call    prword
        mov     ax,#txt_runs
        call    puts
        mov     ax,runs
        mov     cx,#0x0100
        call    prword
        mov     ax,#txt_failed
        call    puts
        mov     ax,failed
        mov     cx,#0x0100
        call    prword
        mov     ax,#txt_skipped
        call    puts
        mov     ax,skipped
        mov     cx,#0x0100
        call    prword
        mov     ax,#txt_failedtests ; numbers of the tests with errors, because the lines have left the screen
        mov     si,#tests
        mov     di,#stats
        mov     cx,#NTESTS
total1:
        cmp     word ptr 2[di],#0
        je      total2
        or      ax,ax
        je      total11
        call    puts                ; once
total11:
        mov     al,#0x20
        call    putc
        mov     al,[si]
        call    prbyte
        xor     ax,ax
total2:
        add     si,#TESTSIZE
        add     di,#8
        loop    total1
        ret

findtest:                           ; AL = number -> SI = entry in the table. CF = 1: there is none
        push    cx
        mov     si,#tests
        mov     cx,#NTESTS
findtest1:
        cmp     al,[si]
        je      findtest9
        add     si,#TESTSIZE
        loop    findtest1
        stc
findtest9:
        pop     cx
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Run the test SI with all clocks that are selected for it
; ---------------------------------------------------------------------------------------------------------------------
runtest:
        mov     cur,si
        mov     word ptr clk,#0
        test    byte ptr 1[si],#CLOCK
        je      runtest2
        test    byte ptr clocks,#1
        je      runtest1
        call    runone
        cmp     byte ptr stopped,#0
        jne     runtest9
        cmp     word ptr skip,#0    ; it cannot run with the other clock either
        jne     runtest9
        mov     si,cur
runtest1:
        test    byte ptr clocks,#2
        je      runtest9
        mov     word ptr clk,#2
runtest2:
        call    runone
runtest9:
        mov     word ptr clk,#0
        ret

runone:
        call    newline
        mov     al,[si]
        call    prbyte
        mov     al,#4
        call    tab
        mov     ax,4[si]
        call    puts
        test    byte ptr 1[si],#CLOCK
        je      runone1
        cmp     byte ptr haside,#0
        je      runone1
        mov     al,#COLCLK
        call    tab
        mov     ax,#txt_slow
        cmp     word ptr clk,#0
        je      runone0
        mov     ax,#txt_fast
runone0:
        call    puts
runone1:
        mov     al,#COLREM
        call    tab
        mov     word ptr errs,#0
        mov     word ptr skip,#0
        cmp     byte ptr single,#0
        je      runone11
        test    byte ptr 1[si],#PLUG
        je      runone11
        cmp     byte ptr 6[si],#0   ; not asked yet
        jne     runone11
        mov     ax,#txt_plug        ; "TEST PLUG FITTED (Y/N)?"
        call    ask
        inc     ax
        mov     6[si],al
        call    newlrem
runone11:
        mov     al,6[si]
        shr     al,#1
        mov     plug,al
runone2:
        mov     testsp,sp
        call    [si+2]              ; the test itself
testend:
        cli                         ; put everything back into a known state
        cld
        mov     ax,cs
        mov     ds,ax
        mov     es,ax
        mov     sp,testsp
        mov     byte ptr keepfast,#0
        call    slow
        call    vecrestore
        call    picsingle
        mov     al,#0x30            ; stop the timers 0 and 1
        out     #PITCTL,al
        call    pause
        mov     al,#0x70
        out     #PITCTL,al

        mov     ax,cur              ; counters of this test
        sub     ax,#tests
        mov     bl,#TESTSIZE
        div     bl
        mov     cl,#3
        shl     ax,cl
        add     ax,#stats
        mov     di,ax
        mov     ax,skip
        or      ax,ax
        je      runone3
        push    ax
        mov     al,col              ; the reason stands before the result
        cmp     al,#COLREM
        jbe     runone21
        call    newlrem
runone21:
        pop     ax
        call    puts
        inc     word ptr skipped
        mov     bx,#txt_skip
        j       runone6
runone3:
        inc     word ptr runs
        inc     word ptr [di]
        mov     bx,#txt_passed
        cmp     word ptr errs,#0
        je      runone6
        inc     word ptr failed
        inc     word ptr 2[di]
        mov     ax,errs
        add     4[di],ax
        jnb     runone4
        mov     word ptr 4[di],#0xffff
runone4:
        mov     bx,#txt_fail
runone6:
        cmp     byte ptr col,#COLRES
        jb      runone7
        call    newline
runone7:
        mov     al,#COLRES
        call    tab
        mov     ax,bx
        call    puts
        cmp     bx,#txt_fail
        jne     runone9
        mov     ax,errs             ; "FAILED (17)"
        mov     cx,#0x0100
        call    prword
        mov     al,#0x29
        call    putc
        cmp     byte ptr halt,#0
        je      runone9
        call    newline
        mov     ax,#txt_go
        call    puts
        call    waitkey
        cmp     al,#0x1b            ; ESC
        je      runone8
        ret
runone8:
        mov     byte ptr stopped,#1
runone9:
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Back to the monitor through the vector of INT 3, as the IDE boot loader does it
; ---------------------------------------------------------------------------------------------------------------------
exit:
        cli
        call    slow
        call    newline
        call    vecrestore
        call    picsingle
        mov     dx,#KESPORT         ; clear the interrupt request of the KES
        xor     al,al
        out     dx,al
        cmp     byte ptr wasfast,#0 ; the clock that was on before
        je      exit1
        mov     word ptr clk,#2
        call    go
exit1:
        mov     al,oldpc            ; PC7: NMI for parity errors
        mov     cl,#7
        shr     al,cl
        or      al,#0x0e
        out     #PPICTL,al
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

include lib.asm
include detect.asm
include t_mem.asm
include t_cpu.asm
include t_cpu2.asm
include t_zve.asm
include t_asp.asm
include t_sio.asm
include t_kes.asm
include t_ide.asm
include t_term.asm
include t_user.asm
include texts.asm
include vars.asm
