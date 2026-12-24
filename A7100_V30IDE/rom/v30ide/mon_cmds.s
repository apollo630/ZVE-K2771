;==============================================================================
; mon_cmds.s - commands of the monitor: the list of the original ROM and the new commands Q and OFF
;
; The search routine is in the original file mon_cmd.s, which has an unused copy of the original list.
;==============================================================================
v30_cmd_letters:
        .asciz  "CDFGIMNOPSTXUVWBQ<>*"

v30_cmd_table:
        .word   cmd_c                   ; C compare memory
        .word   cmd_d                   ; D display memory
        .word   cmd_f                   ; F find
        .word   cmd_g                   ; G go
        .word   cmd_i                   ; I input from port
        .word   cmd_m                   ; M move memory
        .word   cmd_n                   ; N single step
        .word   cmd_o_off               ; O output to port, OFF switches the computer off
        .word   cmd_p                   ; P print
        .word   cmd_s                   ; S substitute memory
        .word   cmd_t                   ; T transmit memory to the host
        .word   cmd_x                   ; X examine/change registers
        .word   cmd_u                   ; U user command
        .word   cmd_v                   ; V user command
        .word   cmd_w                   ; W user command
        .word   cmd_b                   ; B boot
        .word   cmd_q                   ; Q clock of the CPU (quartz)
        .word   cmd_loop_begin          ; < start of a repeat loop
        .word   cmd_loop_end            ; > end of a repeat loop
        .word   cmd_comment             ; * comment, ignores the rest of the line

;------------------------------------------------------------------------------
; Constants for instructions with 16-bit operands, see wide.s of the original ROM. This file has to stand behind the
; files of the monitor.
;------------------------------------------------------------------------------
w_1c = 0x1c
w_38 = 0x38
w_6 = 6
w_cmd_letters = v30_cmd_letters
w_cmd_table = v30_cmd_table
w_reg_names = reg_names
