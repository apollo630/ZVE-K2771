;==============================================================================
; mon_io.s - console, printer and host input/output
;
; A7100 monitor/ACT ROM V1.1 (ZVE K2771.10), offset 0x1970 of segment F800
;==============================================================================

;------------------------------------------------------------------------------
; Print the character AL on the console
; Handles Control-S/Q and Control-C of the keyboard before each character.
;------------------------------------------------------------------------------
put_char:
        push    ax
        call    poll_key                ; look at the keyboard
        pop     ax
        test    byte ptr [mon_flags],#0x80  ; stopped by Control-S?
        jne     put_char
        seg     cs
        cmp     byte ptr [cfg_has_ppi],#0
        je      put_serial
        test    byte ptr [mon_flags],#1 ; host at the parallel port
        jne     put_host

put_serial:
        seg     cs
        cmp     byte ptr [cfg_has_usart],#0
        je      put_host
        cmp     byte ptr [con_serial],#0xff  ; host at the serial port?
        jne     put_raw_terminal
        call    put_terminal
        push    ax                      ; wait for the acknowledge of the host

put_ack:
        call    poll_key                ; was a key pressed (Control-S, Control-C)?
        je      put_ack
        cmp     al,#0x7f                ; DEL = acknowledge
        je      put_ack_ok
        br      err_emds

put_ack_ok:
        pop     ax
        ret

put_host:
        seg     cs
        cmp     byte ptr [cfg_has_ppi],#0
        je      put_raw
        push    dx
        push    ax

put_host_ready:
        seg     cs
        mov     dx,[cfg_ppi_c]
        in      al,dx
        test    al,#0x80                ; PC7: buffer empty
        je      put_host_ready
        pop     ax
        seg     cs
        mov     dx,[cfg_ppi_a]
        out     dx,al
        cmp     al,#0x20
        jb      put_host_done           ; only visible characters move the cursor
        inc     byte ptr [column]

put_host_done:
        push    ax

put_host_taken:
        seg     cs
        mov     dx,[cfg_ppi_c]
        in      al,dx
        test    al,#0x80
        je      put_host_taken
        pop     ax
        pop     dx
        ret

;------------------------------------------------------------------------------
; Send the character AL without looking at the keyboard
;------------------------------------------------------------------------------
put_raw:
        seg     cs
        cmp     byte ptr [cfg_has_ppi],#0
        je      put_raw_serial
        test    byte ptr [mon_flags],#1 ; host computer connected?
        jne     put_host

put_raw_serial:
        seg     cs
        cmp     byte ptr [cfg_has_usart],#0
        je      put_raw_exit
        cmp     byte ptr [con_serial],#0xff  ; FF: host at the serial port
        je      put_raw_terminal
        br      err_emds

put_raw_exit:
        ret

put_raw_terminal:
        jmp     put_terminal
        nop                             ; padding: the assembler had reserved a long jump

;------------------------------------------------------------------------------
; Service: request to the host system, DCH and a word from the stack
;------------------------------------------------------------------------------
svc_isis:
        callf   save_regs,ROMSEG
        mov     al,#0xdc
        call    put_raw
        mov     es,[sav_ss]
        mov     bx,[sav_sp]
        seg     es
        mov     ax,[bx]
        inc     word ptr [sav_sp]
        inc     word ptr [sav_sp]
        call    put_raw
        test    byte ptr [mon_flags],#0x28
        jne     isis_step
        jmpf    resume,ROMSEG

isis_step:
        br      step_dispatch

;------------------------------------------------------------------------------
; Output to the screen (ABS/KGS) or to the serial port
; The A7100 has a screen controller on the system bus: ports 0200 and 0202.
;------------------------------------------------------------------------------
put_terminal:
        seg     cs
        cmp     byte ptr [cfg_has_usart],#0
        je      put_term_exit
        push    dx
        push    ax
        seg     cs
        cmp     byte ptr [cfg_has_abs],#0  ; ABS/KGS present?
        je      put_usart

put_abs_wait:
        seg     cs
        mov     dx,[cfg_abs_stat]
        in      al,dx
        test    al,#2                   ; input buffer full?
        jne     put_abs_wait
        pop     ax
        seg     cs
        mov     dx,[cfg_abs_data]
        test    al,#0x80
        jne     put_abs_7bit
        out     dx,al
        jmp     put_echo

put_abs_7bit:
        and     al,#0x7f                ; bit 7 is not sent, but kept in AL
        out     dx,al
        or      al,#0x80
        jmp     put_echo

put_usart:
        seg     cs
        mov     dx,[cfg_usart_ctl]
        in      al,dx
        test    al,#1                   ; transmitter ready?
        je      put_usart
        pop     ax
        seg     cs
        mov     dx,[cfg_usart_data]
        out     dx,al

put_echo:
        test    byte ptr [lp_echo],#1   ; Control-P: also to the printer
        je      put_column
        call    put_printer

put_column:
        cmp     al,#0x20
        jb      put_term_done
        inc     byte ptr [column]

put_term_done:
        pop     dx

put_term_exit:
        ret

;------------------------------------------------------------------------------
; Read a received character into AL from the active console
;------------------------------------------------------------------------------
get_raw:
        seg     cs
        cmp     byte ptr [cfg_has_ppi],#0
        je      get_usart
        test    byte ptr [mon_flags],#1 ; host computer connected?
        jne     get_host

;------------------------------------------------------------------------------
; Read a character from the USART
;------------------------------------------------------------------------------
get_usart:
        seg     cs
        cmp     byte ptr [cfg_has_usart],#0
        je      get_host
        push    dx
        seg     cs
        mov     dx,[cfg_usart_data]
        in      al,dx
        pop     dx
        ret

;------------------------------------------------------------------------------
; Read a character from the host at the parallel port
;------------------------------------------------------------------------------
get_host:
        seg     cs
        cmp     byte ptr [cfg_has_ppi],#0
        je      get_host_exit
        push    dx
        seg     cs
        mov     dx,[cfg_ppi_b]
        in      al,dx
        not     al                      ; lines are inverted
        pop     dx

get_host_exit:
        ret

;------------------------------------------------------------------------------
; Character received? ZF = 0: yes
;------------------------------------------------------------------------------
char_ready:
        seg     cs
        cmp     byte ptr [cfg_has_usart],#0
        je      host_ready
        test    byte ptr [mon_flags],#1 ; host computer connected?
        je      usart_ready

;------------------------------------------------------------------------------
; Character from the host at the parallel port? ZF = 0: yes
;------------------------------------------------------------------------------
host_ready:
        push    dx
        seg     cs
        cmp     byte ptr [cfg_has_ppi],#0
        je      char_ready_yes
        seg     cs
        mov     dx,[cfg_ppi_c]
        in      al,dx
        and     al,#2                   ; PC1
        jne     char_ready_yes
        pop     dx
        ret

char_ready_yes:
        or      al,#0xff
        pop     dx
        ret

;------------------------------------------------------------------------------
; Character in the USART? ZF = 0: yes
;------------------------------------------------------------------------------
usart_ready:
        push    dx
        seg     cs
        cmp     byte ptr [cfg_has_usart],#0
        je      usart_ready_no
        seg     cs
        mov     dx,[cfg_usart_ctl]
        in      al,dx
        and     al,#2                   ; RxRDY
        jne     char_ready_yes

usart_ready_no:
        pop     dx
        ret

;------------------------------------------------------------------------------
; Poll the keyboard, ZF = 1: no character. AL = character without bit 7
; Control-C (03) aborts, Control-S (13H) stops and Control-Q (11H) continues
; the output, Control-P (10H) switches the printer echo.
;------------------------------------------------------------------------------
poll_key:
        call    char_ready
        jne     poll_key_char
        ret

poll_key_char:
        call    get_raw
        mov     [last_char],al          ; with bit 7
        and     al,#0x7f
        cmp     al,#3
        jne     poll_ctrl_s
        br      control_c

poll_ctrl_s:
        cmp     al,#0x13
        jne     poll_ctrl_q
        or      byte ptr [mon_flags],#0x80  ; stop output
        mov     al,#0

poll_ctrl_q:
        cmp     al,#0x11
        jne     poll_ctrl_p
        and     byte ptr [mon_flags],#0x7f  ; continue output
        mov     al,#0

poll_ctrl_p:
        cmp     al,#0x10
        jne     poll_exit
        seg     cs
        cmp     byte ptr [cfg_has_ppi],#0
        je      poll_exit
        test    byte ptr [lp_echo],#1
        je      poll_lp_on
        and     byte ptr [lp_echo],#0xfe  ; printer off
        mov     al,#0
        jmp     poll_exit

poll_lp_on:
        or      byte ptr [lp_echo],#1   ; printer on
        call    printer_on
        mov     al,#0

poll_exit:
        or      al,al
        ret

;------------------------------------------------------------------------------
; Discard input until nothing arrives for one second
;------------------------------------------------------------------------------
flush_input:
        mov     cx,#0x03e8

flush_wait:
        call    char_ready
        jne     flush_char
        mov     ax,#1
        call    delay_ms                ; delay, AX = milliseconds
        loop    flush_wait
        ret

flush_char:
        call    get_raw
        jmp     flush_input

;------------------------------------------------------------------------------
; Service: print the character on the user stack
;------------------------------------------------------------------------------
svc_co:
        callf   save_regs,ROMSEG
        mov     es,[sav_ss]
        mov     bx,[sav_sp]
        seg     es
        mov     al,[bx]
        add     word ptr [sav_sp],#2    ; remove the parameter
        call    put_char
        test    byte ptr [mon_flags],#0x28
        jne     svc_step
        jmpf    resume,ROMSEG

svc_step:
        br      step_dispatch

;------------------------------------------------------------------------------
; Service: read a character, result in AL of the caller
;------------------------------------------------------------------------------
svc_ci:
        callf   save_regs,ROMSEG
        test    byte ptr [mon_flags],#1 ; host computer connected?
        jne     ci_request
        cmp     byte ptr [con_serial],#0xff  ; console at the serial port?
        jne     ci_wait

ci_request:
        mov     al,#0x95                ; 95 = "send a character" for the host
        call    put_raw

ci_wait:
        call    poll_key                ; was a key pressed (Control-S, Control-C)?
        je      ci_wait
        mov     [sav_ax],al             ; AL of the caller
        test    byte ptr [mon_flags],#0x28
        jne     svc_step
        jmpf    resume,ROMSEG

;------------------------------------------------------------------------------
; End of the command? CF = 1 at CR, ";" or ">"
;------------------------------------------------------------------------------
at_end:
        push    dx
        call    cur_char                ; DL = current character
        cmp     dl,#0x0d                ; end of the line?
        je      at_end_yes
        cmp     dl,#';
        je      at_end_yes
        cmp     dl,#'>
        je      at_end_yes
        clc
        pop     dx
        ret

at_end_yes:
        stc
        pop     dx
        ret

;------------------------------------------------------------------------------
; Print the text CS:DI, ends with 0
;------------------------------------------------------------------------------
put_text:
        push    ax

put_text_loop:
        seg     cs
        mov     al,[di]
        or      al,al
        je      put_text_end
        call    put_char
        inc     di
        jmp     put_text_loop

put_text_end:
        pop     ax
        ret

;------------------------------------------------------------------------------
; Print the address ES:BX as ssss:oooo and a blank
;------------------------------------------------------------------------------
put_address:
        push    ax
        mov     ax,es
        call    put_hex16               ; print AX hexadecimal
        mov     al,#0x3a                ; ':'
        call    put_char
        mov     ax,bx
        call    put_hex16               ; print AX hexadecimal
        mov     al,#0x20                ; blank
        call    put_char
        pop     ax
        ret

;------------------------------------------------------------------------------
; Print AX as 4 hexadecimal digits
;------------------------------------------------------------------------------
put_hex16:
        xchg    ah,al
        call    put_hex8                ; print AL hexadecimal
        xchg    ah,al

;------------------------------------------------------------------------------
; Print AL as 2 hexadecimal digits
;------------------------------------------------------------------------------
put_hex8:
        push    ax
        shr     al,#1
        shr     al,#1
        shr     al,#1
        shr     al,#1
        call    put_hex4
        pop     ax

;------------------------------------------------------------------------------
; Print the lower half of AL as hexadecimal digit
;------------------------------------------------------------------------------
put_hex4:
        push    ax
        and     al,#0x0f
        cmp     al,#9
        jna     put_hex4_digit
        add     al,#7                   ; "A" to "F"

put_hex4_digit:
        add     al,#0x30
        call    put_char
        pop     ax
        ret

;------------------------------------------------------------------------------
; New line
;------------------------------------------------------------------------------
new_line:
        push    ax
        mov     al,#0x0d
        call    put_char
        mov     al,#0x0a
        call    put_char
        pop     ax
        mov     byte ptr [column],#1
        ret

;------------------------------------------------------------------------------
; Print AX as unsigned decimal number without leading zeros
;------------------------------------------------------------------------------
put_dec:
        push    dx
        mov     bx,#0x2710              ; 10000
        mov     ch,#0                   ; CH = 0 as long as only zeros were found

put_dec_loop:
        xor     dx,dx
        div     bx
        cmp     bl,#1                   ; the last digit is always printed
        je      put_dec_digit
        or      ch,al
        je      put_dec_next

put_dec_digit:
        add     al,#0x30
        call    put_char

put_dec_next:
        push    dx
        mov     ax,bx
        cwd
        mov     bx,#0x0a                ; BX = BX / 10
        div     bx
        or      ax,ax
        jne     put_dec_more
        pop     dx
        pop     dx
        ret

put_dec_more:
        mov     bx,ax
        pop     ax
        jmp     put_dec_loop

;------------------------------------------------------------------------------
; Disassemble one instruction at ES:BX and print the line
; Returns BX = next instruction and AL = dasm_flags (see there).
;------------------------------------------------------------------------------
show_instr:
        push    cx
        push    dx
        push    si
        push    di
        call    new_line
        call    put_address             ; print ES:BX as segment:offset
        push    bx
        call    disassemble
        xchg    ax,dx
        pop     si
        cld

show_instr_bytes:
        seg     es
        lodsb
        call    put_hex8                ; bytes of the instruction
        cmp     bx,si
        ja      show_instr_bytes
        mov     al,#0x1a                ; text starts in column 26
        call    tab_to
        mov     cl,[dasm_len]
        mov     ch,#0
        lea     si,[dasm_buf]

show_instr_text:
        lodsb
        call    put_char
        loop    show_instr_text
        xchg    ax,dx
        pop     di
        pop     si
        pop     dx
        pop     cx
        ret

;------------------------------------------------------------------------------
; Send a character to the printer
;------------------------------------------------------------------------------
put_printer:
        push    ax
        seg     cs
        mov     dx,[cfg_ppi_a]

printer_wait:
        call    poll_key                ; the keyboard can stop it
        test    byte ptr [lp_echo],#1
        je      printer_send
        in      al,dx
        test    al,#1                   ; PBUSY
        jne     printer_wait

printer_send:
        pop     ax
        call    printer_char
        ret

;------------------------------------------------------------------------------
; Printer output with page control
;------------------------------------------------------------------------------
printer_char:
        seg     cs
        mov     dx,[cfg_ppi_b]
        cmp     al,#0x0a
        jne     printer_byte
        inc     byte ptr [lp_lines]
        cmp     byte ptr [lp_lines],#0x40  ; 64 lines per page
        jne     printer_byte
        mov     byte ptr [lp_lines],#0
        push    ax
        mov     al,#0x0c                ; form feed
        out     dx,al
        pop     ax
        jmp     printer_strobe

printer_byte:
        out     dx,al

printer_strobe:
        push    ax
        mov     al,#7                   ; PC3 = 1: STROBE on
        seg     cs
        mov     dx,[cfg_ppi_ctl]
        out     dx,al
        mul     al,al
        mov     al,#6                   ; PC3 = 0: STROBE off
        out     dx,al
        pop     ax
        ret

;------------------------------------------------------------------------------
; Switch the printer on (Control-P)
;------------------------------------------------------------------------------
printer_on:
        push    ax
        push    dx
        push    si
        seg     cs
        mov     dx,[cfg_ppi_ctl]
        mov     byte ptr [lp_lines],#0
        mov     al,#0x94                ; port A input, port B output (mode 1)
        out     dx,al
        mov     al,#9                   ; PC4 = 1: direction output
        out     dx,al
        mov     ax,#0x7f                ; DEL clears the printer buffer
        call    put_printer
        lea     si,[lp_init]
        call    printer_string
        pop     si
        pop     dx
        pop     ax
        ret

;------------------------------------------------------------------------------
; Send a counted string CS:SI to the printer
;------------------------------------------------------------------------------
printer_string:
        push    cx
        seg     cs
        lodsb
        or      al,al
        je      printer_string_end
        mov     cl,al
        mov     ch,#0

printer_string_loop:
        seg     cs
        lodsb
        call    put_printer
        loop    printer_string_loop

printer_string_end:
        pop     cx
        ret
