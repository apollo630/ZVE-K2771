;==============================================================================
; mon_conf.s - configuration, messages
;
; A7100 monitor/ACT ROM V1.1 (ZVE K2771.10), offset 0x08c0 of segment F800
;==============================================================================

;------------------------------------------------------------------------------
; Configuration of the hardware (ports and mode words)
;------------------------------------------------------------------------------
cfg_baud:
        .word   0x2580                  ; fixed baud rate 9600; 0 = detect the baud rate from the characters typed

cfg_baud_cnt:
        .word   0x0008                  ; counter 2 for this baud rate: 1.229 MHz / 16 / 8 = 9600

cfg_auto_cnt:
        .word   0x0008                  ; first count value of the baud rate search

cfg_1200_cnt:
        .word   0x0040                  ; count value for 1200 baud

cfg_pit_ctl:
        .word   0x00d6                  ; PIT control

cfg_pit_cnt2:
        .word   0x00d4                  ; PIT counter 2 (baud rate)

cfg_pit_mode2:
        .byte   0xb6                    ; counter 2: mode 3, 16 bits, binary (B6H)

cfg_pit_mode0:
        .byte   0x30                    ; counter 0: mode 0 (30H)

cfg_pit_mode1:
        .byte   0x70                    ; counter 1: mode 0 (70H)

cfg_has_usart:
        .byte   0xff                    ; FF = serial port present

cfg_usart_data:
        .word   0x00d8                  ; USART data

cfg_usart_ctl:
        .word   0x00da                  ; USART mode, command, status

cfg_usart_mode:
        .byte   0xce                    ; 2 stop bits, no parity, 8 bits, clock / 16 (CEH)

cfg_usart_cmd:
        .byte   0x17                    ; RTS, error reset, receiver on, DTR, transmitter on (17H)

cfg_has_ppi:
        .byte   0xff                    ; FF = parallel port present

cfg_ppi_a:
        .word   0x00c8                  ; PPI port A

cfg_ppi_b:
        .word   0x00ca                  ; PPI port B, printer data

cfg_ppi_c:
        .word   0x00cc                  ; PPI port C

cfg_ppi_ctl:
        .word   0x00ce                  ; PPI control

cfg_ppi_mode:
        .byte   0x94                    ; port A input, port B output in mode 1 (94H)

cfg_ppi_init:
        .byte   9                       ; PC4 = 1: printer port is an output

cfg_has_pic:
        .byte   0xff                    ; FF = PIC present

cfg_pic_cmd:
        .word   0x00c0                  ; PIC ICW1, OCW2, OCW3

cfg_pic_data:
        .word   0x00c2                  ; PIC ICW2 to ICW4, mask

cfg_icw1:
        .word   0x0017                  ; edge triggered, single PIC, ICW4 follows

cfg_icw2:
        .word   0x0020                  ; interrupt types 20H to 27H

cfg_icw4:
        .word   0x001d                  ; 8086 mode, special fully nested, buffered master, normal EOI (1DH)

cfg_pic_mask:
        .byte   0xfd                    ; only level 1 (BREAK) enabled (FDH)

cfg_has_abs:
        .byte   0xff                    ; FF = screen on ABS/KGS, not on the serial port

cfg_abs_stat:
        .word   0x0200                  ; ABS/KGS status port

cfg_abs_data:
        .word   0x0202                  ; ABS/KGS data port

msg_divide:
        .byte   0x1b
        .ascii  "[p"
        .byte   0x0d,0x0a
        .asciz  "*Division by 0 attempted*"

msg_nmi:
        .byte   0x1b
        .ascii  "[p"
        .byte   0x0d,0x0a
        .asciz  "*NMI occurred*"

msg_break_at:
        .byte   0x1b
        .ascii  "[p"
        .byte   0x0d,0x0a
        .asciz  "*Break* at "

msg_break_with:
        .byte   0x1b
        .ascii  "[p"
        .byte   0x0d,0x0a
        .asciz  "*Break* with "

msg_equal:
        .asciz  " = "

msg_overflow:
        .byte   0x1b
        .ascii  "[p"
        .byte   0x0d,0x0a
        .asciz  "*Overflow occurred*"

msg_pic_level:
        .byte   0x1b
        .ascii  "[p"
        .byte   0x0d,0x0a
        .asciz  "*INT on PIC Level "

msg_syntax:
        .asciz  "Syntax Error"

msg_no_npx:
        .asciz  "NPX unavailable"

msg_bad_cmd:
        .asciz  "Bad Command"

msg_bad_expr:
        .asciz  "Invalid Expression"

msg_control_c:
        .asciz  "*Control C*"

msg_bad_patch:
        .byte   0x0d,0x0a
        .asciz  "Bad Patch Byte = "

msg_bad_emds:
        .byte   0x0d,0x0a
        .asciz  "Bad EMDS Connection"

msg_nesting:
        .byte   0x0d,0x0a
        .asciz  "Improper nesting of repeat factors"

msg_no_write:
        .asciz  "Cannot write in Location "

msg_no_lp:
        .byte   0x0d,0x0a
        .asciz  ":LP: not available"

msg_no_device:
        .byte   0x0d,0x0a
        .asciz  "No device ready"

;------------------------------------------------------------------------------
; Printer initialisation: length and characters, 0 = none
;------------------------------------------------------------------------------
lp_init:
        .byte   0

cfg_npx_cmds:
        .byte   0                       ; FF = monitor with coprocessor commands; 0 in the A7100
