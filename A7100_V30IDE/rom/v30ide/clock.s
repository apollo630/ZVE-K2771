;==============================================================================
; clock.s - clock of the CPU: V30IDE board there?, switching, measuring, check at 15 MHz, command Q
;==============================================================================

;------------------------------------------------------------------------------
; Is the V30IDE board there, and may its clock switch be used? Out: [board], AX = slow clock, MHz * 100, [clk_bad]
; The clock decides first: the board has 3.69 MHz, the original clock generator 4.92 MHz. With 4.92 MHz the board is only
; there if its IDE interface answers. So a defective interface of the board is not taken for a missing one.
; Nothing is written to port A before the board is found. If the timers are not good enough to know it, there is no board:
; without a board, port A as an output would drive against the printer.
; RESET selects the slow clock. The fast one is only possible here if a program has jumped to the start of the ROM.
;------------------------------------------------------------------------------
board_find:
        mov     byte ptr [board],#0
        call    clock_measure
        test    byte ptr [clk_bad],#6
        jne     board_find_end          ; fatal error 3 follows
        cmp     ax,#ORIGINAL_MIN
        jb      board_there
        cmp     ax,#SLOW_MAX+1
        jnb     board_there
        cmp     byte ptr [clk_bad],#0
        jne     board_find_end          ; timer 0 is defective, but ide_present needs it
        push    ax
        call    ide_present
        jb      board_find_ide
        call    ide_present             ; twice, because a single wrong access to the timer would look like an answer

board_find_ide:
        pop     ax
        jb      board_find_end

board_there:
        mov     byte ptr [board],#BOARD_THERE
        cmp     byte ptr [cpu_v30],#0
        je      board_find_end
        or      byte ptr [board],#BOARD_SWITCH
        call    clock_test
        jne     board_find_end
        call    clock_slow
        call    clock_measure

board_find_end:
        ret

;------------------------------------------------------------------------------
; Switch the clock, if there is a switch that may be used. Keep all registers, change the flags. The mode words for the PPI switch the NMI off; if it was on
; (command Q), it is switched on again.
;------------------------------------------------------------------------------
clock_15mhz:
        test    byte ptr [board],#BOARD_SWITCH
        je      clock_no_switch
        push    ax
        in      al,#PPI_C
        mov     ah,al
        to_15mhz
        push    cx
        mov     cx,#CLOCK_SETTLE
        call    clock_pause
        pop     cx
        jmp     clock_nmi

clock_slow:
        test    byte ptr [board],#BOARD_SWITCH
        je      clock_no_switch
        push    ax
        in      al,#PPI_C
        mov     ah,al
        to_slow

clock_nmi:
        test    ah,#0x80                ; PC7
        je      clock_nmi_off
        call    nmi_enable

clock_nmi_off:
        pop     ax

clock_no_switch:
        ret

;------------------------------------------------------------------------------
; ZF = 1: the CPU runs at 15 MHz, ZF = 0: slow clock, or a clock that cannot be switched. CF = 0
;------------------------------------------------------------------------------
clock_test:
        push    ax
        mov     al,#PA_SLOW
        test    byte ptr [board],#BOARD_SWITCH
        je      clock_test_bit
        in      al,#PPI_A

clock_test_bit:
        test    al,#PA_SLOW
        pop     ax
        ret

;------------------------------------------------------------------------------
; CX = number of tries for a measurement or test with the timers, depends on the clock
;------------------------------------------------------------------------------
timer_tries:
        mov     cx,#TIMER_REPEAT+1
        call    clock_test
        je      timer_tries_end
        mov     cx,#TIMER_REPEAT_SLOW+1

timer_tries_end:
        ret

;------------------------------------------------------------------------------
; Measure the clock
; Out: AX = MHz * 100. [clk_bad] = timers that do not fit to the others, bit n = timer n
; clock_count measures, clock_eval calculates the result from [clk_ticks].
; If the timers disagree, the measurement is repeated up to TIMER_REPEAT times (slow clock: TIMER_REPEAT_SLOW): at 15 MHz the PIT works outside
; its data sheet, and a single wrong access must not look like a defective timer. clock_report prints a message.
; clock_check is the entry if the first measurement has been made already.
; 120,000 clocks * 1.2288 MHz * 100 = 225 * 65536, so MHz * 100 = 225 * 65536 / ticks.
; The timers 0 and 2 have the same frequency, timer 1 has one eighth of it. If one timer differs from both others,
; this one is bad.
;------------------------------------------------------------------------------
clock_measure:
        call    clock_count

clock_check:
        mov     byte ptr [clk_again],#0

clock_check_eval:
        call    clock_eval
        cmp     byte ptr [clk_bad],#0
        je      clock_check_end
        push    ax                      ; for the message
        mov     ax,[clk_ticks]
        mov     [clk_seen],ax
        mov     ax,[clk_ticks+2]
        mov     [clk_seen+2],ax
        mov     ax,[clk_ticks+4]
        mov     [clk_seen+4],ax
        pop     ax
        call    timer_tries
        dec     cx
        cmp     [clk_again],cl
        jnb     clock_check_end
        inc     byte ptr [clk_again]
        mov     cx,#CLOCK_PAUSE
        call    clock_pause
        call    clock_count
        jmp     clock_check_eval

clock_check_end:
        ret

;------------------------------------------------------------------------------
; Print a line if the last measurement had to be repeated, also if it was good in the end:
; "  TIMERS DISAGREED (9830 1229 2100), REPETITIONS: 1"
; The numbers are the ticks of the timers 0, 1 and 2 in the last measurement with a difference. The timers 0 and 2
; should have the same value, timer 1 one eighth of it. Keeps all registers and flags.
;------------------------------------------------------------------------------
clock_report:
        pushf                           ; the result of the test stays in CF
        push    ax
        cmp     byte ptr [clk_again],#0
        je      clock_report_end
        call    act_print
        .asciz  "  TIMERS DISAGREED ("
        mov     ax,[clk_seen]
        call    act_dec
        mov     al,#0x20
        call    act_putc
        mov     ax,[clk_seen+2]
        call    act_dec
        mov     al,#0x20
        call    act_putc
        mov     ax,[clk_seen+4]
        call    act_dec
        call    act_print
        .asciz  "),"
        mov     al,[clk_again]
        call    act_repetitions

clock_report_end:
        pop     ax
        popf
        ret

;------------------------------------------------------------------------------
; Print " REPETITIONS: " and the number AL, new line. Changes AX
;------------------------------------------------------------------------------
act_repetitions:
        call    act_print
        .asciz  " REPETITIONS: "
        mov     ah,#0
        call    act_dec
        br      act_newline

clock_eval:
        push    bx
        push    cx
        push    dx
        xor     cx,cx                   ; bit 0, 1, 2: differences between the timers 0-1, 0-2, 1-2
        mov     ax,[clk_ticks+2]
        shl     ax,#1
        shl     ax,#1
        shl     ax,#1
        mov     bx,[clk_ticks]
        mov     dx,#40                  ; timer 1: +/- 4 ticks of its own
        call    clock_differ
        jnb     clock_eval_02
        or      cl,#1

clock_eval_02:
        push    ax
        mov     ax,[clk_ticks+4]
        mov     dx,#6
        call    clock_differ
        jnb     clock_eval_12
        or      cl,#2

clock_eval_12:
        mov     bx,ax
        pop     ax
        mov     dx,#40
        call    clock_differ
        jnb     clock_eval_bad
        or      cl,#4

clock_eval_bad:
        mov     bx,cx                   ; two differences with the same timer
        seg     cs
        mov     al,[bx+clock_verdict]
        mov     [clk_bad],al
        mov     bx,[clk_ticks+4]        ; timer 2, or timer 0 if this one is bad
        test    al,#4
        je      clock_divide
        mov     bx,[clk_ticks]

clock_divide:
        mov     ax,bx                   ; rounded division
        shr     ax,#1
        mov     dx,#225
        cmp     bx,#250                 ; no overflow if the timers are dead
        ja      clock_quotient
        xor     ax,ax
        jmp     clock_eval_end

clock_quotient:
        div     bx

clock_eval_end:
        pop     dx
        pop     cx
        pop     bx
        ret

clock_verdict:                          ; differences 0-1, 0-2, 1-2 -> bad timers
        .byte   0,0,0,1,0,2,4,7

;------------------------------------------------------------------------------
; CF = 1: AX and BX differ by more than DX
;------------------------------------------------------------------------------
clock_differ:
        push    ax
        sub     ax,bx
        jnb     clock_differ_cmp
        neg     ax

clock_differ_cmp:
        cmp     dx,ax                   ; CF = 1: difference is greater
        pop     ax
        ret

;------------------------------------------------------------------------------
; Is the clock AX (MHz * 100) right for the present position of the switch? CF = 1: no
;------------------------------------------------------------------------------
clock_window:
        push    bx
        push    cx
        mov     bx,#FAST_MIN
        mov     cx,#FAST_MAX
        call    clock_test
        je      clock_window_cmp
        mov     bx,#SLOW_MIN
        mov     cx,#SLOW_MAX

clock_window_cmp:
        cmp     ax,bx
        jb      clock_window_end
        cmp     cx,ax

clock_window_end:
        pop     cx
        pop     bx
        ret

;------------------------------------------------------------------------------
; Code that runs at 15 MHz for the first time, called with a far CALL as a copy in the RAM at fast_ram. If the EPROMs
; or the RAM are too slow for 15 MHz, the computer must not hang, so this code does not use the EPROMs before they are
; checked. All jumps and calls are relative and stay inside fast_code to fast_code_end.
; Out: [fast_bad], [rom_fast], [clk_ticks]. The slow clock is back if there was an error.
;------------------------------------------------------------------------------
        .even
fast_code:
        xor     bp,bp                   ; errors
        to_15mhz
        pause
        in      al,#PPI_A
        test    al,#PA_SLOW
        je      fast_switched
        or      bp,#1                   ; the clock did not change

fast_switched:
        mov     cx,#CLOCK_SETTLE
        call    clock_pause
        call    clock_count
        mov     cx,#4                   ; EPROMs: 4 times the same sums as with the slow clock?

fast_eprom:
        push    cx
        call    rom_sums
        mov     si,#rom_slow
        mov     di,#rom_fast
        mov     cx,#4
        repe
        cmpsw
        pop     cx
        je      fast_eprom_good
        or      bp,#2

fast_eprom_good:
        loop    fast_eprom
        mov     bx,#0x40                ; RAM: copy 64 pieces of the EPROM with 256 bytes to the end of log_buf, compare
        xor     dx,dx

fast_memory_next:
        push    ds
        mov     ax,#ROMSEG
        mov     ds,ax
        mov     si,dx
        mov     di,#log_end-256
        mov     cx,#128
        rep
        movsw
        mov     si,dx
        mov     di,#log_end-256
        mov     cx,#128
        repe
        cmpsw
        pop     ds
        je      fast_memory_good
        or      bp,#4

fast_memory_good:
        add     dx,#0x0200
        dec     bx
        jne     fast_memory_next
        mov     cx,#0x0100              ; port chips: mask of the PIC and port B of the PPI, 256 values

fast_ports:
        mov     al,cl
        out     #PIC_DATA,al
        pause
        in      al,#PIC_DATA
        cmp     al,cl
        jne     fast_ports_bad
        not     al
        out     #PPI_B,al
        mov     ah,al
        pause
        in      al,#PPI_B
        cmp     al,ah
        je      fast_ports_next

fast_ports_bad:
        or      bp,#8

fast_ports_next:
        loop    fast_ports
        mov     al,#0xff                ; no interrupts
        out     #PIC_DATA,al
        mov     [fast_bad],bp
        or      bp,bp
        je      fast_end
        to_slow

fast_end:
        retf

;------------------------------------------------------------------------------
; How long do 120,000 CPU clocks take? Out: [clk_ticks] for all three timers. Changes AX, BX, CX, DX, SI, DI
; The V30 needs 7 + n clocks to shift a register by n bits. 600 shifts by 255 need 120,000 clocks more than 600
; shifts by 55; everything else (loop, wait states, time to start and stop the timers) is the same in both runs.
; The 8086 needs 8 + 4 * n clocks, so the same difference comes from shifts by 55 and by 5. clock_shifts sets the numbers.
; Timer 2 is the baud rate generator: usart_init has to follow.
; Each timer is latched and read before the next one is latched. The 8253 on the card holds only one value at a time: if
; several timers are latched together, only the first one stands still, and the others can be wrong by 256 ticks and more.
; The delay between the timers is the same in both runs.
;------------------------------------------------------------------------------
clock_count:
        mov     cl,[clk_short]
        call    clock_run
        push    bx
        push    si
        push    di
        mov     cl,[clk_long]
        call    clock_run
        pop     ax
        sub     di,ax
        pop     ax
        sub     si,ax
        pop     ax
        sub     bx,ax
        mov     [clk_ticks],bx
        mov     [clk_ticks+2],si
        mov     [clk_ticks+4],di
        ret

clock_run:                              ; one run. BX, SI, DI = ticks of the timers 0, 1, 2
        mov     al,#0x30                ; timer 0, 1, 2: mode 0, low and high byte
        out     #PIT_CTL,al
        pause
        mov     al,#0x70
        out     #PIT_CTL,al
        pause
        mov     al,#0xb0
        out     #PIT_CTL,al
        pause
        xor     al,al                   ; from 0 = 65536 downwards
        out     #PIT_CNT0,al
        pause
        out     #PIT_CNT0,al
        pause
        out     #PIT_CNT1,al
        pause
        out     #PIT_CNT1,al
        pause
        out     #PIT_CNT2,al
        pause
        out     #PIT_CNT2,al
        mov     dx,#600

clock_shift:
        shr     ax,cl
        dec     dx
        jne     clock_shift
        xor     al,al                   ; keep the value of timer 0 for reading
        out     #PIT_CTL,al
        pause
        in      al,#PIT_CNT0
        mov     bl,al
        pause
        in      al,#PIT_CNT0
        mov     bh,al
        neg     bx
        pause
        mov     al,#0x40                ; timer 1
        out     #PIT_CTL,al
        pause
        in      al,#PIT_CNT1
        mov     dl,al
        pause
        in      al,#PIT_CNT1
        mov     dh,al
        neg     dx
        mov     si,dx
        pause
        mov     al,#0x80                ; timer 2
        out     #PIT_CTL,al
        pause
        in      al,#PIT_CNT2
        mov     dl,al
        pause
        in      al,#PIT_CNT2
        mov     dh,al
        neg     dx
        mov     di,dx
        ret

;------------------------------------------------------------------------------
; Wait CX turns of LOOP, independent of the timers. 0 = 65536
;------------------------------------------------------------------------------
clock_pause:
        loop    clock_pause
        ret

;------------------------------------------------------------------------------
; Sums of all bytes of the four EPROMs. Out: [rom_fast] = 262 (even addresses from F8000), 260 (odd addresses),
; 261 (even addresses from FC000), 259 (odd addresses), without the check word at F800:7FFE.
; Changes AX, BX, CX, DX, SI, DI
;------------------------------------------------------------------------------
rom_sums:
        push    ds
        mov     ax,#ROMSEG
        mov     ds,ax
        xor     si,si
        mov     di,#rom_fast
        mov     cx,#0x2000
        call    rom_half
        mov     cx,#0x1fff
        call    rom_half
        pop     ds
        ret

rom_half:
        xor     bx,bx
        xor     dx,dx

rom_half_word:
        lodsw
        add     bl,al
        adc     bh,#0
        add     dl,ah
        adc     dh,#0
        loop    rom_half_word
        mov     ax,bx
        stosw
        mov     ax,dx
        stosw
        ret

fast_code_end:
IF fast_code_end-fast_code > log_buf-fast_ram
        FAIL
ENDIF

;------------------------------------------------------------------------------
; Monitor command Q (quartz): show and change the clock
; Q shows it, QS switches to the slow clock, QF to the fast one (15 MHz). QS and QF are unknown commands if there is no
; clock switch, or if the CPU is an 8086.
;------------------------------------------------------------------------------
cmd_q:
        call    skip_blanks             ; DL = first character that is not a blank
        cmp     dl,#'S
        je      cmd_q_switch
        cmp     dl,#'F
        jne     cmd_q_end

cmd_q_switch:
        test    byte ptr [board],#BOARD_SWITCH
        jne     cmd_q_change
        br      err_command

cmd_q_change:
        cmp     dl,#'F
        je      cmd_q_fast
        call    clock_slow
        jmp     cmd_q_next

cmd_q_fast:
        call    clock_15mhz

cmd_q_next:
        call    next_char

cmd_q_end:
        call    at_end                  ; nothing may follow
        jb      cmd_q_show
        br      err_syntax

cmd_q_show:
        pushf
        cli                             ; the measurement must not be interrupted
        call    clock_measure
        call    usart_baud              ; timer 2 was used
        popf
        call    new_line
        call    put_mhz
        br      new_line

;------------------------------------------------------------------------------
; Print AX = MHz * 100 with the output of the monitor
;------------------------------------------------------------------------------
put_mhz:
        push    ax
        push    bx
        push    cx
        push    dx
        xor     dx,dx
        mov     cx,#100
        div     cx
        push    dx
        call    put_dec
        mov     al,#'.
        call    put_char
        pop     ax
        aam                             ; AH = tenths, AL = hundredths
        add     ax,#0x3030
        push    ax
        mov     al,ah
        call    put_char
        pop     ax
        call    put_char
        push    di
        mov     di,#txt_mhz
        call    put_text
        pop     di
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

txt_mhz:
        .asciz  " MHz"
