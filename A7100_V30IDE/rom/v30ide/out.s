;==============================================================================
; out.s - output of the self test ACT, frame around a single test
;
; The terminal card needs about 9 s after RESET (KGS). Until then (act_out_on = 0) the output goes into the buffer
; log_buf in the RAM, and log_show prints it as soon as the card is ready. So all tests print in the same way, and the
; screen shows everything in the order in which it happened.
; The routines keep all registers and need DS = 0.
;
; Columns: 1 name of the test, 16 dots, 29 explanation, 62 result.
;==============================================================================
COL_DOTS = 16
COL_INFO = 29
COL_READY = 62
COL_NOGO = 64
COL_GO = 65

;------------------------------------------------------------------------------
; Print the character AL. 0D = new line
;------------------------------------------------------------------------------
act_putc:
        cmp     al,#0x0d
        je      act_newline
        inc     byte ptr [act_column]

act_putc_raw:                           ; without a change of act_column
        push    ax
        push    dx
        cmp     byte ptr [act_out_on],#0
        je      act_putc_log
        mov     ah,al
        mov     dx,#ABS_STAT
        in      al,dx
        test    al,#2                   ; IBF = 1: the card has not taken the last character yet
        je      act_putc_free
        push    ax
        mov     ax,#T_CHAR
        call    time_set
        pop     ax

act_putc_wait:
        in      al,dx
        test    al,#2
        je      act_putc_free
        call    time_over
        jnb     act_putc_wait
        mov     al,#1                   ; one series of beeps
        br      fatal_screen            ; fatal error 4

act_putc_free:
        mov     al,ah
        mov     dx,#ABS_DATA
        out     dx,al

act_putc_end:
        pop     dx
        pop     ax
        ret

act_putc_log:
        call    log_char
        jmp     act_putc_end

act_putc_safe:                          ; print AL only if it is a printable character
        cmp     al,#0x20
        jb      act_putc_skip
        cmp     al,#0x7f
        jb      act_putc

act_putc_skip:
        ret

;------------------------------------------------------------------------------
; New line
;------------------------------------------------------------------------------
act_newline:
        push    ax
        mov     byte ptr [act_column],#1
        mov     al,#0x0d
        call    act_putc_raw
        cmp     byte ptr [act_out_on],#0  ; the buffer only contains 0D
        je      act_newline_end
        mov     al,#0x0a
        call    act_putc_raw

act_newline_end:
        pop     ax
        ret

;------------------------------------------------------------------------------
; Go to column AL. One blank if the column is already behind it
;------------------------------------------------------------------------------
act_tab:
        push    ax
        push    cx
        mov     cl,al
        cmp     byte ptr [act_out_on],#0
        jne     act_tab_blank
        mov     [act_column],cl
        cmp     word ptr [log_ptr],#log_end-2
        ja      act_tab_end
        mov     al,#9                   ; in the buffer: 09 and the column
        call    log_char
        mov     al,cl
        call    log_char
        jmp     act_tab_end

act_tab_blank:
        cmp     [act_column],cl
        je      act_tab_end
        mov     al,#0x20
        call    act_putc
        cmp     [act_column],cl
        jb      act_tab_blank

act_tab_end:
        pop     cx
        pop     ax
        ret

;------------------------------------------------------------------------------
; Buffer for the time without a screen: characters, 09 and a column, 01 and the address of a text. So the longest
; possible output (3 OPS, all tests bad and repeated) fits. If it is full, the rest is lost.
;------------------------------------------------------------------------------
log_char:
        push    bx
        mov     bx,[log_ptr]
        cmp     bx,#log_end
        jnb     log_char_end
        mov     [bx],al
        inc     word ptr [log_ptr]

log_char_end:
        pop     bx
        ret

log_show:                               ; the screen works now: print the buffer, changes SI
        push    ax
        mov     byte ptr [act_out_on],#1
        mov     byte ptr [act_column],#1
        mov     si,#log_buf

log_show_next:
        cmp     si,[log_ptr]
        jnb     log_show_end
        lodsb
        cmp     al,#1
        je      log_show_text
        cmp     al,#9
        je      log_show_tab
        call    act_putc
        jmp     log_show_next

log_show_tab:
        lodsb
        call    act_tab
        jmp     log_show_next

log_show_text:
        lodsw
        push    si
        mov     si,ax
        call    act_text
        pop     si
        jmp     log_show_next

log_show_end:
        cmp     byte ptr [act_column],#1  ; the buffer was full
        je      log_show_ret
        call    act_newline

log_show_ret:
        pop     ax
        ret

;------------------------------------------------------------------------------
; Print the text that follows the CALL instruction, it ends with 0
;------------------------------------------------------------------------------
act_print:
        push    bp
        mov     bp,sp
        push    si
        mov     si,[bp+2]
        call    act_text
        mov     [bp+2],si               ; continue behind the text
        pop     si
        pop     bp
        ret

;------------------------------------------------------------------------------
; Print the text CS:SI, it ends with 0. Out: SI behind the text
;------------------------------------------------------------------------------
act_text:
        push    ax
        cmp     byte ptr [act_out_on],#0
        je      act_text_log

act_text_next:
        seg     cs
        lodsb
        or      al,al
        je      act_text_end
        call    act_putc
        jmp     act_text_next

act_text_log:                           ; in the buffer: 01 and the address of the text
        cmp     word ptr [log_ptr],#log_end-3
        ja      act_text_count
        mov     al,#1
        call    log_char
        mov     ax,si
        call    log_char
        mov     al,ah
        call    log_char

act_text_count:                         ; go to its end and count the columns
        seg     cs
        lodsb
        or      al,al
        je      act_text_end
        inc     byte ptr [act_column]
        cmp     al,#0x0d
        jne     act_text_count
        mov     byte ptr [act_column],#1
        jmp     act_text_count

act_text_end:
        pop     ax
        ret

;------------------------------------------------------------------------------
; Print AX as decimal number
;------------------------------------------------------------------------------
act_dec:
        push    ax
        push    cx
        push    dx
        xor     dx,dx
        mov     cx,#10
        div     cx
        or      ax,ax
        je      act_dec_digit
        call    act_dec                 ; first the digits in front of it

act_dec_digit:
        mov     al,dl
        add     al,#'0
        call    act_putc
        pop     dx
        pop     cx
        pop     ax
        ret

;------------------------------------------------------------------------------
; Print AX = MHz * 100 as "15.00 MHz"
;------------------------------------------------------------------------------
act_mhz:
        push    ax
        push    cx
        push    dx
        xor     dx,dx
        mov     cx,#100
        div     cx
        call    act_dec
        mov     al,#'.
        call    act_putc
        mov     ax,dx
        aam                             ; AH = tenths, AL = hundredths
        add     ax,#0x3030
        xchg    al,ah
        call    act_putc
        mov     al,ah
        call    act_putc
        call    act_print
        .asciz  " MHz"
        pop     dx
        pop     cx
        pop     ax
        ret

;------------------------------------------------------------------------------
; Print AX or AL as hexadecimal number
;------------------------------------------------------------------------------
act_hex16:
        xchg    al,ah
        call    act_hex8
        xchg    al,ah

act_hex8:
        push    ax
        push    cx
        mov     cl,#4
        shr     al,cl
        call    act_hex4
        pop     cx
        pop     ax

act_hex4:
        push    ax
        and     al,#0x0f
        add     al,#'0
        cmp     al,#'9
        jna     act_hex4_print
        add     al,#7                   ; "A" to "F"

act_hex4_print:
        call    act_putc
        pop     ax
        ret

;------------------------------------------------------------------------------
; Result of one check: "." or, if CF = 1, "?"
; act_dot also prints a blank. act_skip prints "-" for a check that is not possible here.
;------------------------------------------------------------------------------
act_dot:
        call    act_mark
        push    ax
        mov     al,#0x20
        call    act_putc
        pop     ax
        ret

act_mark:
        push    ax
        mov     al,#'.
        jnb     act_mark_print
        mov     byte ptr [line_bad],#1
        mov     al,#'?

act_mark_print:
        call    act_putc
        pop     ax
        ret

act_skip:
        call    act_print
        .asciz  "- "
        ret

;------------------------------------------------------------------------------
; Go to the column for the dots or for the explanation
;------------------------------------------------------------------------------
to_dots:
        push    ax
        mov     al,#COL_DOTS
        jmp     to_column

to_info:
        push    ax
        mov     al,#COL_INFO

to_column:
        call    act_tab
        pop     ax
        ret

;------------------------------------------------------------------------------
; Print GO or NOGO at the end of a line, start a new line. An error is noted for the test
;------------------------------------------------------------------------------
act_line_end:
        push    ax
        cmp     byte ptr [line_bad],#0
        jne     act_line_nogo
        mov     al,#COL_GO
        call    act_tab
        call    act_print
        .byte   'G,'O,0x0d,0
        jmp     act_line_done

act_line_nogo:
        mov     byte ptr [line_bad],#0
        mov     byte ptr [test_bad],#1
        mov     al,#COL_NOGO
        call    act_tab
        call    act_print
        .ascii  "NOGO <--------"
        .byte   0x0d,0

act_line_done:
        pop     ax
        ret

;------------------------------------------------------------------------------
; Run one test of the ACT
; In: SI = text for the start of the line (CS), BX = routine. The routine prints its dots with act_dot. If it prints
; more than one line, it ends the other lines itself with act_line_end or act_newline.
; A test that fails at 15 MHz is repeated with the slow clock. If it passes there, the clock is the reason, and the
; computer stays at the slow clock. If it fails again, the clock is not the reason, and it goes back to 15 MHz.
; In both cases the ACT ends with NOGO.
; Out: CF = 1: the test failed with the present clock. Changes all registers.
;------------------------------------------------------------------------------
run_test:
        push    bx
        call    act_text
        call    run_once
        pop     bx
        jnb     run_test_end            ; good
        mov     byte ptr [act_total],#0
        call    clock_test
        jne     run_test_failed         ; the slow clock was on already
        call    clock_slow
        push    bx
        call    act_print
        .asciz  "  AT "
        mov     ax,[clk_slow]
        call    act_mhz
        call    run_once
        pop     bx
        jb      run_test_back
        call    act_print
        .asciz  "  "
        mov     ax,[clk_fast]
        call    act_mhz
        call    act_print
        .asciz  " IS TOO FAST FOR THIS TEST, STAYING AT "
        mov     ax,[clk_slow]
        call    act_mhz
        call    act_newline
        clc

run_test_end:
        ret

run_test_back:
        call    clock_15mhz

run_test_failed:
        stc
        ret

run_once:                               ; one run of the routine BX, CF = 1: error
        call    to_dots
        mov     byte ptr [line_bad],#0
        mov     byte ptr [test_bad],#0
        call    bx
        cmp     byte ptr [act_column],#1  ; end the last line
        je      run_once_end
        call    act_line_end

run_once_end:
        cmp     byte ptr [test_bad],#1  ; CF = 1 if 0
        cmc
        ret
