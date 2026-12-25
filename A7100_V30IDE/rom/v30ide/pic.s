;==============================================================================
; pic.s - interrupt controller: initialisation, test, interrupt routines
;
; Interrupts of the A7100: IR0 coprocessor, IR1 BREAK key, IR2 timer 0, IR3 ASP, IR4 printer, IR5 KES, IR6 keyboard,
; IR7 ABS or KGS. Vectors 20H to 27H. An interrupt routine that is used for a test only stores a flag. It masks all
; interrupts except BREAK.
;==============================================================================
MASK_BREAK = 0xfd               ; only BREAK enabled

;------------------------------------------------------------------------------
; Initialize the PIC, all interrupts masked. Changes AL. Interrupts must be disabled: ICW1 clears the mask, so until
; the last instruction a request would be taken with a wrong vector.
;------------------------------------------------------------------------------
pic_init:
        mov     al,#0x17                ; ICW1: single, edge triggered, ICW4 follows
        out     #PIC_CMD,al
        pause
        mov     al,#0x20                ; ICW2: vectors from 20H on
        out     #PIC_DATA,al
        pause
        mov     al,#0x1d                ; ICW4: 8086, buffered master, end of interrupt by command
        out     #PIC_DATA,al
        pause
        mov     al,#0xff
        out     #PIC_DATA,al
        ret

;------------------------------------------------------------------------------
; Enable only the interrupts of the mask AL (0 = enabled). Requests from the past are forgotten
;------------------------------------------------------------------------------
pic_enable:
        cli
        push    ax
        call    pic_init
        mov     byte ptr [act_int_flag],#0
        pop     ax
        out     #PIC_DATA,al
        sti
        ret

;------------------------------------------------------------------------------
; Wait for the interrupt, at most AX milliseconds. CF = 1: it did not come. Interrupts are disabled then
;------------------------------------------------------------------------------
pic_wait:
        call    time_set

pic_wait_loop:
        cmp     byte ptr [act_int_flag],#0  ; CF = 0
        jne     pic_wait_end
        call    time_over
        jnb     pic_wait_loop

pic_wait_end:
        cli
        ret

;------------------------------------------------------------------------------
; Test PIC
; Dots: 1 mask register and interrupt of timer 0, 2 the terminal card sets INT, 3 "*" printed and interrupt of the
; terminal card, 4 time for a key, which is printed ("?" = none). Keys: A = go to the monitor, C = all tests, but no
; automatic boot, T = boot the file "test", blank = repeat this test until another key is pressed (not "?").
;------------------------------------------------------------------------------
test_pic:
        cli
        mov     byte ptr [tmr_again],#0
        call    pic_init
        mov     al,#0xb9                ; mask register: write and read
        out     #PIC_DATA,al
        pause
        in      al,#PIC_DATA
        cmp     al,#0xb9
        je      pic_vectors
        stc                             ; without the PIC there is nothing more to test
        call    act_dot
        br      pic_end

pic_vectors:
        push    ds
        pop     es
        mov     di,#0x80
        mov     si,#pic_routines
        mov     cx,#8

pic_vector:
        seg     cs
        lodsw
        stosw
        mov     ax,cs
        stosw
        loop    pic_vector

        ; Timer 0: interrupt after 514 ticks = 0.4 ms. Repeated after an error, see TIMER_REPEAT
        mov     cx,#TIMER_REPEAT+1

pic_timer:
        mov     al,#0x30
        out     #PIT_CTL,al
        mov     al,#0xfb                ; IR2
        call    pic_enable
        mov     al,#2
        out     #PIT_CNT0,al
        pause
        out     #PIT_CNT0,al
        mov     ax,#20
        call    pic_wait
        jnb     pic_timer_dot
        inc     byte ptr [tmr_again]    ; keeps CF
        loop    pic_timer               ; keeps CF, too
        dec     byte ptr [tmr_again]    ; the last one was no repetition

pic_timer_dot:
        call    act_dot

        ; INT of the terminal card: it was set after the last character
        mov     bl,#ABS_INT
        call    screen_set
        call    act_dot

        ; Interrupt of the terminal card after one more character
        mov     ax,#50                  ; time for all characters up to here
        call    time_wait
        xor     al,al                   ; clear INT
        mov     dx,#ABS_STAT
        out     dx,al
        mov     al,#0x7f                ; IR7
        call    pic_enable
        mov     al,#'*
        call    act_putc
        mov     ax,#100
        call    pic_wait
        call    act_dot

        ; Keyboard: time for the operator
        cmp     byte ptr [act_key],#'A  ; BREAK at the start
        je      pic_end
        mov     cl,[act_column]
        call    to_info
        call    act_print
        .asciz  "KEYS: A=ABORT C=NO BOOT T=TEST"
        mov     al,#8                   ; cursor back to the dots

pic_back:
        call    act_putc_raw
        dec     byte ptr [act_column]
        cmp     [act_column],cl
        jne     pic_back
        mov     byte ptr [act_key],#'?  ; no key
        mov     al,#0x16                ; transmitter off: the wiring for the keyboard K7672 connects TxRDY with IR6, too
        out     #USART_CTL,al
        pause
        pause
        in      al,#USART_DATA          ; forget older characters
        mov     al,#0xbd                ; IR6 and BREAK
        call    pic_enable
        mov     ax,#T_KEY
        call    pic_wait
        mov     al,#0x17                ; transmitter on
        out     #USART_CTL,al
        mov     al,[act_key]
        cmp     al,#0x7f                ; DEL
        je      pic_key_dot
        call    act_putc

pic_key_dot:
        clc                             ; no key is no error
        call    act_dot

pic_end:
        mov     al,#MASK_BREAK
        out     #PIC_DATA,al
        sti
        call    act_line_end
        cmp     byte ptr [tmr_again],#0
        je      pic_end_ret
        call    act_print
        .asciz  "  TIMER INTERRUPT,"
        mov     al,[tmr_again]
        call    act_repetitions

pic_end_ret:
        ret

pic_routines:
        .word   isr_break               ; IR0 is not expected
        .word   isr_break
        .word   isr_timer0
        .word   isr_break               ; IR3, IR4 are not expected
        .word   isr_break
        .word   isr_flag                ; IR5 KES
        .word   isr_keyboard
        .word   isr_screen

;------------------------------------------------------------------------------
; Interrupt routines
;------------------------------------------------------------------------------
isr_keyboard:                           ; IR6: store the key as capital letter
        push    ax
        push    ds
        xor     ax,ax
        mov     ds,ax
        in      al,#USART_DATA
        and     al,#0x7f
        cmp     al,#'a
        jb      isr_keyboard_low
        cmp     al,#'z
        ja      isr_keyboard_store
        sub     al,#0x20

isr_keyboard_low:
        cmp     al,#0x20
        jnb     isr_keyboard_store
        mov     al,#'?

isr_keyboard_store:
        mov     [act_key],al
        jmp     isr_flag_store

isr_timer0:                             ; IR2: stop the timer
        push    ax
        mov     al,#0x30
        out     #PIT_CTL,al
        pop     ax
        jmp     isr_flag

isr_screen:                             ; IR7: clear INT
        push    ax
        push    dx
        xor     al,al
        mov     dx,#ABS_STAT
        out     dx,al
        pop     dx
        pop     ax

isr_flag:
        push    ax
        push    ds
        xor     ax,ax
        mov     ds,ax

isr_flag_store:
        mov     byte ptr [act_int_flag],#0xff
        mov     al,#MASK_BREAK
        out     #PIC_DATA,al
        pause
        mov     al,#0x20                ; end of interrupt
        out     #PIC_CMD,al
        pop     ds
        pop     ax
        iret

;------------------------------------------------------------------------------
; IR1: BREAK key. Stop the ACT and go to the monitor
;------------------------------------------------------------------------------
isr_break:
        cli
        cld
        xor     ax,ax
        mov     ds,ax
        in      al,#USART_DATA          ; forget the character
        mov     al,#0x20                ; end of interrupt
        out     #PIC_CMD,al
        call    act_print
        .byte   0x0d,0x0d
        .ascii  "<** INTERRUPTED **>"
        .byte   0x0d,0
        call    act_exit
        int     #3                      ; to the monitor
        br      mon_start               ; after the command G
