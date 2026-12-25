;==============================================================================
; start.s - start after RESET, tests before the terminal card is ready
;
; 1. With the slow clock: test for a V30, first 4 KByte of the RAM, timers, sums of the EPROMs.
; 2. Check at 15 MHz by a small program in the RAM. If it finds no error, the CPU stays at 15 MHz.
; 3. USART, keyboard, tone and time for BREAK, RAM.
; 4. Wait for the terminal card and test it. From here on the output appears on the screen.
; The rest follows in act.s.
; Everything up to the message about the wrong CPU only uses instructions of the 8086.
;==============================================================================

;------------------------------------------------------------------------------
; Entry after RESET, the jump at FFFF:0000 leads here
;------------------------------------------------------------------------------
act_reset:
        cli
        cld
        mov     al,#0x94                ; PPI: port A input, B output, all outputs of port C = 0 (NMI off)
        out     #PPI_CTL,al
        pause
        mov     al,#9                   ; PC4 = 1: printer port is an output
        out     #PPI_CTL,al
        in      al,#PPI_A
        test    al,#PA_SLOW             ; RESET selects the slow clock. 15 MHz only if a program has jumped here
        jne     start_cpu
        to_slow

;------------------------------------------------------------------------------
; Is the CPU a V30? From the IDE boot floppy (v30ideboot.asm, isNEC): MUL leaves the zero flag of the V30 alone, but
; the 8086 clears it. With an 8086 there is a long tone at once and a message as soon as the screen works.
;------------------------------------------------------------------------------
start_cpu:
        xor     al,al                   ; ZF = 1
        mov     al,#0x40
        mul     al,al
        je      start_ram
        mov     cx,#0x4000              ; about 0.7 s

start_8086_tone:
        beep
        loop    start_8086_tone

;------------------------------------------------------------------------------
; Test the RAM 00000-00FFF, the place for the variables and stacks of ACT and monitor. No RAM is used for the test
; itself, and the contents stay: after BREAK the operator can look at the memory.
; First the cells 00400 and 00401 (an error here is fatal error 1), then the others (fatal error 2).
;------------------------------------------------------------------------------
start_ram:
        xor     ax,ax
        mov     ds,ax
        mov     ax,#0xa55a
        mov     bx,#0x5aa5
        mov     si,#0x0400

start_ram_word:
        mov     dx,[si]                 ; contents
        mov     [si],ax
        cmp     [si],ax
        jne     start_ram_bad
        mov     [si],bx
        cmp     [si],bx
        jne     start_ram_bad
        mov     [si],dx
        cmp     [si],dx
        jne     start_ram_bad
        inc     si
        inc     si
        and     si,#0x0ffe
        cmp     si,#0x0400
        jne     start_ram_word
        mov     si,#2                   ; address lines A1 to A11: the cell 0 must not change with another one

start_ram_line:
        mov     cx,[0]
        mov     dx,[si]
        mov     word ptr [0],#0x5555
        mov     word ptr [si],#0xaaaa
        mov     ax,[0]
        mov     [si],dx
        mov     [0],cx
        cmp     ax,#0x5555
        jne     start_ram_alias
        shl     si,#1
        cmp     si,#0x1000
        jne     start_ram_line
        mov     bx,#0x0100              ; address lines A12 to A19: segments 0100, 0200 ... 8000

start_ram_high:
        mov     es,bx
        mov     cx,[0]
        seg     es
        mov     dx,[0]
        mov     word ptr [0],#0x5555
        seg     es
        mov     word ptr [0],#0xaaaa
        mov     ax,[0]
        seg     es
        mov     [0],dx
        mov     [0],cx
        cmp     ax,#0x5555
        jne     start_ram_bad
        shl     bx,#1
        jnb     start_ram_high
        jmp     start_stack

start_ram_alias:
        xor     si,si

start_ram_bad:
        br      fatal_low_ram

;------------------------------------------------------------------------------
; Stack and variables
;------------------------------------------------------------------------------
start_stack:
        xor     ax,ax
        mov     ss,ax
        mov     sp,#act_stack
        mov     es,ax
        mov     di,#time_last
        mov     cx,#fast_ram-time_last
        shr     cx,#1
        rep
        stosw
        mov     word ptr [log_ptr],#log_buf
        mov     [act_out_on],al         ; no screen yet
        mov     [act_key],al
        mov     byte ptr [act_total],#0xff
        mov     byte ptr [act_column],#1
        mov     si,#txt_title
        call    act_text
        call    act_newline
        call    act_print
        .asciz  " TEST:"
        mov     al,#COL_READY+1
        call    act_tab
        call    act_print
        .byte   'S,'T,'A,'T,'U,'S,':,0x0d,0
        call    pic_init
        xor     al,al                   ; test the CPU again, now the result can be stored
        mov     al,#0x40
        mul     al,al
        je      start_v30
        br      start_8086

start_v30:
        mov     byte ptr [cpu_v30],#1

;------------------------------------------------------------------------------
; Basic test with the slow clock
; Dots: 1 the CPU is a V30, 2 RAM 00000-00FFF (always good here), 3 clock and timer 0, 4 check sum of the EPROMs.
; Timer 1 is needed for all waits and timer 2 for the keyboard, so an error in them is fatal error 3.
;------------------------------------------------------------------------------
        call    clock_measure
        mov     [clk_slow],ax
        test    byte ptr [clk_bad],#6
        je      start_basic
        br      fatal_timer

start_basic:
        call    act_print
        .asciz  "CPU "
        call    act_mhz
        mov     bx,#test_basic
        call    run_once
        call    clock_report
        jnb     start_fast
        mov     byte ptr [act_total],#0

;------------------------------------------------------------------------------
; Switch to 15 MHz
; Dots: 1 clock has changed, 2 frequency and timers, 3 EPROMs give the same sums as before, 4 copies in the RAM are
; right, 5 ports of PIC and PPI
;------------------------------------------------------------------------------
start_fast:
        push    ds
        push    cs
        pop     ds
        mov     si,#fast_code
        mov     di,#fast_ram
        mov     cx,#fast_code_end-fast_code+1
        shr     cx,#1
        rep
        movsw
        pop     ds
        callf   fast_ram,0
        mov     byte ptr [clk_again],#0
        call    clock_eval              ; the result was measured in fast_code
        cmp     byte ptr [fast_bad],#0  ; bad: the slow clock is back, so no other measurement is possible
        jne     start_fast_measured
        call    clock_check

start_fast_measured:
        mov     [clk_fast],ax
        call    act_print
        .asciz  "CPU "
        call    act_mhz
        mov     bx,#test_fast
        call    run_once
        call    clock_report
        jnb     start_cards
        mov     byte ptr [act_total],#0
        mov     ax,[clk_fast]           ; not faster although the switch has changed: back to the slow position, so that
        cmp     ax,#FAST_MIN            ; the other tests do not expect a fast clock
        jnb     start_cards
        call    clock_slow
        jmp     start_cards

start_8086:
        call    act_print
        .asciz  "CPU"
        mov     bx,#test_8086
        call    run_once
        mov     byte ptr [act_total],#0
        mov     byte ptr [act_abort],#1

;------------------------------------------------------------------------------
; USART and keyboard
;------------------------------------------------------------------------------
start_cards:
        mov     ax,#T_CARDS
        call    time_wait
        mov     si,#txt_usart
        mov     bx,#test_usart
        call    run_test
        mov     si,#txt_keyboard
        mov     bx,#test_keyboard
        call    run_test

;------------------------------------------------------------------------------
; Long tone, then T_BREAK (3 s) for the BREAK key. With BREAK the ACT leaves out the RAM test and ends behind the PIC test,
; so the operator can look at the memory of a crashed program.
;------------------------------------------------------------------------------
        call    pic_init                ; all interrupts masked
        mov     al,#0x0a                ; reading port C0 gives the interrupt requests
        out     #PIC_CMD,al
        mov     ax,#T_TONE
        call    time_set

start_tone:
        beep
        call    start_break
        call    time_over
        jnb     start_tone
        mov     ax,#T_BREAK
        call    time_set

start_break_wait:
        call    start_break
        call    time_over
        jnb     start_break_wait
        call    ram_size
        cmp     byte ptr [act_abort],#0
        jne     start_screen
        beep                            ; one beep at the start of the RAM test, one at the end
        call    ram_main
        beep

;------------------------------------------------------------------------------
; Terminal card
;------------------------------------------------------------------------------
start_screen:
        call    screen_wait
        mov     si,#txt_screen
        mov     bx,#test_screen
        call    act_text
        call    run_once                ; its dialogue is only possible once after RESET
        jnb     start_show
        mov     byte ptr [act_total],#0

start_show:
        call    init_hw                 ; interfaces as for the monitor
        call    usart_baud              ; once more, with a check
        call    log_show                ; all messages up to here
        br      act_main

;------------------------------------------------------------------------------
; BREAK key: IR1 of the PIC
;------------------------------------------------------------------------------
start_break:
        in      al,#PIC_CMD
        test    al,#2
        je      start_break_end
        mov     byte ptr [act_abort],#1

start_break_end:
        ret

;------------------------------------------------------------------------------
; Basic test with the slow clock
;------------------------------------------------------------------------------
test_basic:
        clc
        call    act_dot
        clc
        call    act_dot
        test    byte ptr [clk_bad],#1
        stc
        jne     test_basic_clock
        mov     ax,[clk_slow]
        call    clock_window

test_basic_clock:
        call    act_dot
        call    rom_check
        call    act_dot
        push    ds                      ; reference for the check at 15 MHz
        pop     es
        mov     si,#rom_fast
        mov     di,#rom_slow
        mov     cx,#4
        rep
        movsw
        call    to_info
        call    act_print
        .asciz  "NEC V30"
        ret

test_8086:
        stc
        call    act_dot
        call    to_info
        call    act_print
        .asciz  "INTEL 8086, A V30 IS NEEDED"
        ret

;------------------------------------------------------------------------------
; Results of fast_code
;------------------------------------------------------------------------------
test_fast:
        mov     dx,[fast_bad]
        shr     dx,#1
        call    act_dot
        mov     ax,[clk_fast]
        cmp     ax,#FAST_MIN
        jb      test_fast_clock
        cmp     ax,#FAST_MAX+1
        cmc
        jb      test_fast_clock
        cmp     byte ptr [clk_bad],#1   ; CF = 1 if 0
        cmc

test_fast_clock:
        pushf
        call    act_dot
        shr     dx,#1
        call    act_dot
        shr     dx,#1
        call    act_dot
        shr     dx,#1
        call    act_dot
        call    to_info
        call    clock_test
        jne     test_fast_slow
        popf
        jb      test_fast_measured
        call    act_print
        .asciz  "CLOCK SWITCHED"
        ret

test_fast_measured:
        cmp     word ptr [clk_fast],#FAST_MIN
        jnb     test_fast_timers
        call    act_print
        .asciz  "EXPECTED AT LEAST "
        mov     ax,#FAST_MIN
        br      act_mhz

test_fast_timers:                       ; the clock is right, but the timers disagree in all measurements
        call    act_print
        .asciz  "TIMERS DISAGREE"
        ret

test_fast_slow:
        popf
        call    act_print
        .asciz  "STAYING AT "
        mov     ax,[clk_slow]
        br      act_mhz

;------------------------------------------------------------------------------
; Names of the tests
;------------------------------------------------------------------------------
txt_usart:
        .asciz  "USART/TIMER"

txt_keyboard:
        .asciz  "KEYBOARD"

txt_screen:
        .asciz  "ABS or KGS/ABG"
