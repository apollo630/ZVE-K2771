;==============================================================================
; act_pic.s - ACT: PIC test and interrupt routines
;
; A7100 monitor/ACT ROM V1.1 (ZVE K2771.10), offset 0x3d07 of segment F800
;==============================================================================

act_vectors:
        .word   isr_npx,ROMSEG          ; interrupt vectors 20H to 27H during the ACT; IR0 coprocessor 8087
        .word   isr_break,ROMSEG        ; IR1 USART: BREAK
        .word   isr_timer0,ROMSEG       ; IR2 timer 0
        .word   isr_break,ROMSEG        ; IR3 ASP (bus line /INT3), not expected
        .word   isr_break,ROMSEG        ; IR4 printer (Centronics port), not expected
        .word   isr_kes,ROMSEG          ; IR5 KES (disk controller)
        .word   isr_keyboard,ROMSEG     ; IR6 USART: character received
        .word   isr_abs,ROMSEG          ; IR7 ABS or KGS

msg_interrupted:
        .byte   0xff,0x0d,0x0d
        .ascii  "<** INTERRUPTED **>"
        .byte   0x0d,0

ver_act_pic:
        .ascii  "86-09-10 2758-01-56AC106"

;------------------------------------------------------------------------------
; IR0: coprocessor
;------------------------------------------------------------------------------
isr_npx:
        push    ax
        nop                             ; FNCLEX without WAIT
        fnclex
        mov     byte ptr [act_int_flag],#0xff
        mov     al,#0xfd                ; only BREAK enabled
        out     #PIC_DATA,al
        nop
        mov     al,#0x20                ; EOI
        out     #PIC_CMD,al
        pop     ax
        iret

;------------------------------------------------------------------------------
; IR1: BREAK and unexpected interrupts. Abort the ACT and enter the monitor
;------------------------------------------------------------------------------
isr_break:
        cli
        in      al,#USART_DATA          ; clear the receive buffer
        lea     ax,[msg_interrupted]    ; "<** INTERRUPTED **>"
        push    ax
        call    act_print
        mov     al,#0xfd                ; only IR1 enabled
        out     #PIC_DATA,al
        nop
        mov     al,#0x20                ; end of interrupt
        out     #PIC_CMD,al

isr_break_wait:
        in      al,#USART_CTL           ; USART status
        test    al,#4                   ; TxEMPTY
        je      isr_break_wait
        call    screen_reset
        cli
        call    init_hw                 ; initialize the interfaces
        call    parity_reset            ; clear the parity error latches
        call    nmi_enable
        int     #3                      ; to the monitor
        iret

;------------------------------------------------------------------------------
; IR2: timer 0
;------------------------------------------------------------------------------
isr_timer0:
        push    ax
        mov     byte ptr [act_int_flag],#0xff
        mov     al,#0xfd                ; only IR1 enabled
        out     #PIC_DATA,al
        mov     al,#0x30                ; stop the timer: counter 0, mode 0, no count
        out     #PIT_CTL,al
        mov     al,#0x20                ; end of interrupt
        out     #PIC_CMD,al
        pop     ax
        iret

;------------------------------------------------------------------------------
; IR5: KES
;------------------------------------------------------------------------------
isr_kes:
        push    ax
        push    es
        push    ds
        seg     cs
        mov     ds,[mon_dseg]
        mov     byte ptr [act_int_flag],#0xff
        mov     al,#0x20                ; end of interrupt
        out     #PIC_CMD,al
        pop     ds
        pop     es
        pop     ax
        iret

;------------------------------------------------------------------------------
; IR6: character from the keyboard, printed as echo
;------------------------------------------------------------------------------
isr_keyboard:
        push    ax
        push    dx
        mov     byte ptr [act_int_flag],#0xff
        mov     al,#0xfd                ; only IR1 enabled
        out     #PIC_DATA,al
        in      al,#USART_DATA          ; character
        mov     [act_key],al

isr_keyb_wait:
        in      al,#USART_CTL           ; USART status
        test    al,#1                   ; TxRDY
        je      isr_keyb_wait
        mov     al,[act_key]
        and     byte ptr [act_key],#0x7f
        cmp     byte ptr [act_key],#0x20  ; printable?
        jb      isr_keyb_other
        cmp     byte ptr [act_key],#0x7f
        ja      isr_keyb_other
        jmp     isr_keyb_echo
        nop                             ; padding: the assembler had reserved a long jump

isr_keyb_other:
        mov     byte ptr [act_key],#0x3f  ; "?"

isr_keyb_echo:
        mov     dx,#0x0200
        in      al,dx
        test    al,#2                   ; IBF
        jne     isr_keyb_echo
        mov     dx,#0x0202
        mov     al,[act_key]
        out     dx,al
        mov     byte ptr [act_int_flag],#0xff
        nop
        mov     al,#0x20                ; end of interrupt
        out     #PIC_CMD,al
        pop     dx
        pop     ax
        iret

;------------------------------------------------------------------------------
; IR7: ABS
;------------------------------------------------------------------------------
isr_abs:
        push    ax
        mov     byte ptr [act_int_flag],#0xff
        mov     al,#0xfd                ; only IR1 enabled
        out     #PIC_DATA,al
        mov     dx,#0x0200
        mov     al,#0                   ; reset the interrupt request
        out     dx,al
        mov     al,#0x20                ; end of interrupt
        out     #PIC_CMD,al
        pop     ax
        iret

;------------------------------------------------------------------------------
; Initialize the PIC: vector 20H, no automatic EOI
;------------------------------------------------------------------------------
pic_init:
        push    bp
        mov     bp,sp
        mov     al,#0x17                ; ICW1: single, edge triggered, ICW4 needed
        out     #PIC_CMD,al
        mov     al,#0x20                ; ICW2: vectors 20H to 27H
        out     #PIC_DATA,al
        mov     al,#0x1d                ; ICW4: 8086 mode, buffered master
        out     #PIC_DATA,al
        pop     bp
        ret

;------------------------------------------------------------------------------
; Test of the interrupt controller
; Checks the mask register and the interrupts of timer 0, ABS (twice) and
; keyboard. The last one waits about 7 s for a key.
;------------------------------------------------------------------------------
pic_test:
        push    bp
        mov     bp,sp
        les     bx,[bp+4]
        seg     es
        mov     byte ptr [bx],#0xff
        seg     es
        mov     word ptr [bx+1],#msg_go ; "GO"
        seg     es
        mov     [bx+3],ax
        cli
        call    pic_init
        mov     al,#0xb9                ; mask register: write and read
        out     #PIC_DATA,al
        in      al,#PIC_DATA
        cmp     al,#0xb9
        je      pic_vectors
        mov     al,#0xfd                ; only IR1 enabled
        out     #PIC_DATA,al
        lea     ax,[msg_quest_blank]    ; "?"
        push    ax
        call    act_print
        les     bx,[bp+4]
        seg     es
        mov     byte ptr [bx],#0
        seg     es
        mov     word ptr [bx+1],#msg_nogo  ; "NOGO <--------"
        seg     es
        mov     [bx+3],ax
        br      pic_test_end

pic_vectors:
        xor     ax,ax                   ; vectors 20H to 27H
        mov     es,ax
        mov     di,#0x80
        mov     si,ax
        mov     bx,#act_vectors
        mov     cx,#0x20

pic_vector_loop:
        seg     cs
        mov     al,[bx+si]
        seg     es
        mov     [di],al
        inc     di
        inc     si
        loop    pic_vector_loop
        sti
        mov     byte ptr [act_int_flag],#0  ; flag: no interrupt yet
        cli
        mov     al,#0x30                ; counter 0, mode 0, low and high byte
        out     #PIT_CTL,al
        call    pic_init
        mov     al,#0xfb                ; enable IR2
        out     #PIC_DATA,al
        sti
        mov     al,#0x30                ; timer 0, mode 0, count 0202
        out     #PIT_CTL,al
        mov     al,#2
        out     #PIT_CNT0,al
        mov     al,#2
        out     #PIT_CNT0,al
        mov     ax,#0x0a
        or      ax,ax
        je      pic_timer_done

pic_timer_wait:
        mov     cl,#0x78                ; delay: shift by 120 bits, about 0.1 ms
        shr     cl,cl
        dec     ax
        jne     pic_timer_wait

pic_timer_done:
        call    pic_dot                 ; print the result of this check
        lea     ax,[msg_blank]
        push    ax
        call    act_print
        cli
        mov     byte ptr [act_int_flag],#0
        mov     dx,#0x0200              ; is INT set? The ABS sets it when it has processed a character, here the
                                        ; ones printed before
        mov     bx,#0x1e61              ; about 0.8 s

pic_abs_wait:
        mov     cl,#0x78                ; delay: shift by 120 bits, about 0.1 ms
        shr     cl,cl
        in      al,dx
        test    al,#4
        jne     pic_abs_active
        dec     bx
        jne     pic_abs_wait
        jmp     pic_abs_done
        nop                             ; padding: the assembler had reserved a long jump

pic_abs_active:
        mov     byte ptr [act_int_flag],#0xff

pic_abs_done:
        mov     al,#0                   ; reset the interrupt request
        out     dx,al
        call    pic_dot                 ; print the result of this check
        push    dx
        dec     byte ptr [act_column]   ; cursor position of the next dots
        dec     byte ptr [act_column]
        mov     byte ptr [act_int_flag],#0
        cli
        mov     dx,#0x0200
        mov     bx,#0x0222

pic_abs_pause:
        mov     cl,#0x78                ; pause of about 50 ms
        shr     cl,cl
        dec     bx
        jne     pic_abs_pause
        mov     al,#0
        out     dx,al
        call    pic_init
        mov     al,#0x7f                ; enable IR7
        out     #PIC_DATA,al

pic_abs_ready:
        mov     dx,#0x0200
        in      al,dx
        test    al,#2
        jne     pic_abs_ready
        mov     al,#0x2a                ; send "*": the ABS sets INT when it has processed the character
        mov     dx,#0x0202
        out     dx,al
        mov     ax,#0x0222              ; about 50 ms
        sti

pic_abs_int:
        cmp     byte ptr [act_int_flag],#0xff
        je      pic_abs_result
        mov     cl,#0x78                ; delay: shift by 120 bits, about 0.1 ms
        shr     cl,cl
        dec     ax
        jne     pic_abs_int

pic_abs_result:
        pop     dx
        call    pic_dot                 ; print the result of this check
        mov     byte ptr [act_int_flag],#0
        cli
        in      al,#USART_DATA          ; clear the receive buffer
        call    pic_init
        mov     al,#0xbf                ; enable IR6
        out     #PIC_DATA,al
        sti
        mov     ax,#0xfde7              ; time-out for the operator, about 7 s
        or      ax,ax
        je      pic_key_done
        cmp     byte ptr [act_key],#'A  ; BREAK before: do not wait
        jne     pic_key_wait
        jmp     pic_no_key
        nop                             ; padding: the assembler had reserved a long jump

pic_key_wait:
        mov     cl,#0x78                ; delay: shift by 120 bits, about 0.1 ms
        shr     cl,cl
        cmp     byte ptr [act_int_flag],#0xff
        je      pic_key_done
        dec     ax
        jne     pic_key_wait
        mov     byte ptr [act_key],#0x3f  ; no key

pic_no_key:
        mov     dx,#0x0200
        in      al,dx
        test    al,#2
        jne     pic_no_key
        mov     dx,#0x0202
        mov     al,#0x3f                ; "?" as echo
        out     dx,al
        mov     byte ptr [act_int_flag],#0xff

pic_key_done:
        call    pic_dot                 ; print the result of this check

pic_test_end:
        mov     al,#0xfd                ; only BREAK enabled
        out     #PIC_DATA,al
        pop     bp
        ret     #4

;------------------------------------------------------------------------------
; One dot if act_int_flag is set, else "?" and NOGO
;------------------------------------------------------------------------------
pic_dot:
        cmp     byte ptr [act_int_flag],#0
        je      pic_dot_bad
        lea     ax,[msg_dot]            ; "."
        push    ax
        call    act_print
        jmp     pic_dot_end
        nop                             ; padding: the assembler had reserved a long jump

pic_dot_bad:
        lea     ax,[msg_quest]          ; "?"
        push    ax
        call    act_print
        les     bx,[bp+4]
        seg     es
        mov     byte ptr [bx],#0
        seg     es
        mov     word ptr [bx+1],#msg_nogo  ; "NOGO <--------"
        seg     es
        mov     [bx+3],ax

pic_dot_end:
        inc     byte ptr [act_column]
        ret

ver_act_rom:
        .ascii  "86-09-10 2759-01-56AC106"
