;==============================================================================
; act_main.s - ACT messages, main sequence, screen output, fatal errors
;
; A7100 monitor/ACT ROM V1.1 (ZVE K2771.10), offset 0x2d99 of segment F800
;==============================================================================

;------------------------------------------------------------------------------
; Messages of the ACT
; Format A: FF, text, 0: print at the current position. Format B: line feeds,
; column, text, 0: print in the given column. 0D in the text = new line.
;------------------------------------------------------------------------------
msg_act_title:
        .byte   0xff
        .asciz  "A C T  -  A 7100 CONFIDENCE TEST,  V1.1"

msg_test:
        .byte   0,3
        .asciz  "TEST:"

msg_status:
        .byte   0
        .asciz  "@STATUS:"

msg_newline:
        .byte   0xff,0x0d,0

msg_nogo:
        .byte   0
        .asciz  "@NOGO <--------"

msg_go:
        .byte   0
        .asciz  "AGO"

msg_dot_blank:
        .byte   0xff
        .asciz  ". "

msg_dot:
        .byte   0xff,0x2e,0

msg_blank:
        .byte   0xff,0x20,0

msg_dot_col15:
        .byte   0,0x0f
        .asciz  ". "

msg_quest_blank:
        .byte   0xff
        .asciz  "? "

msg_quest:
        .byte   0xff,0x3f,0

msg_quest_col15:
        .byte   0,0x0f
        .asciz  "? "

msg_col16:
        .byte   0,0x10,0x20,0

msg_usart:
        .byte   0,1
        .asciz  "USART/TIMER"

msg_general:
        .byte   0,1
        .asciz  "GENERAL"

msg_pic:
        .byte   0,1
        .asciz  "PIC"

msg_romsum:
        .byte   0,1
        .asciz  "ROMCHECKSUM"

msg_ppi:
        .byte   0,1                     ; not used
        .asciz  "PPI"

msg_ramtest:
        .byte   0,1
        .asciz  "RAM-TEST                    TOTAL MEMORY = "

msg_bad_ram:
        .byte   0xff,0x0d,0x0d
        .ascii  "Bad RAM (SIZE,FREQUENCY) or bad CPU (FREQUENCY) "
        .asciz  "!"

msg_per_reset:
        .byte   0,1
        .asciz  "Error OPS:  Reset PER impossible"

msg_zps_reset:
        .byte   0,1
        .asciz  "Error ZPS or CPU:  Reset ZPS-NMI impossible"

msg_per_same:
        .byte   0,1
        .asciz  "Error OPS:  PER with same address detected"

msg_unknown:
        .asciz  "??"

msg_k:
        .byte   0xff,0x4b,0

msg_zps_le:
        .byte   0,3
        .asciz  "ZPS <= "

msg_zps:
        .byte   0,3
        .asciz  "ZPS"

msg_ops_le:
        .byte   0,3
        .asciz  "OPS <= "

msg_ops_per:
        .byte   0,3
        .asciz  "OPS PER "

msg_parity:
        .byte   0,1
        .asciz  "PARITY-TEST"

msg_not_ready:
        .byte   0
        .asciz  ">NOT READY"

msg_keyboard:
        .byte   0,1
        .asciz  "KEYBOARD"

msg_abs:
        .byte   0,1
        .asciz  "ABS or KGS/ABG"

msg_aborted:
        .byte   0xff,0x0d,0x0d
        .asciz  "A C T  ABORTED...AND EXIT TO MONITOR"

msg_go_exit:
        .byte   0xff,0x0d,0x0d
        .asciz  "A C T  COMPLETE...GO AND EXIT TO MONITOR"

msg_nogo_exit:
        .byte   0xff,0x0d,0x0d
        .asciz  "A C T  COMPLETE...NOGO AND EXIT TO MONITOR"

msg_boot_test:
        .byte   0xff,0x0d,0x0d
        .ascii  "A C T  SUCCESSFUL...NOW BOOTING A SYSTEM called "
        .byte   0x22
        .ascii  "TEST"
        .byte   0x22,0x0d,0

msg_boot_system:
        .byte   0xff,0x0d,0x0d
        .ascii  "A C T  SUCCESSFUL...NOW BOOTING SYSTEM"
        .byte   0x0d,0

txt_boot_test:
        .ascii  "test"                  ; command line for the boot routine: file "test"
        .byte   0x0d,0x0a,0

ver_act_main:
        .ascii  "86-09-10 2751-01-56AC106"  ; version of this module

;------------------------------------------------------------------------------
; ACT main sequence, called by act_init after the tests without screen output
; Prints the results found by act_init (USART/TIMER, KEYBOARD, ABS or
; KGS/ABG), then runs PIC, ROMCHECKSUM, RAM-TEST, PARITY-TEST, GENERAL and the
; test of the storage devices. Every test routine gets the far address of
; act_result and stores there FF = GO or 0 = NOGO and the address of the
; message text.
; Keys while the PIC test is waiting: A = abort, C = complete test without
; booting, T = boot the system "test", space = repeat the PIC test endlessly,
; DEL = stop that and go on, others = continue.
;------------------------------------------------------------------------------
act_main:
        mov     byte ptr [act_total],#0xff  ; FF = GO so far
        mov     byte ptr [act_out_on],#0xff  ; enable output
        mov     byte ptr [act_boot_ok],#0xff  ; booting allowed
        lea     ax,[msg_newline]
        push    ax
        call    act_print
        lea     ax,[msg_test]           ; "TEST:"
        push    ax
        call    act_print
        lea     ax,[msg_status]         ; "STATUS:"
        push    ax
        call    act_print
        lea     ax,[msg_newline]
        push    ax
        call    act_print
        lea     ax,[msg_usart]          ; "USART/TIMER"
        push    ax
        call    act_print
        xor     bx,bx                   ; USART and timer 2 were tested in act_init
        mov     es,bx
        mov     bx,#0x0401              ; result byte in the RAM cell 0:0401
        seg     es
        mov     al,[bx]
        mov     [act_bits],al
        lea     ax,[msg_col16]
        push    ax
        call    act_print
        push    ds                      ; far address of the result
        lea     ax,[act_result]
        push    ax
        call    usart_result
        call    act_status              ; print GO or NOGO
        lea     ax,[msg_keyboard]       ; "KEYBOARD"
        push    ax
        call    act_print
        xor     bx,bx
        mov     es,bx
        mov     bx,#0x0401
        seg     es
        mov     al,[bx]
        mov     [act_keyb_bits],al      ; bits 2 to 6 belong to the keyboard
        push    ax
        rcr     byte ptr [act_keyb_bits],#1  ; next result bit: 1 = error
        rcr     byte ptr [act_keyb_bits],#1  ; next result bit: 1 = error
        lea     ax,[msg_col16]
        push    ax
        call    act_print
        push    ds
        lea     ax,[act_result]
        push    ax
        call    keyb_result
        pop     ax
        mov     [act_keyb_bits],al
        call    act_status              ; print GO or NOGO
        lea     ax,[msg_abs]            ; "ABS or KGS/ABG"
        push    ax
        call    act_print
        mov     al,[act_abs_bits]
        push    ax
        lea     ax,[msg_col16]
        push    ax
        call    act_print
        push    ds
        lea     ax,[act_result]
        push    ax
        call    abs_result
        pop     ax
        mov     [act_abs_bits],al
        call    act_status              ; print GO or NOGO
        mov     byte ptr [act_counter],#0  ; no endless loop

main_pic_loop:
        lea     ax,[msg_pic]            ; "PIC"
        push    ax
        call    act_print
        lea     ax,[msg_col16]
        push    ax
        call    act_print
        push    ds
        lea     ax,[act_result]
        push    ax
        call    pic_test
        cmp     byte ptr [act_key],#0x7f  ; DEL: do not count the character
        jne     main_pic_result
        dec     byte ptr [act_column]

main_pic_result:
        call    act_status              ; print GO or NOGO
        cmp     byte ptr [act_key],#0x20  ; space: endless loop
        jne     main_pic_del
        mov     byte ptr [act_counter],#0xff
        jmp     main_pic_next
        nop                             ; padding: the assembler had reserved a long jump

main_pic_del:
        cmp     byte ptr [act_key],#0x7f  ; DEL: once more, then go on
        jne     main_pic_next
        mov     byte ptr [act_counter],#0
        jmp     main_pic_loop

main_pic_next:
        cmp     byte ptr [act_counter],#0xff
        je      main_pic_loop
        nop                             ; padding: the assembler had reserved a long jump
        cmp     byte ptr [act_key],#'A  ; "A" or BREAK: abort
        jne     main_romsum

main_abort:
        lea     ax,[msg_aborted]        ; "A C T  ABORTED...AND EXIT TO MONITOR"
        push    ax
        call    act_print
        br      main_exit

main_romsum:
        lea     ax,[msg_romsum]         ; "ROMCHECKSUM"
        push    ax
        call    act_print
        lea     ax,[msg_col16]
        push    ax
        call    act_print
        push    ds
        lea     ax,[act_result]
        push    ax
        call    rom_test
        call    act_status              ; print GO or NOGO
        lea     ax,[msg_ramtest]        ; "RAM-TEST                    TOTAL MEMORY ="
        push    ax
        call    act_print
        mov     ax,[act_ram_end]        ; size of the RAM
        cmp     ax,#0x2000              ; less than 128 KByte: no automatic boot
        jnb     main_ram
        mov     byte ptr [act_boot_ok],#0

main_ram:
        mov     cl,#6                   ; 64 paragraphs = 1 KByte
        shr     ax,cl
        call    put_dec                 ; size in KByte, decimal
        lea     ax,[msg_k]              ; "K"
        push    ax
        call    act_print
        call    ram_test                ; size and frequency of the banks
        call    parity_test
        lea     ax,[msg_general]        ; "GENERAL"
        push    ax
        call    act_print
        lea     ax,[msg_col16]
        push    ax
        call    act_print
        push    ds
        lea     ax,[act_result]
        push    ax
        call    general_test
        call    act_status              ; print GO or NOGO
        call    storage_test            ; floppy and hard disks
        call    screen_reset            ; screen modes back to normal
        cli
        call    init_hw                 ; initialize the interfaces for the monitor
        call    parity_reset            ; clear the parity error latches
        call    nmi_enable
        cmp     byte ptr [act_total],#0xff  ; a test failed: do not boot
        jne     main_nogo_exit
        cmp     byte ptr [act_key],#'C  ; "C": do not boot
        jne     main_autoboot

main_go_exit:
        lea     ax,[msg_go_exit]        ; "A C T  COMPLETE...GO AND EXIT TO MONITOR"
        push    ax
        call    act_print

main_exit:
        in      al,#USART_CTL           ; USART status
        test    al,#4                   ; wait until the USART has sent everything
        je      main_exit
        call    screen_reset
        cli
        call    init_hw                 ; initialize the interfaces
        call    parity_reset            ; clear the parity error latches
        call    nmi_enable
        br      mon_start               ; to the monitor
        hlt                             ; not reached

main_nogo_exit:
        lea     ax,[msg_nogo_exit]      ; "A C T  COMPLETE...NOGO AND EXIT TO MONITOR"
        push    ax
        call    act_print
        jmp     main_exit

main_autoboot:
        cmp     byte ptr [act_key],#'T  ; "T": boot the system "test"
        jne     main_boot_system
        lea     ax,[msg_boot_test]      ; "A C T  SUCCESSFUL...NOW BOOTING A SYSTEM cal..."
        push    ax
        call    act_print

main_boot_test:
        in      al,#USART_CTL           ; USART status
        test    al,#4                   ; TxEMPTY
        je      main_boot_test
        lea     bx,[txt_boot_test]      ; ES:BX = file name
        push    cs
        pop     es
        cli
        br      boot                    ; to the boot routine

main_boot_system:
        cmp     byte ptr [act_boot_ok],#0
        je      main_go_exit
        lea     ax,[msg_boot_system]    ; "A C T  SUCCESSFUL...NOW BOOTING SYSTEM"
        push    ax
        call    act_print

main_boot_wait:
        in      al,#USART_CTL           ; USART status
        test    al,#4                   ; TxEMPTY
        je      main_boot_wait
        xor     bx,bx                   ; ES:BX = 0: default file
        mov     es,bx
        cli
        br      boot

;------------------------------------------------------------------------------
; Print GO or NOGO of a test and combine it with the total result
;------------------------------------------------------------------------------
act_status:
        mov     al,[act_total]
        and     al,[act_result]         ; FF only if all tests were GO
        mov     [act_total],al
        push    word ptr [act_result_msg]  ; text GO or NOGO, set by the test
        call    act_print
        ret

;------------------------------------------------------------------------------
; Print the results of USART and timer 2
; The manual describes the first dot as timer 2 and the second one as USART,
; the code does it the other way round.
;------------------------------------------------------------------------------
usart_result:
        push    bp
        mov     bp,sp
        les     bx,[bp+4]
        seg     es
        mov     byte ptr [bx],#0xff
        seg     es
        mov     word ptr [bx+1],#msg_go ; message GO
        seg     es
        mov     [bx+3],ax
        rcr     byte ptr [act_bits],#1  ; bit 0: USART
        call    usart_dot
        rcr     byte ptr [act_bits],#1  ; bit 1: timer 2
        call    usart_dot
        pop     bp
        ret     #4

;------------------------------------------------------------------------------
; One dot, or "?" and NOGO if CF = 1
;------------------------------------------------------------------------------
usart_dot:
        jb      usart_bad
        lea     ax,[msg_dot_blank]      ; "."
        push    ax
        call    act_print
        jmp     usart_dot_end
        nop                             ; padding: the assembler had reserved a long jump

usart_bad:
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

usart_dot_end:
        ret

;------------------------------------------------------------------------------
; Print the results of the keyboard test: 5 dots, "?" means: 1 self test bad, 2
; type not allowed (no 11H), 3 USART transmitter busy, 4 nothing received, 5
; undefined answer
;------------------------------------------------------------------------------
keyb_result:
        push    bp
        mov     bp,sp
        les     bx,[bp+4]
        seg     es
        mov     byte ptr [bx],#0xff
        seg     es
        mov     word ptr [bx+1],#msg_go ; "GO"
        seg     es
        mov     [bx+3],ax
        mov     cx,#5                   ; "0" of the self test, ready code 11H, transmitter, receiver, other codes

keyb_result_loop:
        rcr     byte ptr [act_keyb_bits],#1  ; next result bit: 1 = error
        call    keyb_dot
        loop    keyb_result_loop
        pop     bp
        ret     #4

;------------------------------------------------------------------------------
; One dot, or "?" and NOGO if CF = 1
;------------------------------------------------------------------------------
keyb_dot:
        jb      keyb_bad
        lea     ax,[msg_dot_blank]      ; "."
        push    ax
        call    act_print
        jmp     keyb_dot_end
        nop                             ; padding: the assembler had reserved a long jump

keyb_bad:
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

keyb_dot_end:
        ret

;------------------------------------------------------------------------------
; Print the results of the ABS (terminal card) test: 8 dots, bit 7 of
; act_abs_bits first
;------------------------------------------------------------------------------
abs_result:
        push    bp
        mov     bp,sp
        les     bx,[bp+4]
        seg     es
        mov     byte ptr [bx],#0xff
        seg     es
        mov     word ptr [bx+1],#msg_go ; "GO"
        seg     es
        mov     [bx+3],ax
        mov     cx,#8

abs_result_loop:
        rcl     byte ptr [act_abs_bits],#1
        call    abs_dot
        loop    abs_result_loop
        pop     bp
        ret     #4

;------------------------------------------------------------------------------
; One dot, or "?" and NOGO if CF = 1
;------------------------------------------------------------------------------
abs_dot:
        jb      abs_bad
        lea     ax,[msg_dot_blank]      ; "."
        push    ax
        call    act_print
        jmp     abs_dot_end
        nop                             ; padding: the assembler had reserved a long jump

abs_bad:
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

abs_dot_end:
        ret

txt_screen_reset:
        .byte   0x1b                    ; ESC [?4;?7l: switch off smooth scrolling and automatic wrap
        .asciz  "[?4;?7l"

ver_act_out:
        .ascii  "86-09-10 2752-01-56AC106"

;------------------------------------------------------------------------------
; Print a message of the ACT
; In: offset of the message in CS on the stack (removed). Nothing is printed
; while act_out_on is 0.
;------------------------------------------------------------------------------
act_print:
        push    bp
        mov     bp,sp
        push    si
        push    dx
        push    es
        push    bx
        push    cs
        pop     es
        mov     bx,[bp+4]
        mov     al,[act_out_on]
        cmp     al,#0
        je      act_print_end
        seg     es
        mov     al,[bx]
        cmp     al,#0xff                ; format A: at the current position
        jne     act_print_form_b
        call    print_here
        jmp     act_print_end
        nop                             ; padding: the assembler had reserved a long jump

act_print_form_b:
        call    print_column

act_print_end:
        pop     bx
        pop     es
        pop     dx
        pop     si
        pop     bp
        ret     #2

;------------------------------------------------------------------------------
; Message with format A: text behind FF
;------------------------------------------------------------------------------
print_here:
        push    bp
        mov     bp,sp
        mov     si,#1

print_here_loop:
        seg     es
        cmp     byte ptr [bx+si],#0
        je      print_here_end
        seg     es
        cmp     byte ptr [bx+si],#0x0d  ; new line
        jne     print_here_char
        call    act_newline
        jmp     print_here_next
        nop                             ; padding: the assembler had reserved a long jump

print_here_char:
        seg     es
        mov     al,[bx+si]
        push    es
        push    ax
        call    act_putc
        pop     es

print_here_next:
        inc     si
        inc     byte ptr [act_column]
        jmp     print_here_loop

print_here_end:
        pop     bp
        ret

;------------------------------------------------------------------------------
; Message with format B: new line if necessary, column, text
;------------------------------------------------------------------------------
print_column:
        push    bp
        mov     bp,sp
        mov     al,[act_column]
        seg     es
        cmp     al,[bx+1]               ; already behind the column: new line
        jna     print_col_start
        call    act_newline

print_col_start:
        mov     si,#2

print_col_fill:
        mov     al,[act_column]
        seg     es
        cmp     al,[bx+1]
        jnb     print_col_text
        mov     al,#0x20                ; blanks up to the column
        push    es
        push    ax
        call    act_putc
        pop     es
        inc     byte ptr [act_column]
        jmp     print_col_fill

print_col_text:
        seg     es
        cmp     byte ptr [bx+si],#0
        je      print_col_end
        seg     es
        cmp     byte ptr [bx+si],#0x0d
        jne     print_col_char
        call    act_newline
        jmp     print_col_next
        nop                             ; padding: the assembler had reserved a long jump

print_col_char:
        seg     es
        mov     al,[bx+si]
        push    es
        push    ax
        call    act_putc
        pop     es

print_col_next:
        inc     si
        inc     byte ptr [act_column]
        jmp     print_col_text

print_col_end:
        pop     bp
        ret

;------------------------------------------------------------------------------
; New line
;------------------------------------------------------------------------------
act_newline:
        push    bp
        mov     al,#0x0d
        push    es
        push    ax
        call    act_putc
        mov     al,#0x0a
        push    ax
        call    act_putc
        pop     es
        mov     byte ptr [act_column],#1
        pop     bp
        ret

;------------------------------------------------------------------------------
; Print one character (word on the stack, removed) without interrupts of the
; interfaces
; The console is the ABS (terminal card), or the USART if config_abs is not
; FF.
;------------------------------------------------------------------------------
act_putc:
        push    bp
        mov     bp,sp
        push    dx
        push    cx
        push    bx
        push    ax
        seg     cs
        cmp     byte ptr [cfg_has_abs],#0xff
        je      act_putc_abs

act_putc_usart:
        in      al,#USART_CTL           ; USART status
        test    al,#1                   ; TxRDY
        je      act_putc_usart
        mov     al,[bp+4]
        out     #USART_DATA,al
        jmp     act_putc_end
        nop                             ; padding: the assembler had reserved a long jump

act_putc_abs:
        mov     dx,#0x0200
        mov     bx,#0x2222              ; time-out, about 1 s

act_putc_wait:
        mov     cl,#0x78                ; delay: shift by 120 bits, about 0.1 ms
        shr     cl,cl                   ; shift by 78H bits: delay
        in      al,dx
        test    al,#2                   ; IBF = 1: ABS has not read the last character yet; INT is not used here
        je      act_putc_out
        dec     bx
        jne     act_putc_wait
        call    fatal_abs               ; fatal error: the ABS does not answer

act_putc_out:
        mov     dx,#0x0202
        mov     al,[bp+4]
        out     dx,al

act_putc_end:
        pop     ax
        pop     bx
        pop     cx
        pop     dx
        pop     bp
        ret     #2

;------------------------------------------------------------------------------
; Fatal error 2: first 4 KByte of the RAM defective
; Fast series of beeps. HLT switches the status LED at the front to red (Halt),
; the interrupt back to green (Run), so it flickers.
; RAM and stack are not reliable, so the timer interrupt
; is used as endless loop: each interrupt restarts the routine at
; fatal_ram_isr, which removes the 3 stack words of the interrupt.
;------------------------------------------------------------------------------
fatal_ram:
        push    ax                      ; 3 words like an interrupt
        push    ax
        push    ax
        call    init_hw                 ; initialize the interfaces
        mov     al,#0x17                ; PIC: single, edge triggered, ICW4 needed
        out     #PIC_CMD,al
        mov     al,#0x20                ; vector 20H
        out     #PIC_DATA,al
        mov     al,#0x0f                ; ICW4: 8086, automatic EOI, buffered master
        out     #PIC_DATA,al
        mov     al,#0xf9                ; only timer 0 (IR2, vector 22H) and IR1 enabled
        out     #PIC_DATA,al
        xor     bx,bx
        mov     es,bx
        mov     bx,#0x80
        lea     ax,[fatal_ram_isr]
        seg     es
        mov     [bx+8],ax               ; vector 22H
        seg     es
        mov     [bx+10],cs
        xor     al,al
        mov     [act_counter],al
        mov     al,#0x36                ; timer 0, mode 3, count FFFF
        out     #PIT_CTL,al
        mov     al,#0xff
        out     #PIT_CNT0,al
        mov     al,#0xff
        out     #PIT_CNT0,al

fatal_ram_isr:
        pop     ax                      ; also start of the interrupt routine
        pop     ax
        pop     ax
        mov     ax,#0x66                ; about 10 ms
        or      ax,ax
        je      fatal_ram_test

fatal_ram_delay:
        mov     cx,#0x1d                ; inner loop: about 0.1 ms

fatal_ram_loop:
        loop    fatal_ram_loop
        dec     ax

fatal_ram_test:
        jne     fatal_ram_delay
        mov     al,#0x0d                ; PC6 = 1 and 0: beep
        out     #PPI_CTL,al
        mov     al,#0x0c                ; clear PC6 (tone output)
        out     #PPI_CTL,al
        sti
        hlt

;------------------------------------------------------------------------------
; Fatal error 3: crystal or timer defective
; Works like fatal error 2, but only with a delay instead of the beep.
;------------------------------------------------------------------------------
fatal_timer:
        push    ax
        push    ax
        push    ax
        call    init_hw                 ; initialize the interfaces
        mov     al,#0x17                ; ICW1: single, edge triggered, ICW4 needed
        out     #PIC_CMD,al
        mov     al,#0x20                ; ICW2: vectors 20H to 27H
        out     #PIC_DATA,al
        mov     al,#0x0f                ; ICW4: 8086 mode, automatic EOI
        out     #PIC_DATA,al
        mov     al,#0xf9                ; only IR1 and IR2 enabled
        out     #PIC_DATA,al
        xor     bx,bx
        mov     es,bx
        mov     bx,#0x80
        lea     ax,[fatal_timer_isr]
        seg     es
        mov     [bx+8],ax
        seg     es
        mov     [bx+10],cs
        xor     al,al
        mov     [act_counter],al
        mov     al,#0x36                ; counter 0, mode 3, low and high byte
        out     #PIT_CTL,al
        mov     al,#0xff
        out     #PIT_CNT0,al
        mov     al,#0xff
        out     #PIT_CNT0,al

fatal_timer_isr:
        pop     ax
        pop     ax
        pop     ax
        mov     ax,#0x0999              ; about 250 ms
        or      ax,ax
        je      fatal_tim_test

fatal_tim_delay:
        mov     cx,#0x1d                ; inner loop: about 0.1 ms

fatal_tim_loop:
        loop    fatal_tim_loop
        dec     ax

fatal_tim_test:
        jne     fatal_tim_delay
        sti
        hlt

;------------------------------------------------------------------------------
; Fatal error 4: ABS or KGS/ABG does not answer
; Works like fatal error 2, with a long delay at every 12th interrupt.
;------------------------------------------------------------------------------
fatal_abs:
        push    ax
        push    ax
        push    ax
        call    init_hw                 ; initialize the interfaces
        mov     al,#0x17                ; ICW1: single, edge triggered, ICW4 needed
        out     #PIC_CMD,al
        mov     al,#0x20                ; ICW2: vectors 20H to 27H
        out     #PIC_DATA,al
        mov     al,#0x0f                ; ICW4: 8086 mode, automatic EOI
        out     #PIC_DATA,al
        mov     al,#0xf9                ; only IR1 and IR2 enabled
        out     #PIC_DATA,al
        xor     bx,bx
        mov     es,bx
        mov     bx,#0x80
        lea     ax,[fatal_abs_isr]
        seg     es
        mov     [bx+8],ax
        seg     es
        mov     [bx+10],cs
        xor     al,al
        mov     [act_counter],al
        mov     al,#0x36                ; counter 0, mode 3, low and high byte
        out     #PIT_CTL,al
        mov     al,#0xff
        out     #PIT_CNT0,al
        mov     al,#0xff
        out     #PIT_CNT0,al

fatal_abs_isr:
        pop     ax
        pop     ax
        pop     ax
        mov     al,[act_counter]
        inc     al
        xor     ah,ah
        mov     cx,#0x0c                ; modulo 12
        xor     dx,dx
        div     cx
        mov     [act_counter],dl
        cmp     dl,#0
        jne     fatal_abs_wait
        mov     ax,#0x0fff              ; about 0.4 s
        or      ax,ax
        je      fatal_abs_wait

fatal_abs_delay:
        mov     cl,#0x78                ; delay: shift by 120 bits, about 0.1 ms
        shr     cl,cl
        dec     ax
        jne     fatal_abs_delay

fatal_abs_wait:
        sti
        hlt

;------------------------------------------------------------------------------
; Not used: like fatal error 4, but with a pause at every 68th interrupt
;------------------------------------------------------------------------------
fatal_unused:
        push    ax
        push    ax
        push    ax
        call    init_hw                 ; initialize the interfaces
        mov     al,#0x17                ; ICW1: single, edge triggered, ICW4 needed
        out     #PIC_CMD,al
        mov     al,#0x20                ; ICW2: vectors 20H to 27H
        out     #PIC_DATA,al
        mov     al,#0x0f                ; ICW4: 8086 mode, automatic EOI
        out     #PIC_DATA,al
        mov     al,#0xf9                ; only IR1 and IR2 enabled
        out     #PIC_DATA,al
        xor     bx,bx
        mov     es,bx
        mov     bx,#0x80
        lea     ax,[fatal_unused_isr]
        seg     es
        mov     [bx+8],ax
        seg     es
        mov     [bx+10],cs
        xor     al,al
        mov     [act_counter],al
        mov     al,#0x36                ; counter 0, mode 3, low and high byte
        out     #PIT_CTL,al
        mov     al,#0xff
        out     #PIT_CNT0,al
        mov     al,#0xff
        out     #PIT_CNT0,al

fatal_unused_isr:
        pop     ax
        pop     ax
        pop     ax
        mov     al,[act_counter]
        inc     al
        xor     ah,ah
        mov     cx,#0x44
        xor     dx,dx
        div     cx
        mov     [act_counter],dl
        cmp     dl,#0
        jne     fatal_unused_wait
        mov     ax,#0x4fff              ; about 2 s
        or      ax,ax
        je      fatal_unused_wait

fatal_unused_delay:
        mov     cl,#0x78                ; delay: shift by 120 bits, about 0.1 ms
        shr     cl,cl
        dec     ax
        jne     fatal_unused_delay

fatal_unused_wait:
        sti
        hlt

;------------------------------------------------------------------------------
; Set the screen modes back
;------------------------------------------------------------------------------
screen_reset:
        push    bp
        mov     bp,sp
        lea     di,[txt_screen_reset]   ; "[?4;?7l"
        call    put_text
        pop     bp
        ret

;------------------------------------------------------------------------------
; Clear the parity error latches of all memory cards
; 0:0400 is the control byte of the ZPS card: 0 clears and disables its error
; signals, 0E enables them again with normal (odd) parity. Each value is written
; twice, so that the RAM cell at this address gets the right parity bit, too.
; Port PER = 1 clears the OPS cards and sets normal parity.
;------------------------------------------------------------------------------
parity_reset:
        push    es
        xor     bx,bx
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
        pop     es
        ret

;------------------------------------------------------------------------------
; Initialize the parallel port and enable NMI
; PC7 is the signal /NMI-DIS for the parity errors of the ZPS (own line) and of
; the OPS cards (bus line /INT0).
;------------------------------------------------------------------------------
nmi_enable:
        push    ax
        mov     al,#0x94                ; A: input mode 0, B: output mode 1
        out     #PPI_CTL,al
        mov     al,#0x0f                ; PC7 = 1: NMI enabled
        out     #PPI_CTL,al
        pop     ax
        ret

;------------------------------------------------------------------------------
; Series of 32 beeps, SI times
;------------------------------------------------------------------------------
beep_series:
        mov     di,#0x20

beep_next:
        mov     al,#0x0d                ; PC6 = 1 and 0
        out     #PPI_CTL,al
        mov     al,#0x0c                ; clear PC6 (tone output)
        out     #PPI_CTL,al
        dec     di
        je      beep_pause
        mov     ax,#0x01f4              ; about 50 ms
        or      ax,ax
        je      beep_test

beep_delay:
        mov     cx,#0x1d                ; inner loop: about 0.1 ms

beep_loop:
        loop    beep_loop
        dec     ax

beep_test:
        jne     beep_delay
        loop    beep_next

beep_pause:
        nop
        mov     ax,#0x22b8              ; pause of about 1 s
        or      ax,ax
        je      beep_pause_test

beep_pause_delay:
        mov     cx,#0x1d                ; inner loop: about 0.1 ms

beep_pause_loop:
        loop    beep_pause_loop
        dec     ax

beep_pause_test:
        jne     beep_pause_delay
        dec     si
        je      beep_end
        jmp     beep_series

beep_end:
        ret

ver_act_fatal:
        .ascii  "86-09-10 2753-01-56AC106"
