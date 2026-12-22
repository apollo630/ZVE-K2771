;==============================================================================
; act_init.s - reset entry, RAM initialisation, USART/timer and keyboard test
;
; A7100 monitor/ACT ROM V1.1 (ZVE K2771.10), offset 0x3684 of segment F800
;==============================================================================

;------------------------------------------------------------------------------
; Entry after RESET (rom_reset jumps to it)
; Tests which are possible without RAM and without screen. The results are
; collected in the RAM cell 0:0401.
; Bits of 0:0401: 0 USART bad, 1 timer 2 bad, 2 keyboard self test not "0", 3
; ready code 11H missing, 4 transmitter not ready, 5 no answer, 6 wrong code,
; 7 the keyboard has sent a character without a request (K7637.9x)
;------------------------------------------------------------------------------
act_reset:
        cli
        seg     cs                      ; data segment of the monitor (0)
        mov     ds,[mon_dseg]
        seg     cs
        mov     ss,[mon_dseg]
        lea     sp,[mon_stack]
        mov     al,#0x94                ; PPI: A input mode 0, B output mode 1
        out     #PPI_CTL,al
        mov     al,#0x0e                ; PC7 = 0: NMI disabled
        out     #PPI_CTL,al
        mov     al,#9                   ; PC4 = 1
        out     #PPI_CTL,al
        xor     bx,bx                   ; clear the parity errors, see parity_reset. NMI stays disabled, the
                                        ; parity bits in the RAM are still random
        mov     es,bx
        mov     bx,#0x0400
        seg     es
        mov     byte ptr [bx],#0
        seg     es
        mov     byte ptr [bx],#0
        seg     es
        mov     byte ptr [bx],#0x0e
        seg     es
        mov     byte ptr [bx],#0x0e
        mov     al,#1
        out     #OPS_PER0,al
        out     #OPS_PER1,al
        out     #OPS_PER2,al
        out     #OPS_PER3,al
        inc     bx                      ; RAM cell 0:0401
        mov     ax,#0xa55a              ; test pattern A55A and its complement
        mov     dx,ax
        not     dx
        seg     es
        mov     [bx],al
        seg     es
        cmp     [bx],al
        je      cell_invert

fatal_cell:
        mov     di,#0xffff              ; fatal error 1: cells 0:0400/0401 defective, endless beeps (no RAM is
                                        ; used)
        mov     al,#0x0d                ; set PC6 (tone output)
        out     #PPI_CTL,al
        mov     al,#0x0c                ; clear PC6 (tone output)
        out     #PPI_CTL,al
        dec     di
        je      fatal_cell_exit
        mov     ax,#0x01f4              ; about 50 ms
        or      ax,ax
        je      fatal_cell_test

fatal_cell_delay:
        mov     cx,#0x1d                ; inner loop: about 0.1 ms

fatal_cell_loop:
        loop    fatal_cell_loop
        dec     ax

fatal_cell_test:
        jne     fatal_cell_delay
        loop    fatal_cell

fatal_cell_exit:
        nop

cell_invert:
        seg     es
        not     byte ptr [bx]
        seg     es
        cmp     [bx],dl
        je      cell_zero
        jmp     fatal_cell

cell_zero:
        xor     ax,ax                   ; no error until now
        seg     es
        mov     [bx],al
        seg     es
        cmp     [bx],al
        je      cell_ok
        jmp     fatal_cell

cell_ok:
        mov     ax,#0x56ce              ; delay of about 2 s: the cards and the keyboard start. The USART is not
                                        ; initialised yet and does not receive
        or      ax,ax
        je      start_delay_test

start_delay:
        mov     cx,#0x1d                ; inner loop: about 0.1 ms

start_delay_loop:
        loop    start_delay_loop
        dec     ax

start_delay_test:
        jne     start_delay
        br      timer2_test             ; test of timer 2 and USART

reset_cont1:
        nop
        br      keyb_test               ; test of the keyboard

;------------------------------------------------------------------------------
; Interrupt controller, tone and wait for the BREAK key
;------------------------------------------------------------------------------
reset_cont2:
        mov     al,#0x17                ; ICW1: single, edge triggered, ICW4 needed
        out     #PIC_CMD,al
        mov     al,#0x20                ; ICW2: vector 20H
        out     #PIC_DATA,al
        mov     al,#0x0f                ; ICW4: 8086 mode, automatic EOI, buffered master
        out     #PIC_DATA,al
        mov     al,#0xff                ; all interrupts masked
        out     #PIC_DATA,al
        mov     al,#0x0a                ; OCW3: the next read access gets IRR
        out     #PIC_CMD,al
        mov     cx,#0x3333

start_tone:
        mov     al,#0x0d                ; toggle PC6: long tone
        out     #PPI_CTL,al
        mov     al,#0x0c                ; clear PC6 (tone output)
        out     #PPI_CTL,al
        loop    start_tone
        xor     ax,ax
        mov     [act_key],al
        xor     bl,bl
        mov     dx,#0x4444              ; about 2 s

break_wait:
        mov     cl,#0x78                ; delay: shift by 120 bits, about 0.1 ms
        shr     cl,cl
        in      al,#PIC_CMD
        and     al,#2                   ; IR1 = BREAK of the USART
        or      bl,al
        dec     dx
        jne     break_wait
        or      bl,bl
        jne     break_found
        br      ram_init                ; normal case: initialize and test the RAM

break_found:
        mov     byte ptr [act_key],#0x41  ; like key "A": abort the ACT, leave the RAM unchanged

;------------------------------------------------------------------------------
; Wait for the ABS or KGS, which first executes its own self test. The RAM test
; has taken the time already, so the delay is shorter for much RAM.
;------------------------------------------------------------------------------
reset_cont3:
        cmp     bx,#0xa55a              ; A55A = RAM test done
        je      delay_by_size
        mov     ax,#0xffff
        jmp     abs_delay_start
        nop                             ; padding: the assembler had reserved a long jump

delay_by_size:
        xor     ax,ax
        cmp     word ptr [act_ram_end],#0x8000  ; 512 KByte and more: no delay
        jnb     abs_delay_start
        mov     si,[act_ram_end]
        shl     si,#1
        mov     ax,#0xffff
        sub     ax,si

abs_delay_start:
        or      ax,ax
        je      abs_delay_test

abs_delay:
        mov     cx,#0x1d                ; inner loop: about 0.1 ms

abs_delay_loop:
        loop    abs_delay_loop
        dec     ax

abs_delay_test:
        jne     abs_delay
        call    abs_test                ; test of the ABS
        or      ax,ax
        je      reset_title
        and     ax,#0x12                ; only 1 = IBF and 4 = wrong data are fatal
        or      ax,ax
        je      abs_not_fatal
        cmp     ax,#2                   ; no time-out of IBF
        jne     abs_data_bad
        mov     si,#1
        call    beep_series
        call    fatal_abs

abs_data_bad:
        cmp     ax,#0x10
        jne     abs_both_bad
        mov     si,#2
        call    beep_series
        call    fatal_abs

abs_both_bad:
        nop
        mov     si,#3
        call    beep_series
        call    fatal_abs

abs_not_fatal:
        nop

reset_title:
        call    init_hw                 ; initialize the interfaces, output works from here on
        mov     byte ptr [act_out_on],#0xff
        mov     byte ptr [act_column],#1
        lea     ax,[msg_act_title]      ; "A C T  -  A 7100 CONFIDENCE TEST,  V1.1"
        push    ax
        call    act_print
        br      act_main                ; main sequence with screen output

ver_act_reset:
        .ascii  "86-09-10 2754-01-56AC106"

;------------------------------------------------------------------------------
; Initialize and test the RAM
; First all RAM is written with A55A (this sets the parity bits, too), then
; the pattern and its complement are checked in every bank. No stack accesses
; until the first 4 KByte are checked, except for the subroutine call.
;------------------------------------------------------------------------------
ram_init:
        mov     al,#0x0d                ; short beep
        out     #PPI_CTL,al
        mov     al,#0x0c                ; clear PC6 (tone output)
        out     #PPI_CTL,al
        xor     bx,bx                   ; reset of the parity error latches
        mov     es,bx
        mov     bx,#0x0400
        seg     es
        mov     byte ptr [bx],#0x0e
        seg     es
        mov     byte ptr [bx],#0x0e
        mov     al,#1
        out     #OPS_PER0,al
        out     #OPS_PER1,al
        out     #OPS_PER2,al
        out     #OPS_PER3,al
        xor     ax,ax
        mov     es,ax
        mov     dx,es
        mov     ax,#0xa55a
        mov     bx,ax
        not     bx
        cld

ram_init_block:
        xor     di,di
        mov     cx,#0x10                ; is there RAM in this 16 KByte block?

ram_probe:
        seg     es
        mov     [di],al
        seg     es
        cmp     [di],al
        je      ram_fill
        inc     di
        loop    ram_probe
        jmp     ram_check
        nop                             ; padding: the assembler had reserved a long jump

ram_fill:
        xor     di,di
        or      dx,dx                   ; the first block contains the cells 0:0400/0401
        jne     ram_fill_block
        mov     cx,#0x0200              ; words up to 0:03FF
        rep
        stosw
        inc     di                      ; skip the result byte
        inc     di
        mov     cx,#0x1dff              ; rest of the block
        rep
        stosw
        jmp     ram_fill_next
        nop                             ; padding: the assembler had reserved a long jump

ram_fill_block:
        mov     cx,#0x2000
        rep
        stosw

ram_fill_next:
        mov     dx,es
        add     dx,#0x0400              ; next 16 KByte
        cmp     dx,#0xf800              ; end at the ROM
        jnb     ram_check
        mov     es,dx
        jmp     ram_init_block

ram_check:
        xor     si,si                   ; bad banks
        mov     bp,si

ram_check_block:
        mov     es,bp
        xor     di,di
        mov     cx,#0x2000

ram_check_word:
        or      bp,bp
        jne     ram_check_cell
        cmp     di,#0x0400              ; skip 0:0400
        jne     ram_check_cell
        inc     di
        inc     di
        dec     cx

ram_check_cell:
        seg     es
        cmp     [di],ax
        jne     ram_error
        seg     es
        not     word ptr [di]           ; write the complement and check it
        seg     es
        cmp     [di],bx
        jne     ram_error
        add     di,#2
        loop    ram_check_word
        mov     bp,es
        add     bp,#0x0400              ; next block
        jmp     ram_check_block

ram_error:
        cmp     bp,#0                   ; error or end of the RAM
        ja      ram_bank0
        cmp     di,#0x0fff              ; below 0:0FFF: fatal error 2
        ja      ram_bank0
        call    fatal_ram

ram_bank0:
        call    ram_end_check           ; does not return at the end of the RAM
        cmp     bp,#0x2000              ; error in the bank 00000-1FFFF: note it and go on with the next bank
        jnb     ram_bank1
        or      si,#w_1
        mov     bp,#0x2000
        jmp     ram_check_block

ram_bank1:
        call    ram_end_check
        cmp     bp,#0x4000
        jnb     ram_bank2
        or      si,#w_2
        mov     bp,#0x4000
        jmp     ram_check_block

ram_bank2:
        call    ram_end_check
        cmp     bp,#0x6000
        jnb     ram_bank3
        or      si,#w_4
        mov     bp,#0x6000
        jmp     ram_check_block

ram_bank3:
        call    ram_end_check
        cmp     bp,#0x8000
        jnb     ram_bank4
        or      si,#w_8
        mov     bp,#0x8000
        br      ram_check_block

ram_bank4:
        call    ram_end_check
        cmp     bp,#0xa000
        jnb     ram_bank5
        or      si,#w_10
        mov     bp,#0xa000
        br      ram_check_block

ram_bank5:
        call    ram_end_check
        cmp     bp,#0xc000
        jnb     ram_bank6
        or      si,#w_20
        mov     bp,#0xc000
        br      ram_check_block

ram_bank6:
        call    ram_end_check
        cmp     bp,#0xe000
        jnb     ram_bank7
        or      si,#w_40

ram_bank7:
        mov     bp,#0xe000
        br      ram_check_block

;------------------------------------------------------------------------------
; End of the RAM reached (BP = DX)? Then store the results and continue at
; reset_cont3
;------------------------------------------------------------------------------
ram_end_check:
        cmp     bp,dx
        jne     ram_end_not
        mov     [act_bad_banks],si      ; bad banks
        mov     [act_ram_end],dx        ; end of the RAM (segment)
        add     sp,#2                   ; remove the return address
        mov     al,#0x0d                ; beep
        out     #PPI_CTL,al
        mov     al,#0x0c                ; clear PC6 (tone output)
        out     #PPI_CTL,al
        mov     bx,#0xa55a              ; mark: RAM was tested
        br      reset_cont3

ram_end_not:
        ret

ver_act_ram0:
        .ascii  "86-09-10 2755-01-56AC106"

;------------------------------------------------------------------------------
; Test of timer 2
; The counter runs from 0 during a loop of 2000H turns; the high byte must be
; between 4E and 6E then. This compares the clocks of CPU and timer.
;------------------------------------------------------------------------------
timer2_test:
        nop
        mov     cx,#0x2000
        mov     al,#0xb0                ; counter 2, mode 0, low and high byte
        out     #PIT_CTL,al
        mov     al,#0
        out     #PIT_CNT2,al
        out     #PIT_CNT2,al

timer2_loop:
        loop    timer2_loop
        mov     al,#0x80                ; latch command
        out     #PIT_CTL,al
        in      al,#PIT_CNT2
        in      al,#PIT_CNT2            ; high byte
        mov     [act_count2],al
        mov     cl,#0x4e
        cmp     al,cl
        jb      timer2_bad
        mov     cl,#0x6e
        cmp     al,cl
        ja      timer2_bad
        jmp     usart_test
        nop                             ; padding: the assembler had reserved a long jump

timer2_bad:
        xor     bx,bx
        mov     es,bx
        mov     bx,#0x0401
        seg     es
        or      byte ptr [bx],#2        ; bit 1: timer 2 bad

;------------------------------------------------------------------------------
; Test of the USART
; One character 55H is sent and must not cause an error. The MUL instructions
; are delays between the accesses.
; Command 37H sets RTS, which switches on the test loop of the card: the 55H
; goes back to the receiver and not to the keyboard. Meanwhile the transmitter
; of the current loop is off, so the keyboard sees one interruption, which ends
; with the first command of keyb_test.
;------------------------------------------------------------------------------
usart_test:
        mov     al,#0xb6                ; counter 2: baud rate generator, mode 3
        out     #PIT_CTL,al
        mov     al,#8                   ; divisor 8 = 9600 baud
        out     #PIT_CNT2,al
        mov     al,#0
        out     #PIT_CNT2,al
        mov     al,#0
        mov     cx,#4                   ; 4 times 0: the USART is in a defined state

usart_sync:
        out     #USART_CTL,al
        mul     al,al
        mul     al,al
        loop    usart_sync
        mov     al,#0x80                ; command 80H
        out     #USART_CTL,al
        mul     al,al
        mul     al,al
        mov     al,#0x40                ; internal reset
        out     #USART_CTL,al
        mul     al,al
        mul     al,al
        mov     al,#0xce                ; mode: 8 bits, no parity, 2 stop bits, clock/16
        out     #USART_CTL,al
        mul     al,al
        mul     al,al
        mov     al,#0x37                ; command: transmitter, DTR, receiver, error reset, RTS (test loop on)
        out     #USART_CTL,al
        mul     al,al
        mul     al,al
        in      al,#USART_DATA          ; clear the receive buffer
        mul     al,al
        mov     al,#0x55                ; test character
        out     #USART_DATA,al
        mul     al,al
        mov     cx,#0x0100              ; time-out

usart_wait:
        in      al,#USART_CTL           ; USART status
        test    al,#4                   ; TxEMPTY
        jne     usart_sent
        loop    usart_wait
        jmp     usart_bad_bit
        nop                             ; padding: the assembler had reserved a long jump

usart_sent:
        and     al,#0x38                ; parity, overrun or framing error?
        cmp     al,#0
        jne     usart_bad_bit
        mov     al,#0xff
        jmp     usart_test_end
        nop                             ; padding: the assembler had reserved a long jump

usart_bad_bit:
        mov     al,#0
        xor     bx,bx
        mov     es,bx
        mov     bx,#0x0401
        seg     es
        or      byte ptr [bx],#1        ; bit 0: USART bad

usart_test_end:
        br      reset_cont1

ver_act_usart:
        .ascii  "86-09-10 2756-01-56AC106"

;------------------------------------------------------------------------------
; Test of the keyboard
; Finds out which of two types is connected, by waiting 0.5 s for a character:
; 1. No character (keyb_restart): K7672. ESC c resets it and starts its self
;    test, 11H (XON) reports the end of the test. ESC [ 5 n asks for the status,
;    the answer is ESC [ 0 n = good or ESC [ 3 n = bad. Documented for the
;    K7672.03; the ROMs of the A7150 know only this way.
; 2. FF, 11H (keyb_reported): K7637.9x, by elimination. The command "R" (52H) is
;    then answered with FF and ESC [ 0 n. The K7637 manual describes "R" (it
;    switches a LED) and that every command is answered with a type code, which
;    is chosen in the EPROM. After power-on an invalid character precedes the
;    type code. So FF may be the invalid character and 11H the type code; the
;    answer ESC [ 0 n is known only from this ROM.
; FF and 11H are probably the answer of the K7637.9x to the interruption of the
; current loop by the test loop of usart_test. It counts the edges on the line,
; and one edge is the same as its command 00H (reset). For the K7672 it is a NUL
; character, which it ignores. Concluded from the K7637 manual and from the
; simulation of the card, not documented.
;------------------------------------------------------------------------------
keyb_test:
        nop
        xor     bx,bx
        mov     es,bx
        mov     bx,#0x0401
        seg     es
        test    byte ptr [bx],#2        ; timer 2 bad: no baud rate, fatal error 3
        je      keyb_init
        call    fatal_timer

keyb_init:
        mov     al,#0xb6                ; baud rate generator, 9600 baud
        out     #PIT_CTL,al
        mov     al,#8
        out     #PIT_CNT2,al
        mov     al,#0
        out     #PIT_CNT2,al
        mov     al,#0
        mov     cx,#4

keyb_sync:
        out     #USART_CTL,al
        mul     al,al
        loop    keyb_sync
        mov     al,#0x80
        out     #USART_CTL,al
        mul     al,al
        mov     al,#0x40
        out     #USART_CTL,al
        mul     al,al
        mov     al,#0xce
        out     #USART_CTL,al
        mul     al,al
        mov     al,#0x17                ; command: transmitter, DTR, receiver, error reset; RTS = 0
        out     #USART_CTL,al
        mul     al,al
        in      al,#USART_DATA          ; read the received character
        mul     al,al
        call    keyb_wait_medium        ; does the keyboard send without a request?
        or      al,al
        jne     keyb_reported
        br      keyb_restart            ; no: K7672

keyb_reported:
        nop
        mov     bx,#0x0401
        seg     es
        or      byte ptr [bx],#0x80     ; bit 7: K7637.9x
        in      al,#USART_DATA          ; read the received character
        cmp     al,#0xff
        je      keyb_second
        mov     bx,#0x0401
        seg     es
        or      byte ptr [bx],#0x40     ; bit 6: wrong code

keyb_second:
        call    keyb_wait_medium
        or      al,al
        jne     keyb_ready
        mov     bx,#0x0401
        seg     es
        or      byte ptr [bx],#0x20     ; bit 5: no answer

keyb_ready:
        in      al,#USART_DATA          ; read the received character
        cmp     al,#0x11                ; ready code
        je      keyb_send_r
        mov     bx,#0x0401
        seg     es
        or      byte ptr [bx],#8        ; bit 3: ready code missing

keyb_send_r:
        call    keyb_wait_tx
        or      al,al
        jne     keyb_cmd_r
        mov     bx,#0x0401
        seg     es
        or      byte ptr [bx],#0x10     ; bit 4: transmitter not ready

keyb_cmd_r:
        mov     al,#0x52                ; "R", a command of the K7637
        out     #USART_DATA,al
        call    keyb_wait_short
        or      al,al
        jne     keyb_answer_r
        mov     bx,#0x0401
        seg     es
        or      byte ptr [bx],#0x20

keyb_answer_r:
        in      al,#USART_DATA          ; read the received character
        cmp     al,#0xff
        je      keyb_selftest
        mov     bx,#0x0401
        seg     es
        or      byte ptr [bx],#0x40

keyb_selftest:
        nop
        call    keyb_wait_short         ; answer ESC [ 0 n
        or      al,al
        jne     keyb_ans1
        mov     bx,#0x0401
        seg     es
        or      byte ptr [bx],#0x20

keyb_ans1:
        in      al,#USART_DATA          ; read the received character
        cmp     al,#0x1b                ; ESC
        je      keyb_wait2
        mov     bx,#0x0401
        seg     es
        or      byte ptr [bx],#0x40

keyb_wait2:
        call    keyb_wait_short
        or      al,al
        jne     keyb_ans2
        mov     bx,#0x0401
        seg     es
        or      byte ptr [bx],#0x20

keyb_ans2:
        in      al,#USART_DATA          ; read the received character
        cmp     al,#'[                  ; "["
        je      keyb_wait3
        mov     bx,#0x0401
        seg     es
        or      byte ptr [bx],#0x40

keyb_wait3:
        call    keyb_wait_short
        or      al,al
        jne     keyb_ans3
        mov     bx,#0x0401
        seg     es
        or      byte ptr [bx],#0x20

keyb_ans3:
        in      al,#USART_DATA          ; read the received character
        cmp     al,#'0                  ; "0" = no error
        je      keyb_wait4
        mov     bx,#0x0401
        seg     es
        or      byte ptr [bx],#4        ; bit 2: self test bad

keyb_wait4:
        call    keyb_wait_short
        or      al,al
        jne     keyb_ans4
        mov     bx,#0x0401
        seg     es
        or      byte ptr [bx],#0x20

keyb_ans4:
        in      al,#USART_DATA          ; read the received character
        cmp     al,#'n                  ; "n"
        je      keyb_test_end
        mov     bx,#0x0401
        seg     es
        or      byte ptr [bx],#0x40

keyb_test_end:
        br      reset_cont2

keyb_restart:
        nop
        call    keyb_wait_tx
        or      al,al
        jne     keyb_esc
        mov     bx,#0x0401
        seg     es
        or      byte ptr [bx],#0x10

keyb_esc:
        mov     al,#0x1b                ; ESC c: reset and self test of the K7672
        out     #USART_DATA,al
        call    keyb_wait_tx
        or      al,al
        jne     keyb_c
        mov     bx,#0x0401
        seg     es
        or      byte ptr [bx],#0x10

keyb_c:
        mov     al,#0x63
        out     #USART_DATA,al
        call    keyb_wait_long
        or      al,al
        jne     keyb_ans_reset
        mov     bx,#0x0401
        seg     es
        or      byte ptr [bx],#0x20

keyb_ans_reset:
        in      al,#USART_DATA          ; read the received character
        cmp     al,#0x11
        je      keyb_request
        mov     bx,#0x0401
        seg     es
        or      byte ptr [bx],#8

keyb_request:
        nop
        call    keyb_wait_tx
        or      al,al
        jne     keyb_req1
        mov     bx,#0x0401
        seg     es
        or      byte ptr [bx],#0x10

keyb_req1:
        mov     al,#0x1b                ; ESC [ 5 n: request of the status
        out     #USART_DATA,al
        call    keyb_wait_tx
        or      al,al
        jne     keyb_req2
        mov     bx,#0x0401
        seg     es
        or      byte ptr [bx],#0x10

keyb_req2:
        mov     al,#0x5b
        out     #USART_DATA,al
        call    keyb_wait_tx
        or      al,al
        jne     keyb_req3
        mov     bx,#0x0401
        seg     es
        or      byte ptr [bx],#0x10

keyb_req3:
        mov     al,#0x35
        out     #USART_DATA,al
        call    keyb_wait_tx
        or      al,al
        jne     keyb_req4
        mov     bx,#0x0401
        seg     es
        or      byte ptr [bx],#0x10

keyb_req4:
        mov     al,#0x6e
        out     #USART_DATA,al
        br      keyb_selftest

;------------------------------------------------------------------------------
; Wait for a received character, about 20 ms. AX = 0: time-out
;------------------------------------------------------------------------------
keyb_wait_short:
        push    bx
        push    cx
        mov     bl,#0xc8

keyb_short_loop:
        in      al,#USART_CTL           ; USART status
        test    al,#2                   ; RxRDY
        jne     keyb_short_ok
        mov     cx,#0x1d                ; inner loop: about 0.1 ms

keyb_short_delay:
        loop    keyb_short_delay
        dec     bl
        jne     keyb_short_loop
        xor     ax,ax
        jmp     keyb_short_end
        nop                             ; padding: the assembler had reserved a long jump

keyb_short_ok:
        mov     ax,#0xff

keyb_short_end:
        pop     cx
        pop     bx
        ret

;------------------------------------------------------------------------------
; Wait for a received character, about 0.5 s. AX = 0: time-out
;------------------------------------------------------------------------------
keyb_wait_medium:
        push    bx
        push    cx
        mov     bx,#0x1388

keyb_medium_loop:
        in      al,#USART_CTL           ; USART status
        test    al,#2                   ; RxRDY
        jne     keyb_medium_ok
        mov     cx,#0x1d                ; inner loop: about 0.1 ms

keyb_medium_delay:
        loop    keyb_medium_delay
        dec     bx
        jne     keyb_medium_loop
        xor     ax,ax
        jmp     keyb_medium_end
        nop                             ; padding: the assembler had reserved a long jump

keyb_medium_ok:
        mov     ax,#0xff

keyb_medium_end:
        pop     cx
        pop     bx
        ret

;------------------------------------------------------------------------------
; Wait for a received character, about 1 s. AX = 0: time-out
;------------------------------------------------------------------------------
keyb_wait_long:
        push    bx
        push    cx
        mov     bx,#0x2710

keyb_long_loop:
        in      al,#USART_CTL           ; USART status
        test    al,#2                   ; RxRDY
        jne     keyb_long_ok
        mov     cx,#0x1d                ; inner loop: about 0.1 ms

keyb_long_delay:
        loop    keyb_long_delay
        dec     bx
        jne     keyb_long_loop
        xor     ax,ax
        jmp     keyb_long_end
        nop                             ; padding: the assembler had reserved a long jump

keyb_long_ok:
        mov     ax,#0xff

keyb_long_end:
        pop     cx
        pop     bx
        ret

;------------------------------------------------------------------------------
; Wait until the transmitter is ready. AX = 0: time-out
;------------------------------------------------------------------------------
keyb_wait_tx:
        push    bx
        push    cx
        mov     bl,#0xc8

keyb_tx_loop:
        in      al,#USART_CTL           ; USART status
        test    al,#1                   ; TxRDY
        jne     keyb_tx_ok
        mov     cx,#0x1d                ; inner loop: about 0.1 ms

keyb_tx_delay:
        loop    keyb_tx_delay
        dec     bl
        jne     keyb_tx_loop
        xor     ax,ax
        jmp     keyb_tx_end
        nop                             ; padding: the assembler had reserved a long jump

keyb_tx_ok:
        mov     ax,#0xff

keyb_tx_end:
        pop     cx
        pop     bx
        ret

ver_act_keyb:
        .ascii  "86-09-10 2757-01-56AC106"
