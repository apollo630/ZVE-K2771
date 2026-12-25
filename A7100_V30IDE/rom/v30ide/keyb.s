;==============================================================================
; keyb.s - tests of USART and keyboard, before the screen works
;==============================================================================

;------------------------------------------------------------------------------
; Timer 2 as clock of the USART: 9600 baud * 16
; At 15 MHz a single access to the PIT could fail, and the keyboard would be dead until the next RESET. So the timer is
; read 16 times after loading: it counts down from 8. If more than 2 values are higher, it is loaded again (a single
; read can fail, too).
;------------------------------------------------------------------------------
usart_baud:
        push    ax
        push    bx
        push    cx
        mov     bl,#TIMER_REPEAT+1

usart_baud_load:
        mov     al,#0xb6                ; mode 3, low and high byte
        out     #PIT_CTL,al
        pause
        mov     al,#8
        out     #PIT_CNT2,al
        pause
        xor     al,al
        out     #PIT_CNT2,al
        pause                           ; the first value is loaded with the next clock
        mov     bh,#0                   ; number of good values
        mov     cx,#16

usart_baud_look:
        mov     al,#0x80                ; keep the value for reading
        out     #PIT_CTL,al
        pause
        in      al,#PIT_CNT2
        mov     ah,al
        pause
        in      al,#PIT_CNT2
        xchg    al,ah
        cmp     ax,#9
        adc     bh,#0                   ; 0 to 8: CF = 1
        pause
        loop    usart_baud_look
        cmp     bh,#14
        jnb     usart_baud_end
        dec     bl
        jne     usart_baud_load

usart_baud_end:
        pop     cx
        pop     bx
        pop     ax
        ret

;------------------------------------------------------------------------------
; Reset and set up the USART. AL = command word
; The four zeros bring it to a defined state, whatever it was doing.
;------------------------------------------------------------------------------
usart_init:
        push    ax
        push    cx
        call    usart_baud
        xor     al,al
        mov     cx,#4

usart_init_zero:
        call    usart_command
        loop    usart_init_zero
        mov     al,#0x80
        call    usart_command
        mov     al,#0x40                ; internal reset
        call    usart_command
        mov     al,#0xce                ; mode: 8 bits, no parity, 2 stop bits, clock / 16
        call    usart_command
        pop     cx
        pop     ax

usart_command:                          ; output with the recovery time of the USART, 16 periods of its clock = 2.1 us
        out     #USART_CTL,al
        pause
        pause
        ret

;------------------------------------------------------------------------------
; Send one character in the test loop of the card. Out: CF = 1: error
; Command 37H sets RTS, which connects the transmitter with the receiver. For the keyboard this is an interruption
; of its line for 1.2 ms. The K7637 takes it as its command 00H (reset) and answers with FF and 11H, see below.
;------------------------------------------------------------------------------
usart_loop:
        mov     al,#0x37                ; transmitter, DTR, receiver, error reset, RTS
        call    usart_init
        mov     byte ptr [keyb_pulse],#1
        in      al,#USART_DATA
        pause
        mov     al,#0x55
        out     #USART_DATA,al
        mov     ax,#T_USART
        call    time_set

usart_loop_wait:
        in      al,#USART_CTL
        test    al,#4                   ; everything sent?
        jne     usart_loop_sent
        call    time_over
        jnb     usart_loop_wait
        ret

usart_loop_sent:
        and     al,#0x38                ; parity, overrun or framing error?
        cmp     al,#1                   ; CF = 1 if 0
        cmc
        ret

;------------------------------------------------------------------------------
; Test USART/TIMER. Dots: 1 USART, 2 timer 2
;------------------------------------------------------------------------------
test_usart:
        call    clock_measure
        call    usart_loop
        call    act_dot
        cmp     byte ptr [clk_bad],#4   ; CF = 1 if timer 2 is good
        cmc
        call    act_dot
        call    act_line_end
        br      clock_report

;------------------------------------------------------------------------------
; Test KEYBOARD. Finds out which of two types is connected:
; 1. K7637.9x: answers the interruption of usart_loop with FF and 11H, without a request. The command "R" is
;    answered with FF and ESC [ 0 n.
; 2. K7672: says nothing. ESC c resets it and starts its self test, 11H reports the end. ESC [ 5 n asks for the
;    status, the answer is ESC [ 0 n = good or ESC [ 3 n = bad.
; More about both dialogues: original/docs/a7100-system.md.
; Dots: 1 self test good, 2 ready code 11H, 3 transmitter, 4 all characters have come, 5 all characters are right
;------------------------------------------------------------------------------
KEYB_SELFTEST = 0x01                    ; error bits in BL
KEYB_READY = 0x02
KEYB_TX = 0x04
KEYB_SILENT = 0x08
KEYB_CODE = 0x10

test_keyboard:
        xor     bl,bl
        cmp     byte ptr [keyb_pulse],#0
        jne     keyb_begin
        mov     ax,#T_KEYB              ; repetition of the test: interrupt the line again
        call    time_wait
        call    usart_loop

keyb_begin:
        mov     byte ptr [keyb_pulse],#0
        mov     al,#0x17                ; transmitter, DTR, receiver, error reset. RTS = 0: end of the test loop
        call    usart_init
        in      al,#USART_DATA          ; forget the test character
        mov     ax,#T_KEYB_FIRST
        call    keyb_wait
        jb      keyb_k7672
        mov     bh,#KEYB_CODE           ; K7637.9x: FF, 11H
        mov     ch,#0xff
        call    keyb_compare
        mov     ax,#T_KEYB_FIRST
        mov     bh,#KEYB_READY
        mov     ch,#0x11
        call    keyb_expect_ax
        mov     al,#'R
        call    keyb_send
        mov     bh,#KEYB_CODE
        mov     ch,#0xff
        call    keyb_expect
        jmp     keyb_status

keyb_k7672:
        mov     al,#0x1b
        call    keyb_send
        mov     al,#'c
        call    keyb_send
        mov     ax,#T_KEYB_RESET
        mov     bh,#KEYB_READY
        mov     ch,#0x11
        call    keyb_expect_ax
        mov     al,#0x1b
        call    keyb_send
        mov     al,#'[
        call    keyb_send
        mov     al,#'5
        call    keyb_send
        mov     al,#'n
        call    keyb_send

keyb_status:                            ; both types: ESC [ 0 n
        mov     bh,#KEYB_CODE
        mov     ch,#0x1b
        call    keyb_expect
        mov     ch,#'[
        call    keyb_expect
        mov     bh,#KEYB_SELFTEST
        mov     ch,#'0
        call    keyb_expect
        mov     bh,#KEYB_CODE
        mov     ch,#'n
        call    keyb_expect
        mov     cx,#5

keyb_dots:
        shr     bl,#1
        call    act_dot
        loop    keyb_dots
        ret

;------------------------------------------------------------------------------
; Wait for the character CH. Another one sets the error bits BH in BL
; keyb_expect: limit T_KEYB. keyb_expect_ax: limit AX. keyb_compare: AL is there already
;------------------------------------------------------------------------------
keyb_expect:
        mov     ax,#T_KEYB

keyb_expect_ax:
        call    keyb_wait
        jnb     keyb_compare
        or      bl,#KEYB_SILENT
        xor     al,al

keyb_compare:
        cmp     al,ch
        je      keyb_compare_end
        or      bl,bh

keyb_compare_end:
        ret

;------------------------------------------------------------------------------
; Wait for a character, at most AX milliseconds. Out: AL, CF = 1: nothing came
;------------------------------------------------------------------------------
keyb_wait:
        call    time_set

keyb_wait_loop:
        in      al,#USART_CTL
        test    al,#2                   ; RxRDY
        jne     keyb_wait_char
        call    time_over
        jnb     keyb_wait_loop
        ret

keyb_wait_char:
        pause
        in      al,#USART_DATA
        clc
        ret

;------------------------------------------------------------------------------
; Send the character AL to the keyboard
;------------------------------------------------------------------------------
keyb_send:
        push    ax
        mov     ax,#T_USART
        call    time_set

keyb_send_wait:
        in      al,#USART_CTL
        test    al,#1                   ; TxRDY
        jne     keyb_send_char
        call    time_over
        jnb     keyb_send_wait
        or      bl,#KEYB_TX

keyb_send_char:
        pop     ax
        out     #USART_DATA,al
        pause
        pause
        ret
