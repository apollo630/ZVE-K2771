;==============================================================================
; wide.s - constants for instructions with 16-bit operands
;
; ASM86 has coded some small immediate operands and displacements with 16 bits.
; as86 takes the short form if it knows the value, but the long form for symbols
; which are defined later. Therefore this file must be the last one.
;==============================================================================
w_1 = 1
w_10 = 0x10
w_1c = 0x1c
w_2 = 2
w_20 = 0x20
w_38 = 0x38
w_4 = 4
w_40 = 0x40
w_6 = 6
w_8 = 8
w_cmd_letters = cmd_letters
w_cmd_table = cmd_table
w_kes_flop_param = kes_flop_param-KORG
w_kes_track0 = kes_track0-KORG
w_reg_names = reg_names
