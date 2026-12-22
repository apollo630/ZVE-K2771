;==============================================================================
; mon_dasm.s - disassembler (used by DX and N) and service dispatcher
;
; A7100 monitor/ACT ROM V1.1 (ZVE K2771.10), offset 0x1d0e of segment F800
;==============================================================================
        .byte   0xff,0xff               ; fill up to the next paragraph

msg_monitor:
        .byte   0x0d,0x0a               ; sign-on message
        .asciz  "MONITOR  A 7100, V1.1"
        .byte   0xff,0xff,0xff
        .byte   0xff,0xff,0xff,0xff,0xff  ; fill up to the next paragraph

reg16_names:
        .ascii  "AXCXDXBXSPBPSIDI"      ; in the order of the register field

reg8_names:
        .ascii  "ALCLDLBLAHCHDHBH"

sreg_names:
        .ascii  "ESCSSSDS"

ea_names:
        .asciz  "BX+SI"                 ; 6 bytes per r/m value
        .asciz  "BX+DI"
        .asciz  "BP+SI"
        .asciz  "BP+DI"
        .asciz  "SI"
        .byte   0,0,0
        .asciz  "DI"
        .byte   0,0,0
        .asciz  "BP"
        .byte   0,0,0
        .asciz  "BX"

dx_operands:
        .asciz  "AL,DX"                 ; 6 bytes per text
        .asciz  "DX,AL"
        .asciz  "AX,DX"
        .asciz  "DX,AX"
        .asciz  "; FAR"
        .asciz  "; NEAR"

txt_a_eq:
        .asciz  "A = "                  ; address of the operand

txt_dollar:
        .asciz  "; $"                   ; distance of a jump

txt_imm:
        .asciz  "; IMM = "

txt_quote:
        .asciz  " '"

txt_ptr:
        .asciz  " PTR "

txt_tbyte:
        .byte   0x54

txt_byte:
        .asciz  "BYTE"

txt_dword:
        .byte   0x44

txt_word:
        .asciz  "WORD"

size_names:
        .word   txt_byte                ; index: bits 2 to 4 of dasm_size
        .word   txt_word
        .word   txt_dword
        .word   txt_qword
        .word   txt_tbyte

txt_qword:
        .asciz  "QWORD"

txt_si:
        .asciz  "[SI]"

txt_si_es:
        .ascii  "[SI],"

txt_es:
        .asciz  "ES:"

txt_es_di:
        .asciz  "ES:[DI],"

txt_di:
        .asciz  "[DI]"

txt_1:
        .asciz  ",1"

txt_cl:
        .asciz  ",CL"

txt_ax:
        .asciz  "AX,"

txt_al:
        .asciz  "AL,"

txt_to_ax:
        .asciz  ",AX"

txt_to_al:
        .asciz  ",AL"

;------------------------------------------------------------------------------
; Mnemonics, 6 characters each, numbered from 1
;------------------------------------------------------------------------------
mnemonics:
        .ascii  "AAA   "                ; 1
        .ascii  "AAD   "                ; 2
        .ascii  "AAM   "                ; 3
        .ascii  "AAS   "                ; 4
        .ascii  "ADC   "                ; 5
        .ascii  "ADD   "                ; 6
        .ascii  "AND   "                ; 7
        .ascii  "CALL  "                ; 8
        .ascii  "CBW   "                ; 9
        .ascii  "CLC   "                ; 10
        .ascii  "CLD   "                ; 11
        .ascii  "CLI   "                ; 12
        .ascii  "CMC   "                ; 13
        .ascii  "CMP   "                ; 14
        .ascii  "CMPS  "                ; 15
        .ascii  "CWD   "                ; 16
        .ascii  "DAA   "                ; 17
        .ascii  "DAS   "                ; 18
        .ascii  "DEC   "                ; 19
        .ascii  "DIV   "                ; 20
        .ascii  "ESC   "                ; 21
        .ascii  "HLT   "                ; 22
        .ascii  "IDIV  "                ; 23
        .ascii  "IMUL  "                ; 24
        .ascii  "IN    "                ; 25
        .ascii  "INC   "                ; 26
        .ascii  "INT   "                ; 27
        .ascii  "INTO  "                ; 28
        .ascii  "IRET  "                ; 29
        .ascii  "JA    "                ; 30
        .ascii  "JB    "                ; 31
        .ascii  "JBE   "                ; 32
        .ascii  "JCXZ  "                ; 33
        .ascii  "JZ    "                ; 34
        .ascii  "JG    "                ; 35
        .ascii  "JGE   "                ; 36
        .ascii  "JL    "                ; 37
        .ascii  "JLE   "                ; 38
        .ascii  "JMP   "                ; 39
        .ascii  "JNB   "                ; 40
        .ascii  "JNZ   "                ; 41
        .ascii  "JNO   "                ; 42
        .ascii  "JNS   "                ; 43
        .ascii  "JO    "                ; 44
        .ascii  "JPE   "                ; 45
        .ascii  "JPO   "                ; 46
        .ascii  "JS    "                ; 47
        .ascii  "LAHF  "                ; 48
        .ascii  "LDS   "                ; 49
        .ascii  "LEA   "                ; 50
        .ascii  "LES   "                ; 51
        .ascii  "LOCK  "                ; 52
        .ascii  "LODS  "                ; 53
        .ascii  "LOOP  "                ; 54
        .ascii  "LOOPZ "                ; 55
        .ascii  "LOOPNZ"                ; 56
        .ascii  "MOV   "                ; 57
        .ascii  "MOVS  "                ; 58
        .ascii  "MUL   "                ; 59
        .ascii  "NEG   "                ; 60
        .ascii  "??    "                ; 61
        .ascii  "NOP   "                ; 62
        .ascii  "NOT   "                ; 63
        .ascii  "OR    "                ; 64
        .ascii  "OUT   "                ; 65
        .ascii  "POP   "                ; 66
        .ascii  "POPF  "                ; 67
        .ascii  "PUSH  "                ; 68
        .ascii  "PUSHF "                ; 69
        .ascii  "RCL   "                ; 70
        .ascii  "RCR   "                ; 71
        .ascii  "REP   "                ; 72
        .ascii  "REPZ  "                ; 73
        .ascii  "RET   "                ; 74
        .ascii  "ROL   "                ; 75
        .ascii  "ROR   "                ; 76
        .ascii  "SAHF  "                ; 77
        .ascii  "SAR   "                ; 78
        .ascii  "SBB   "                ; 79
        .ascii  "SCAS  "                ; 80
        .ascii  "??SEG "                ; 81
        .ascii  "SHL   "                ; 82
        .ascii  "SHR   "                ; 83
        .ascii  "STC   "                ; 84
        .ascii  "STD   "                ; 85
        .ascii  "STI   "                ; 86
        .ascii  "STOS  "                ; 87
        .ascii  "SUB   "                ; 88
        .ascii  "TEST  "                ; 89
        .ascii  "WAIT  "                ; 90
        .ascii  "XCHG  "                ; 91
        .ascii  "XLAT  "                ; 92
        .ascii  "XOR   "                ; 93
        .ascii  "FWAIT "                ; 94

;------------------------------------------------------------------------------
; Opcode table, 2 bytes per opcode
; Byte 1: number of the mnemonic, or bit 7 = 1: the mnemonic depends on the
; reg field of the second byte, bits 0-1 = group in group_table. Byte 2: upper
; half = operand format (index in format_table), lower half = parameter of the
; format; format 2 = prefixes and WAIT/NOP.
;------------------------------------------------------------------------------
opcode_table:
        .byte   0x06,0x80               ; 00 ADD
        .byte   0x06,0x81               ; 01 ADD
        .byte   0x06,0x82               ; 02 ADD
        .byte   0x06,0x83               ; 03 ADD
        .byte   0x06,0x50               ; 04 ADD
        .byte   0x06,0x60               ; 05 ADD
        .byte   0x44,0x30               ; 06 PUSH
        .byte   0x42,0x34               ; 07 POP
        .byte   0x40,0x80               ; 08 OR
        .byte   0x40,0x81               ; 09 OR
        .byte   0x40,0x82               ; 0A OR
        .byte   0x40,0x83               ; 0B OR
        .byte   0x40,0x50               ; 0C OR
        .byte   0x40,0x60               ; 0D OR
        .byte   0x44,0x31               ; 0E PUSH
        .byte   0x3d,0x00               ; 0F ??
        .byte   0x05,0x80               ; 10 ADC
        .byte   0x05,0x81               ; 11 ADC
        .byte   0x05,0x82               ; 12 ADC
        .byte   0x05,0x83               ; 13 ADC
        .byte   0x05,0x50               ; 14 ADC
        .byte   0x05,0x60               ; 15 ADC
        .byte   0x44,0x32               ; 16 PUSH
        .byte   0x42,0x36               ; 17 POP
        .byte   0x4f,0x80               ; 18 SBB
        .byte   0x4f,0x81               ; 19 SBB
        .byte   0x4f,0x82               ; 1A SBB
        .byte   0x4f,0x83               ; 1B SBB
        .byte   0x4f,0x50               ; 1C SBB
        .byte   0x4f,0x60               ; 1D SBB
        .byte   0x44,0x33               ; 1E PUSH
        .byte   0x42,0x37               ; 1F POP
        .byte   0x07,0x80               ; 20 AND
        .byte   0x07,0x81               ; 21 AND
        .byte   0x07,0x82               ; 22 AND
        .byte   0x07,0x83               ; 23 AND
        .byte   0x07,0x50               ; 24 AND
        .byte   0x07,0x60               ; 25 AND
        .byte   0x51,0x20               ; 26 ??SEG
        .byte   0x11,0x00               ; 27 DAA
        .byte   0x58,0x80               ; 28 SUB
        .byte   0x58,0x81               ; 29 SUB
        .byte   0x58,0x82               ; 2A SUB
        .byte   0x58,0x83               ; 2B SUB
        .byte   0x58,0x50               ; 2C SUB
        .byte   0x58,0x60               ; 2D SUB
        .byte   0x51,0x21               ; 2E ??SEG
        .byte   0x12,0x00               ; 2F DAS
        .byte   0x5d,0x80               ; 30 XOR
        .byte   0x5d,0x81               ; 31 XOR
        .byte   0x5d,0x82               ; 32 XOR
        .byte   0x5d,0x83               ; 33 XOR
        .byte   0x5d,0x50               ; 34 XOR
        .byte   0x5d,0x60               ; 35 XOR
        .byte   0x51,0x22               ; 36 ??SEG
        .byte   0x01,0x00               ; 37 AAA
        .byte   0x0e,0x80               ; 38 CMP
        .byte   0x0e,0x81               ; 39 CMP
        .byte   0x0e,0x82               ; 3A CMP
        .byte   0x0e,0x83               ; 3B CMP
        .byte   0x0e,0x50               ; 3C CMP
        .byte   0x0e,0x60               ; 3D CMP
        .byte   0x51,0x23               ; 3E ??SEG
        .byte   0x04,0x00               ; 3F AAS
        .byte   0x1a,0x40               ; 40 INC
        .byte   0x1a,0x41               ; 41 INC
        .byte   0x1a,0x42               ; 42 INC
        .byte   0x1a,0x43               ; 43 INC
        .byte   0x1a,0x44               ; 44 INC
        .byte   0x1a,0x45               ; 45 INC
        .byte   0x1a,0x46               ; 46 INC
        .byte   0x1a,0x47               ; 47 INC
        .byte   0x13,0x40               ; 48 DEC
        .byte   0x13,0x41               ; 49 DEC
        .byte   0x13,0x42               ; 4A DEC
        .byte   0x13,0x43               ; 4B DEC
        .byte   0x13,0x44               ; 4C DEC
        .byte   0x13,0x45               ; 4D DEC
        .byte   0x13,0x46               ; 4E DEC
        .byte   0x13,0x47               ; 4F DEC
        .byte   0x44,0x40               ; 50 PUSH
        .byte   0x44,0x41               ; 51 PUSH
        .byte   0x44,0x42               ; 52 PUSH
        .byte   0x44,0x43               ; 53 PUSH
        .byte   0x44,0x44               ; 54 PUSH
        .byte   0x44,0x45               ; 55 PUSH
        .byte   0x44,0x46               ; 56 PUSH
        .byte   0x44,0x47               ; 57 PUSH
        .byte   0x42,0x40               ; 58 POP
        .byte   0x42,0x41               ; 59 POP
        .byte   0x42,0x42               ; 5A POP
        .byte   0x42,0x43               ; 5B POP
        .byte   0x42,0x44               ; 5C POP
        .byte   0x42,0x45               ; 5D POP
        .byte   0x42,0x46               ; 5E POP
        .byte   0x42,0x47               ; 5F POP
        .byte   0x3d,0x00               ; 60 ??
        .byte   0x3d,0x00               ; 61 ??
        .byte   0x3d,0x00               ; 62 ??
        .byte   0x3d,0x00               ; 63 ??
        .byte   0x3d,0x00               ; 64 ??
        .byte   0x3d,0x00               ; 65 ??
        .byte   0x3d,0x00               ; 66 ??
        .byte   0x3d,0x00               ; 67 ??
        .byte   0x3d,0x00               ; 68 ??
        .byte   0x3d,0x00               ; 69 ??
        .byte   0x3d,0x00               ; 6A ??
        .byte   0x3d,0x00               ; 6B ??
        .byte   0x3d,0x00               ; 6C ??
        .byte   0x3d,0x00               ; 6D ??
        .byte   0x3d,0x00               ; 6E ??
        .byte   0x3d,0x00               ; 6F ??
        .byte   0x2c,0x70               ; 70 JO
        .byte   0x2a,0x70               ; 71 JNO
        .byte   0x1f,0x70               ; 72 JB
        .byte   0x28,0x70               ; 73 JNB
        .byte   0x22,0x70               ; 74 JZ
        .byte   0x29,0x70               ; 75 JNZ
        .byte   0x20,0x70               ; 76 JBE
        .byte   0x1e,0x70               ; 77 JA
        .byte   0x2f,0x70               ; 78 JS
        .byte   0x2b,0x70               ; 79 JNS
        .byte   0x2d,0x70               ; 7A JPE
        .byte   0x2e,0x70               ; 7B JPO
        .byte   0x25,0x70               ; 7C JL
        .byte   0x24,0x70               ; 7D JGE
        .byte   0x26,0x70               ; 7E JLE
        .byte   0x23,0x70               ; 7F JG
        .byte   0x80,0x90               ; 80 group 0
        .byte   0x80,0x91               ; 81 group 0
        .byte   0x80,0x90               ; 82 group 0
        .byte   0x80,0x93               ; 83 group 0
        .byte   0x59,0x82               ; 84 TEST
        .byte   0x59,0x83               ; 85 TEST
        .byte   0x5b,0x82               ; 86 XCHG
        .byte   0x5b,0x83               ; 87 XCHG
        .byte   0x39,0x80               ; 88 MOV
        .byte   0x39,0x81               ; 89 MOV
        .byte   0x39,0x82               ; 8A MOV
        .byte   0x39,0x83               ; 8B MOV
        .byte   0x39,0xa1               ; 8C MOV
        .byte   0x32,0x83               ; 8D LEA
        .byte   0x39,0xa0               ; 8E MOV
        .byte   0x42,0xb0               ; 8F POP
        .byte   0x3e,0x2d               ; 90 NOP
        .byte   0x5b,0x02               ; 91 XCHG
        .byte   0x5b,0x02               ; 92 XCHG
        .byte   0x5b,0x02               ; 93 XCHG
        .byte   0x5b,0x02               ; 94 XCHG
        .byte   0x5b,0x02               ; 95 XCHG
        .byte   0x5b,0x02               ; 96 XCHG
        .byte   0x5b,0x02               ; 97 XCHG
        .byte   0x09,0x00               ; 98 CBW
        .byte   0x10,0x00               ; 99 CWD
        .byte   0x08,0x01               ; 9A CALL
        .byte   0x5a,0x2c               ; 9B WAIT
        .byte   0x45,0x00               ; 9C PUSHF
        .byte   0x43,0x00               ; 9D POPF
        .byte   0x4d,0x00               ; 9E SAHF
        .byte   0x30,0x00               ; 9F LAHF
        .byte   0x39,0xe2               ; A0 MOV
        .byte   0x39,0xe3               ; A1 MOV
        .byte   0x39,0xe0               ; A2 MOV
        .byte   0x39,0xe1               ; A3 MOV
        .byte   0x3a,0xd2               ; A4 MOVS
        .byte   0x3a,0xd3               ; A5 MOVS
        .byte   0x0f,0xd4               ; A6 CMPS
        .byte   0x0f,0xd5               ; A7 CMPS
        .byte   0x59,0x50               ; A8 TEST
        .byte   0x59,0x60               ; A9 TEST
        .byte   0x57,0xd6               ; AA STOS
        .byte   0x57,0xd7               ; AB STOS
        .byte   0x35,0xd0               ; AC LODS
        .byte   0x35,0xd1               ; AD LODS
        .byte   0x50,0xd6               ; AE SCAS
        .byte   0x50,0xd7               ; AF SCAS
        .byte   0x39,0x50               ; B0 MOV
        .byte   0x39,0x51               ; B1 MOV
        .byte   0x39,0x52               ; B2 MOV
        .byte   0x39,0x53               ; B3 MOV
        .byte   0x39,0x54               ; B4 MOV
        .byte   0x39,0x55               ; B5 MOV
        .byte   0x39,0x56               ; B6 MOV
        .byte   0x39,0x57               ; B7 MOV
        .byte   0x39,0x60               ; B8 MOV
        .byte   0x39,0x61               ; B9 MOV
        .byte   0x39,0x62               ; BA MOV
        .byte   0x39,0x63               ; BB MOV
        .byte   0x39,0x64               ; BC MOV
        .byte   0x39,0x65               ; BD MOV
        .byte   0x39,0x66               ; BE MOV
        .byte   0x39,0x67               ; BF MOV
        .byte   0x3d,0x00               ; C0 ??
        .byte   0x3d,0x00               ; C1 ??
        .byte   0x4a,0x69               ; C2 RET
        .byte   0x4a,0x0d               ; C3 RET
        .byte   0x33,0x8f               ; C4 LES
        .byte   0x31,0x8f               ; C5 LDS
        .byte   0x39,0x90               ; C6 MOV
        .byte   0x39,0x91               ; C7 MOV
        .byte   0x3d,0x00               ; C8 ??
        .byte   0x3d,0x00               ; C9 ??
        .byte   0x4a,0x68               ; CA RET
        .byte   0x4a,0x0c               ; CB RET
        .byte   0x1b,0x03               ; CC INT
        .byte   0x1b,0x59               ; CD INT
        .byte   0x1c,0x00               ; CE INTO
        .byte   0x1d,0x00               ; CF IRET
        .byte   0x81,0xf0               ; D0 group 1
        .byte   0x81,0xf1               ; D1 group 1
        .byte   0x81,0xf2               ; D2 group 1
        .byte   0x81,0xf3               ; D3 group 1
        .byte   0x03,0x04               ; D4 AAM
        .byte   0x02,0x04               ; D5 AAD
        .byte   0x3d,0x00               ; D6 ??
        .byte   0x5c,0x00               ; D7 XLAT
        .byte   0x15,0x10               ; D8 ESC
        .byte   0x15,0x11               ; D9 ESC
        .byte   0x15,0x12               ; DA ESC
        .byte   0x15,0x13               ; DB ESC
        .byte   0x15,0x14               ; DC ESC
        .byte   0x15,0x15               ; DD ESC
        .byte   0x15,0x16               ; DE ESC
        .byte   0x15,0x17               ; DF ESC
        .byte   0x38,0x70               ; E0 LOOPNZ
        .byte   0x37,0x70               ; E1 LOOPZ
        .byte   0x36,0x70               ; E2 LOOP
        .byte   0x21,0x70               ; E3 JCXZ
        .byte   0x19,0x50               ; E4 IN
        .byte   0x19,0x5b               ; E5 IN
        .byte   0x41,0x5c               ; E6 OUT
        .byte   0x41,0x5d               ; E7 OUT
        .byte   0x08,0x71               ; E8 CALL
        .byte   0x27,0x71               ; E9 JMP
        .byte   0x27,0x01               ; EA JMP
        .byte   0x27,0x70               ; EB JMP
        .byte   0x19,0x08               ; EC IN
        .byte   0x19,0x0a               ; ED IN
        .byte   0x41,0x09               ; EE OUT
        .byte   0x41,0x0b               ; EF OUT
        .byte   0x34,0x2e               ; F0 LOCK
        .byte   0x3d,0x00               ; F1 ??
        .byte   0x48,0x2f               ; F2 REP
        .byte   0x49,0x2f               ; F3 REPZ
        .byte   0x16,0x00               ; F4 HLT
        .byte   0x0d,0x00               ; F5 CMC
        .byte   0x82,0xb0               ; F6 group 2
        .byte   0x82,0xb1               ; F7 group 2
        .byte   0x0a,0x00               ; F8 CLC
        .byte   0x54,0x00               ; F9 STC
        .byte   0x0c,0x00               ; FA CLI
        .byte   0x56,0x00               ; FB STI
        .byte   0x0b,0x00               ; FC CLD
        .byte   0x55,0x00               ; FD STD
        .byte   0x83,0xb0               ; FE group 3
        .byte   0x83,0xb1               ; FF group 3

;------------------------------------------------------------------------------
; Mnemonic numbers of the groups, 4 groups with 8 entries for reg = 0 to 7
;------------------------------------------------------------------------------
group_table:
        .byte   0x06                    ; group 0: ADD
        .byte   0x40                    ; OR
        .byte   0x05                    ; ADC
        .byte   0x4f                    ; SBB
        .byte   0x07                    ; AND
        .byte   0x58                    ; SUB
        .byte   0x5d                    ; XOR
        .byte   0x0e                    ; CMP
        .byte   0x4b                    ; group 1: ROL
        .byte   0x4c                    ; ROR
        .byte   0x46                    ; RCL
        .byte   0x47                    ; RCR
        .byte   0x52                    ; SHL
        .byte   0x53                    ; SHR
        .byte   0x3d                    ; ??
        .byte   0x4e                    ; SAR
        .byte   0x59                    ; group 2: TEST
        .byte   0x3d                    ; ??
        .byte   0x3f                    ; NOT
        .byte   0x3c                    ; NEG
        .byte   0x3b                    ; MUL
        .byte   0x18                    ; IMUL
        .byte   0x14                    ; DIV
        .byte   0x17                    ; IDIV
        .byte   0x1a                    ; group 3: INC
        .byte   0x13                    ; DEC
        .byte   0x08                    ; CALL
        .byte   0x08                    ; CALL
        .byte   0x27                    ; JMP
        .byte   0x27                    ; JMP
        .byte   0x44                    ; PUSH
        .byte   0x3d                    ; ??

format_table:
        .word   fmt_special             ; routines for the operand formats 0 to 15
        .word   fmt_esc
        .word   0x0000                  ; format 2: prefixes, handled in advance
        .word   fmt_sreg
        .word   fmt_reg16
        .word   fmt_imm8
        .word   fmt_imm16
        .word   fmt_rel
        .word   fmt_reg_rm
        .word   fmt_rm_imm
        .word   fmt_mov_sreg
        .word   fmt_rm
        .word   0x0000                  ; format 12: not used
        .word   fmt_string
        .word   fmt_direct
        .word   fmt_shift

special_table:
        .word   spec_none               ; format 0, parameters 0 to 4 (instructions with special operands)
        .word   spec_far
        .word   spec_xchg
        .word   spec_int3
        .word   spec_skip

;------------------------------------------------------------------------------
; Disassemble the instruction at ES:BX into dasm_buf
; Returns BX = next instruction, AX = dasm_flags. SI is the read pointer in
; the program, DL/DH the entry of the opcode table.
;------------------------------------------------------------------------------
disassemble:
        xor     ax,ax
        mov     [dasm_flags],al
        mov     [dasm_size],al
        mov     [dasm_len],al
        mov     si,bx

dasm_next_byte:
        seg     es
        mov     bl,[si]
        inc     si
        mov     bh,#0
        shl     bx,#1
        seg     cs
        mov     ax,[bx+opcode_table]    ; entry of this opcode
        mov     dx,ax                   ; DL = mnemonic, DH = operand format
        test    al,#0x80                ; group?
        je      dasm_single
        and     al,#3                   ; group number * 64
        ror     al,#1
        ror     al,#1
        seg     es
        mov     bl,[si]                 ; reg field of the second byte
        and     bx,#w_38
        or      bl,al                   ; r/m operand gets AL
        mov     cl,#3                   ; index = group * 8 + reg
        shr     bx,cl
        push    bx
        seg     cs
        mov     bl,[bx+group_table]
        call    put_mnemonic            ; print the mnemonic
        pop     bx
        cmp     bl,#0x10                ; group 2 (F6/F7), reg = 0: TEST has an immediate operand
        jne     dasm_group_ff
        sub     dh,#0x20                ; other format

dasm_group_ff:
        cmp     bl,#0x19                ; group 3 (FE/FF), CALL and JMP with memory operand: WORD or DWORD PTR
        jna     dasm_format
        cmp     bl,#0x1e
        jnb     dasm_format
        test    al,#1                   ; indirect or intersegment
        mov     al,#4
        je      dasm_group_size
        mov     al,#8

dasm_group_size:
        or      al,#0x80
        or      [dasm_size],al
        call    put_rm                  ; print the memory operand
        jmp     dasm_done
        nop                             ; padding: the assembler had reserved a long jump

dasm_operands:
        call    put_mnemonic

dasm_format:
        mov     bl,dh
        and     bx,#0xf0                ; upper half * 2 = index
        mov     cl,#3
        shr     bx,cl
        and     dh,#0x0f                ; lower half = parameter in AL
        mov     al,dh
        seg     cs
        call    word ptr [bx+format_table]

dasm_done:
        mov     bx,si
        mov     al,[dasm_flags]         ; result AL = flags
        mov     ah,#0
        ret

dasm_to_int:
        br      dasm_int

dasm_single:
        cmp     al,#0x15                ; ESC opcode D8 to DF
        je      dasm_esc
        cmp     al,#0x1b                ; INT: coprocessor emulation?
        je      dasm_to_int

dasm_normal:
        mov     al,dh
        and     al,#0xf0
        cmp     al,#0x20                ; format 2: prefix
        mov     bl,dl
        jne     dasm_operands
        mov     al,dh
        cmp     al,#0x2c                ; WAIT
        je      dasm_wait
        cmp     al,#0x2d                ; NOP
        jne     dasm_prefix
        push    si
        call    skip_override           ; look behind the NOP for a coprocessor instruction
        call    dasm_nowait
        pop     cx
        jb      dasm_done
        mov     si,cx                   ; it was a NOP only

dasm_print_only:
        call    put_mnemonic
        jmp     dasm_done

dasm_prefix:
        cmp     al,#0x23
        ja      dasm_prefix_name
        or      [dasm_size],al          ; parameter 0-3 + 20H: segment override
        br      dasm_next_byte

dasm_prefix_name:
        mov     bl,dl
        call    put_prefix              ; LOCK, REP
        cmp     al,#0x2e
        je      dasm_prefix_next
        or      byte ptr [dasm_flags],#1  ; not finished, the next instruction belongs to it

dasm_prefix_next:
        br      dasm_next_byte

dasm_wait:
        or      byte ptr [dasm_flags],#8  ; WAIT, maybe part of a coprocessor instruction
        push    si
        call    skip_override           ; skip a segment prefix
        seg     es
        mov     al,[si]
        and     al,#0xf8
        cmp     al,#0xd8                ; ESC follows?
        seg     es
        mov     al,[si]
        jne     dasm_wait_only
        pop     cx
        inc     si
        test    byte ptr [npx_flags],#1 ; coprocessor present?
        je      dasm_npx_wait
        jmp     dasm_npx

dasm_wait_only:
        pop     si
        test    byte ptr [npx_flags],#1 ; coprocessor present?
        je      dasm_print_only
        mov     bl,#0x5e                ; mnemonic 94: FWAIT
        jmp     dasm_print_only

dasm_esc:
        seg     es
        mov     al,[si-1]
        test    byte ptr [npx_flags],#1 ; coprocessor present: decode the instruction, else print it as ESC
        jne     dasm_npx

dasm_not_npx:
        jmp     dasm_normal

;------------------------------------------------------------------------------
; INT 14H to 1FH: calls of the 8087 emulator instead of ESC (only if bit 2 of
; npx_flags is set)
;------------------------------------------------------------------------------
dasm_int:
        test    byte ptr [npx_flags],#4
        je      dasm_not_npx
        seg     es
        mov     al,[si]
        cmp     al,#0x14
        jb      dasm_not_npx
        cmp     al,#0x1f
        ja      dasm_not_npx
        inc     si
        cmp     al,#0x18                ; 18H to 1FH = D8H to DFH
        jnb     dasm_npx
        add     al,#0x0c                ; 14H to 17H: the segment override is in the number
        or      [dasm_size],al
        seg     es
        mov     al,[si]
        inc     si

dasm_npx:
        call    dasm_npx_instr
        jb      dasm_npx_done
        test    byte ptr [dasm_flags],#8
        je      dasm_as_esc

dasm_npx_wait:
        and     byte ptr [dasm_flags],#0xf7
        mov     bl,#0x5a                ; WAIT
        call    put_prefix

dasm_as_esc:
        mov     dl,#0x15
        mov     bl,dl
        seg     es
        mov     dh,[si-1]
        and     dh,#7
        or      dh,#0x10
        br      dasm_operands

dasm_npx_done:
        and     byte ptr [dasm_flags],#0xf7
        br      dasm_done

;------------------------------------------------------------------------------
; Skip a segment override prefix and remember it
;------------------------------------------------------------------------------
skip_override:
        push    ax
        seg     es
        mov     al,[si]
        and     al,#0xe7
        cmp     al,#0x26
        jne     skip_override_end
        seg     es
        mov     al,[si]
        inc     si
        shr     ax,#1
        shr     ax,#1
        shr     ax,#1
        and     al,#3
        or      al,#0x20
        or      [dasm_size],al          ; bit 5 and number of the segment register

skip_override_end:
        pop     ax
        ret

;------------------------------------------------------------------------------
; Format 0: no operand or special operands
;------------------------------------------------------------------------------
fmt_special:
        cmp     al,#8
        jnb     fmt_special_text
        mov     bl,al                   ; parameters 0-7: routine
        mov     bh,#0
        shl     bx,#1
        seg     cs
        jmp     word ptr [bx+special_table]

fmt_special_text:
        and     ax,#7                   ; 8-11: DX operands, 12: "; FAR", 13: "; NEAR"
        cmp     al,#4
        mov     bx,ax
        jb      fmt_text_index
        mov     al,#0x1e
        call    dasm_tab
        mov     ax,bx

fmt_text_index:
        shl     bx,#1
        add     bx,ax                   ; * 6
        shl     bx,#1
        add     bx,#dx_operands         ; "AL,DX"
        call    dasm_text
        ret

spec_none:
        ret

;------------------------------------------------------------------------------
; Far CALL and JMP: segment:offset
;------------------------------------------------------------------------------
spec_far:
        seg     es
        mov     ax,[si+2]
        call    put_word_h
        mov     al,#0x3a                ; ':'
        call    dasm_char
        seg     es
        mov     ax,[si]
        call    put_word_h
        add     si,#4
        ret

;------------------------------------------------------------------------------
; XCHG AX,reg
;------------------------------------------------------------------------------
spec_xchg:
        mov     bx,#txt_ax              ; "AX,"
        call    dasm_text
        seg     es
        mov     al,[si-1]
        call    put_reg16               ; name of the 16-bit register
        ret

spec_int3:
        mov     al,#0x33                ; INT 3
        call    dasm_char
        ret

spec_skip:
        inc     si                      ; AAM and AAD: skip the second byte
        ret

;------------------------------------------------------------------------------
; Format 1: ESC number,operand
;------------------------------------------------------------------------------
fmt_esc:
        or      byte ptr [dasm_size],#4
        mov     ah,al
        seg     es
        mov     al,[si]
        shl     al,#1                   ; number = 3 bits of the opcode and the reg field
        shl     al,#1
        mov     cl,#5
        shr     ax,cl
        and     al,#0x3f
        call    put_dec_u               ; unsigned decimal
        mov     al,#0x2c                ; ','
        call    dasm_char
        call    put_rm                  ; memory or register operand
        ret

;------------------------------------------------------------------------------
; Format 3: segment register (PUSH and POP)
;------------------------------------------------------------------------------
fmt_sreg:
        test    al,#4
        je      fmt_sreg_print
        or      byte ptr [dasm_flags],#0x10  ; POP of a segment register: no trap behind it

fmt_sreg_print:
        call    put_sreg                ; name of the segment register
        ret

;------------------------------------------------------------------------------
; Format 4: 16-bit register
;------------------------------------------------------------------------------
fmt_reg16:
        call    put_reg16               ; name of the 16-bit register
        ret

;------------------------------------------------------------------------------
; Format 5: 8-bit immediate operand
; Parameter 0-7: register,number; 8-9: number; 10-11: AX,port or AL,port; 12
; ff.: port,AX or port,AL
;------------------------------------------------------------------------------
fmt_imm8:
        cmp     al,#7
        ja      fmt_imm8_port
        call    put_reg                 ; name of the register

fmt_imm8_value:
        call    dasm_comma              ; ","
        seg     es
        mov     al,[si]
        inc     si
        call    put_imm8
        cmp     al,#0x20                ; printable: show the character, too
        jb      fmt_imm8_end
        cmp     al,#0x7f
        jnb     fmt_imm8_end
        mov     bx,#txt_quote           ; "'"
        call    dasm_text
        call    dasm_char
        mov     al,#0x27                ; quote
        call    dasm_char

fmt_imm8_end:
        ret

fmt_imm8_port:
        cmp     al,#9
        je      fmt_imm8_number
        cmp     al,#0x0b
        ja      fmt_out_port
        mov     bx,#txt_ax              ; "AX,"
        call    dasm_text

fmt_imm8_number:
        seg     es
        mov     al,[si]
        inc     si
        call    put_imm8
        ret

fmt_out_port:
        cmp     al,#0x0c
        lahf                            ; keep the result of the comparison
        seg     es
        mov     al,[si]
        inc     si
        call    put_byte_h
        sahf
        mov     bx,#txt_to_ax           ; ",AX"
        ja      fmt_out_reg
        mov     bx,#txt_to_al           ; ",AL"

fmt_out_reg:
        call    dasm_text
        ret

;------------------------------------------------------------------------------
; Format 9: r/m,number
;------------------------------------------------------------------------------
fmt_rm_imm:
        or      byte ptr [dasm_size],#0x80
        call    put_rm_size             ; memory or register operand
        or      al,al
        je      fmt_imm8_value
        test    al,#2                   ; opcode 83H: byte with sign extension
        je      fmt_imm16_value
        call    dasm_comma              ; ","
        seg     es
        mov     al,[si]
        inc     si
        cbw
        jmp     fmt_print_imm

;------------------------------------------------------------------------------
; Format 6: 16-bit immediate operand
;------------------------------------------------------------------------------
fmt_imm16:
        cmp     al,#7
        ja      fmt_ret_n
        call    put_reg16               ; name of the 16-bit register

fmt_imm16_value:
        call    dasm_comma              ; ","
        seg     es
        mov     ax,[si]
        inc     si
        inc     si

fmt_print_imm:
        cmp     ax,#0x0a
        jb      fmt_small               ; below 10 one digit is enough
        call    put_word_h              ; hexadecimal
        xchg    ax,bx
        mov     al,#0x1e
        call    dasm_tab
        xchg    ax,bx
        mov     bx,#txt_imm             ; comment with the decimal value
        call    dasm_text
        call    put_dec_s               ; signed decimal
        ret

fmt_small:
        call    put_dec_u               ; unsigned decimal
        ret

fmt_ret_n:
        xchg    ax,bx
        seg     es
        mov     ax,[si]
        inc     si
        inc     si
        call    put_dec_u               ; RET n
        xchg    ax,bx
        add     al,#4                   ; "; FAR" or "; NEAR"
        br      fmt_special_text

;------------------------------------------------------------------------------
; Format 7: relative jump, prints target and distance
;------------------------------------------------------------------------------
fmt_rel:
        mov     cx,#2                   ; length of the instruction
        test    al,#1
        jne     fmt_rel16
        seg     es                      ; 8-bit distance
        mov     al,[si]
        cbw
        inc     si

fmt_rel_print:
        mov     bx,ax
        add     cx,ax
        lea     ax,[bx+si]              ; target = SI + distance
        mov     bx,#txt_a_eq            ; "A ="
        call    dasm_text
        call    put_word_h
        mov     al,#0x1e
        call    dasm_tab                ; decimal distance as comment
        mov     bx,#txt_dollar          ; "; $"
        call    dasm_text
        xchg    ax,cx
        call    put_dec_s               ; signed decimal
        ret

fmt_rel16:
        inc     cx
        seg     es
        mov     ax,[si]
        add     si,#2
        jmp     fmt_rel_print

;------------------------------------------------------------------------------
; Format 11: one r/m operand
;------------------------------------------------------------------------------
fmt_rm:
        or      byte ptr [dasm_size],#0x80
        call    put_rm_size             ; memory or register operand
        ret

;------------------------------------------------------------------------------
; Format 15: shift r/m,1 or r/m,CL
;------------------------------------------------------------------------------
fmt_shift:
        or      byte ptr [dasm_size],#0x80
        call    put_rm_size             ; memory or register operand
        test    al,#2
        mov     bx,#txt_1               ; ",1"
        je      fmt_shift_count
        mov     bx,#txt_cl              ; ",CL"

fmt_shift_count:
        call    dasm_text
        ret

;------------------------------------------------------------------------------
; Format 8: reg,r/m and r/m,reg
;------------------------------------------------------------------------------
fmt_reg_rm:
        cmp     al,#0x0f
        je      fmt_lds_les
        test    al,#1                   ; bit 0: word
        je      fmt_reg_rm_dir
        or      byte ptr [dasm_size],#4

fmt_reg_rm_dir:
        test    al,#2                   ; bit 1: register is the destination
        seg     es
        mov     al,[si]
        jne     fmt_reg_first
        call    put_rm                  ; memory or register operand
        call    dasm_comma              ; ","
        call    put_reg_field           ; name of the register in the reg field
        ret

fmt_reg_first:
        call    put_reg_field           ; name of the register in the reg field
        call    dasm_comma              ; ","
        call    put_rm                  ; memory or register operand
        ret

fmt_lds_les:
        seg     es                      ; LDS, LES: DWORD PTR
        mov     al,[si]
        or      byte ptr [dasm_size],#4
        call    put_reg_field           ; name of the register in the reg field
        add     byte ptr [dasm_size],#0x84
        call    dasm_comma              ; ","
        call    put_rm                  ; memory or register operand
        ret

;------------------------------------------------------------------------------
; Format 10: MOV with a segment register
;------------------------------------------------------------------------------
fmt_mov_sreg:
        or      byte ptr [dasm_size],#4
        seg     es
        mov     dl,[si]
        and     dx,#w_38
        shr     dx,#1
        shr     dx,#1
        shr     dx,#1
        test    al,#1                   ; bit 0: r/m is the destination
        mov     ax,dx
        je      fmt_load_sreg
        call    put_rm                  ; memory or register operand
        call    dasm_comma              ; ","
        call    put_sreg                ; name of the segment register
        ret

fmt_load_sreg:
        call    put_sreg                ; name of the segment register
        call    dasm_comma              ; ","
        call    put_rm                  ; memory or register operand
        or      byte ptr [dasm_flags],#0x10  ; load of a segment register: no trap behind it
        ret

;------------------------------------------------------------------------------
; Format 13: string instructions
;------------------------------------------------------------------------------
fmt_string:
        clc
        rcr     al,#1                   ; bit 0: word
        jnb     fmt_string_size
        or      byte ptr [dasm_size],#4

fmt_string_size:
        cmp     al,#1                   ; 1: MOVS, 0: LODS, 2: CMPS, 3 ff.: SCAS, STOS
        jne     fmt_string_si
        mov     bx,#txt_es_di           ; "ES:[DI],"
        call    dasm_text

fmt_string_si:
        cmp     al,#1
        ja      fmt_string_di
        call    put_override            ; segment override, if there was one
        call    put_ptr_always          ; BYTE PTR, WORD PTR ...
        mov     bx,#txt_si              ; "[SI]"
        call    dasm_text
        ret

fmt_string_di:
        mov     bx,#txt_si_es           ; "[SI],"
        cmp     al,#2
        je      fmt_string_cmps
        mov     bx,#txt_es              ; "ES:"

fmt_string_cmps:
        call    put_override            ; segment override, if there was one
        call    dasm_text
        call    put_ptr_always          ; BYTE PTR, WORD PTR ...
        mov     bx,#txt_di              ; "[DI]"
        call    dasm_text
        ret

;------------------------------------------------------------------------------
; Format 14: MOV AL/AX with direct address
;------------------------------------------------------------------------------
fmt_direct:
        test    al,#1
        je      fmt_direct_dir
        or      byte ptr [dasm_size],#4

fmt_direct_dir:
        test    al,#2
        jne     fmt_direct_load
        call    put_direct              ; direct address
        call    dasm_comma              ; ","
        mov     al,#0
        call    put_reg                 ; name of the register
        ret

fmt_direct_load:
        mov     al,#0
        call    put_reg                 ; name of the register
        call    dasm_comma              ; ","
        call    put_direct              ; direct address
        ret

;------------------------------------------------------------------------------
; Print BYTE PTR, WORD PTR ... if bit 7 of dasm_size is set
;------------------------------------------------------------------------------
put_ptr:
        test    byte ptr [dasm_size],#0x80
        je      put_ptr_exit

put_ptr_always:
        push    bx
        mov     bl,[dasm_size]
        and     bx,#w_1c
        cmp     bx,#0x14                ; 14H: no size
        je      put_ptr_skip
        shr     bx,#1
        seg     cs
        mov     bx,[bx+size_names]
        call    dasm_text
        mov     bx,#txt_ptr             ; "PTR"
        call    dasm_text

put_ptr_skip:
        pop     bx

put_ptr_exit:
        ret

;------------------------------------------------------------------------------
; Print a segment override
;------------------------------------------------------------------------------
put_override:
        push    ax
        mov     al,[dasm_size]
        test    al,#0x20
        je      put_override_end
        call    put_sreg                ; name of the segment register
        mov     al,#0x3a                ; ':'
        call    dasm_char

put_override_end:
        pop     ax
        ret

;------------------------------------------------------------------------------
; Print mnemonic BL (prefix), 6 characters without tabulator
;------------------------------------------------------------------------------
put_prefix:
        push    ax
        push    bx
        dec     bl
        mov     bh,#0
        shl     bx,#1
        mov     ax,bx                   ; index * 6
        shl     bx,#1
        add     bx,ax

put_prefix_loop:
        seg     cs
        mov     al,[bx+mnemonics]
        call    dasm_char
        inc     bx
        cmp     al,#0x20
        jne     put_prefix_loop
        pop     bx
        pop     ax
        ret

;------------------------------------------------------------------------------
; Print mnemonic BL and go to the column of the operands
;------------------------------------------------------------------------------
put_mnemonic:
        push    ax
        push    bx
        push    cx
        dec     bl
        mov     bh,#0
        shl     bx,#1
        mov     cx,bx
        shl     bx,#1
        add     bx,cx
        mov     cx,#6

put_mnem_loop:
        seg     cs
        mov     al,[bx+mnemonics]
        call    dasm_char
        inc     bx
        cmp     al,#0x20
        loopne  put_mnem_loop
        mov     al,#9                   ; column 9
        call    dasm_tab
        pop     cx
        pop     bx
        pop     ax
        ret

;------------------------------------------------------------------------------
; Print a direct address with override and size
;------------------------------------------------------------------------------
put_direct:
        push    ax
        call    put_override            ; segment override, if there was one
        call    put_ptr_always          ; BYTE PTR, WORD PTR ...
        seg     es
        mov     ax,[si]
        add     si,#2
        call    put_word_h
        pop     ax
        ret

;------------------------------------------------------------------------------
; Print the r/m operand; AL bit 0 = word
;------------------------------------------------------------------------------
put_rm_size:
        test    al,#1
        je      put_rm
        or      byte ptr [dasm_size],#4

put_rm:
        push    ax
        seg     es
        mov     al,[si]
        inc     si
        and     al,#0xc7                ; mod and r/m
        cmp     al,#6                   ; mod 0, r/m 6: direct address
        jne     put_rm_reg
        call    put_direct              ; direct address
        pop     ax
        ret

put_rm_reg:
        call    put_override            ; segment override, if there was one
        cmp     al,#0xc0                ; mod 3: register
        jb      put_rm_mem
        call    put_reg                 ; name of the register
        pop     ax
        ret

put_rm_mem:
        call    put_ptr                 ; BYTE PTR, WORD PTR ...
        push    bx
        mov     ah,al
        and     al,#7                   ; index = r/m * 6
        mov     bl,al
        shl     bl,#1
        add     bl,al
        mov     bh,#0
        shl     bl,#1
        mov     al,#0x5b                ; '['
        call    dasm_char
        add     bx,#ea_names            ; "BX+SI"
        call    dasm_text
        test    ah,#0xc0                ; mod 0: no displacement
        je      put_rm_end
        test    ah,#0x40
        je      put_disp16
        seg     es                      ; mod 1: 8-bit displacement with sign
        mov     al,[si]
        inc     si
        xchg    ah,al
        cmp     ah,#0x7f
        ja      put_disp_minus
        mov     al,#0x2b
        jmp     put_disp8
        nop                             ; padding: the assembler had reserved a long jump

put_disp_minus:
        mov     al,#0x2d
        neg     ah

put_disp8:
        call    dasm_char
        xchg    ah,al
        call    put_byte_h
        jmp     put_rm_end

put_disp16:
        seg     es
        mov     ax,[si]
        inc     si
        inc     si
        xchg    ax,bx
        mov     al,#0x2b                ; '+'
        call    dasm_char
        xchg    ax,bx
        call    put_word_h

put_rm_end:
        mov     al,#0x5d                ; ']'
        call    dasm_char
        pop     bx
        pop     ax
        ret

;------------------------------------------------------------------------------
; Print 16-bit register AL
;------------------------------------------------------------------------------
put_reg16:
        or      byte ptr [dasm_size],#4

;------------------------------------------------------------------------------
; Print register AL (bits 0-2), size from dasm_size
;------------------------------------------------------------------------------
put_reg:
        push    ax

put_reg_1:
        push    bx
        and     al,#7
        mov     bx,#reg16_names         ; "AXCXDXBXSPBPSIDI"
        test    byte ptr [dasm_size],#4
        jne     put_two_chars
        mov     bx,#reg8_names          ; "ALCLDLBLAHCHDHBH"
        jmp     put_two_chars

;------------------------------------------------------------------------------
; Print the register of the reg field (bits 3-5 of AL)
;------------------------------------------------------------------------------
put_reg_field:
        push    ax
        shr     ax,#1
        shr     ax,#1
        shr     ax,#1
        jmp     put_reg_1

;------------------------------------------------------------------------------
; Print segment register AL
;------------------------------------------------------------------------------
put_sreg:
        push    ax
        push    bx
        and     al,#3
        mov     bx,#sreg_names          ; "ESCSSSDS"

put_two_chars:
        shl     al,#1
        cbw
        add     bx,ax
        seg     cs
        mov     ax,[bx]
        call    dasm_char
        mov     al,ah
        call    dasm_char
        pop     bx
        pop     ax
        ret

;------------------------------------------------------------------------------
; Print AX as hexadecimal number with "H", with a leading 0 if it starts with
; a letter
;------------------------------------------------------------------------------
put_word_h:
        push    ax
        cmp     ax,#0xa000
        jb      put_word_digits
        mov     al,#0x30                ; '0'
        call    dasm_char
        pop     ax
        push    ax

put_word_digits:
        call    dasm_hex16
        mov     al,#0x48                ; 'H'
        call    dasm_char
        pop     ax
        ret

;------------------------------------------------------------------------------
; Print AL as hexadecimal number with "H"
;------------------------------------------------------------------------------
put_byte_h:
        push    ax
        cmp     al,#0xa0
        jb      put_byte_digits
        mov     al,#0x30                ; '0'
        call    dasm_char
        pop     ax
        push    ax

put_byte_digits:
        call    dasm_hex8
        mov     al,#0x48                ; 'H'
        call    dasm_char
        pop     ax
        ret

powers_of_10:
        .word   0x0000                  ; the 0 in front and behind mark the ends
        .word   0x2710
        .word   0x03e8
        .word   0x0064
        .word   0x000a
        .word   0x0001
        .word   0x0000

;------------------------------------------------------------------------------
; Print AX as decimal number
;------------------------------------------------------------------------------
put_dec_u:
        push    ax
        push    cx
        xchg    ax,cx
        jmp     put_dec_start

;------------------------------------------------------------------------------
; Print AX as decimal number with sign
;------------------------------------------------------------------------------
put_dec_s:
        push    ax
        push    cx
        xchg    ax,cx
        or      cx,cx
        mov     al,#0x2b
        jns     put_dec_sign
        mov     al,#0x2d
        neg     cx

put_dec_sign:
        call    dasm_char

put_dec_start:
        push    di
        mov     di,#powers_of_10
        mov     al,#0x30
        jcxz    put_dec_char

put_dec_skip:
        inc     di                      ; skip leading zeros
        inc     di
        seg     cs
        cmp     cx,[di]
        jb      put_dec_skip

put_dec_next_digit:
        mov     al,#0x30

put_dec_count:
        inc     ax                      ; count how often the power of 10 fits in
        seg     cs
        sub     cx,[di]
        ja      put_dec_count
        je      put_dec_exact
        seg     cs                      ; once too often
        add     cx,[di]
        dec     ax

put_dec_exact:
        inc     di
        inc     di

put_dec_char:
        call    dasm_char
        seg     cs
        cmp     word ptr [di],#0
        jne     put_dec_next_digit
        pop     di
        pop     cx
        pop     ax
        ret

;------------------------------------------------------------------------------
; Print AX with 4 hexadecimal digits
;------------------------------------------------------------------------------
dasm_hex16:
        xchg    ah,al
        call    dasm_hex8
        xchg    ah,al

;------------------------------------------------------------------------------
; Print AL with 2 hexadecimal digits
;------------------------------------------------------------------------------
dasm_hex8:
        push    ax
        mov     ah,al
        shr     al,#1
        shr     al,#1
        shr     al,#1
        shr     al,#1
        call    dasm_hex4
        xchg    ah,al
        call    dasm_hex4
        pop     ax
        ret

;------------------------------------------------------------------------------
; Print one hexadecimal digit
;------------------------------------------------------------------------------
dasm_hex4:
        and     al,#0x0f
        cmp     al,#0x0a
        jb      dasm_hex4_digit
        add     al,#7

dasm_hex4_digit:
        add     al,#0x30
        call    dasm_char
        ret

;------------------------------------------------------------------------------
; Copy the text CS:BX into dasm_buf
;------------------------------------------------------------------------------
dasm_text:
        push    ax

dasm_text_loop:
        seg     cs
        mov     al,[bx]
        or      al,al
        je      dasm_text_end
        call    dasm_char
        inc     bx
        jmp     dasm_text_loop

dasm_text_end:
        pop     ax
        ret

;------------------------------------------------------------------------------
; Print a comma
;------------------------------------------------------------------------------
dasm_comma:
        push    ax
        mov     al,#0x2c                ; ','
        call    dasm_char
        pop     ax
        ret

;------------------------------------------------------------------------------
; Print blanks up to column AL, at least one
;------------------------------------------------------------------------------
dasm_tab:
        push    ax
        push    cx
        dec     ax
        and     ax,#0x3f
        xchg    ax,cx
        mov     al,#0x20
        sub     cl,[dasm_len]
        jna     dasm_tab_one

dasm_tab_loop:
        call    dasm_char
        loop    dasm_tab_loop

dasm_tab_exit:
        pop     cx
        pop     ax
        ret

dasm_tab_one:
        call    dasm_char
        jmp     dasm_tab_exit

;------------------------------------------------------------------------------
; Print AL: below 10 decimal, else hexadecimal with the decimal value as
; comment
;------------------------------------------------------------------------------
put_imm8:
        mov     ah,#0
        cmp     al,#0x0a
        jb      put_imm8_small
        call    put_byte_h
        xchg    ax,bx
        mov     al,#0x1e
        call    dasm_tab
        xchg    ax,bx
        mov     bx,#txt_imm             ; "; IMM ="
        call    dasm_text
        call    put_dec_s               ; signed decimal
        ret

put_imm8_small:
        call    put_dec_u               ; unsigned decimal
        ret

;------------------------------------------------------------------------------
; Append the character AL to dasm_buf
;------------------------------------------------------------------------------
dasm_char:
        push    bx
        mov     bl,[dasm_len]
        mov     bh,#0
        mov     [bx+dasm_buf],al
        inc     byte ptr [dasm_len]
        pop     bx
        ret
        .byte   0xff,0xff,0xff,0xff,0xff,0xff  ; fill up to the next paragraph

;------------------------------------------------------------------------------
; Service dispatcher: far access to subroutines of the monitor
; BP = number of the routine (index in service_table), other registers as
; described at the routine; DS is set to the monitor data segment. The number
; is not checked.
;------------------------------------------------------------------------------
svc_dispatch:
        push    ds
        seg     cs
        mov     ds,[mon_dseg]
        shl     bp,#1
        seg     cs
        call    word ptr [bp+0x28de]
        pop     ds
        retf

svc_write_word:
        call    write_word              ; 15: write and verify a word
        jne     svc_write_error
        ret

svc_write_byte:
        call    write_verify            ; 16: write and verify a byte
        jne     svc_write_error
        ret

svc_write_error:
        br      err_write

service_table:
        .word   get_range               ; 0: read an address range
        .word   get_address             ; 1: read an address
        .word   get_expr                ; 2: read an expression
        .word   put_hex16               ; 3: print AX hexadecimal
        .word   new_line                ; 4: new line
        .word   put_address             ; 5: print ES:BX
        .word   put_hex8                ; 6: print AL hexadecimal
        .word   put_dec                 ; 7: print AX decimal
        .word   show_instr              ; 8: disassemble one instruction
        .word   read_answer             ; 9: read an answer
        .word   restore_line            ; 10: restore the read position
        .word   cur_char                ; 11: current character
        .word   next_char               ; 12: next character
        .word   skip_blanks             ; 13: skip blanks
        .word   at_end                  ; 14: end of the command?
        .word   svc_write_word
        .word   svc_write_byte
        .word   err_syntax              ; 17: message "Syntax Error"
        .word   put_char                ; 18: print a character
        .byte   0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff  ; fill up to the next paragraph

txt_st_paren:
        .asciz  "ST("

txt_st:
        .asciz  "ST"

;------------------------------------------------------------------------------
; Names of the coprocessor instructions (without the leading F)
;------------------------------------------------------------------------------
npx_arith:
        .ascii  "ADD "                  ; arithmetic instructions, index: reg field 1
        .ascii  "MUL "                  ; 2
        .ascii  "COM "                  ; 3
        .ascii  "COMP"                  ; 4
        .ascii  "SUB "                  ; 5
        .ascii  "SUBR"                  ; 6
        .ascii  "DIV "                  ; 7
        .ascii  "DIVR"                  ; 8

npx_mem_1:
        .byte   0xc0                    ; memory operand, odd opcode: reg field + C0H and name
        .ascii  "LD  "
        .byte   0xd0
        .ascii  "ST  "
        .byte   0xd8
        .ascii  "STP "
        .byte   0                       ; end of the table

npx_mem_2:
        .byte   0xe8,0x07               ; bits of opcode and reg field, name, size code
        .ascii  "ILD  "
        .byte   0x0c
        .byte   0xe8,0x03
        .ascii  "LD   "
        .byte   0x10
        .byte   0xe0,0x07
        .ascii  "BLD  "
        .byte   0x10
        .byte   0xf8,0x07
        .ascii  "ISTP "
        .byte   0x0c
        .byte   0xf8,0x03
        .ascii  "STP  "
        .byte   0x10
        .byte   0xf0,0x07
        .ascii  "BSTP "
        .byte   0x10
        .byte   0xe8,0x01
        .ascii  "LDCW "
        .byte   0x04
        .byte   0xe0,0x01
        .ascii  "LDENV"
        .byte   0x14
        .byte   0xe0,0x05
        .ascii  "RSTOR"
        .byte   0x14

npx_mem_nowait:
        .byte   0xf8,1                  ; the same, also possible without WAIT
        .ascii  "STCW "
        .byte   4,0xf8,5
        .ascii  "STSW "
        .byte   4,0xf0,1
        .ascii  "STENV"
        .byte   0x14,0xf0,5
        .ascii  "SAVE "
        .byte   0x14
        .byte   0,0                     ; end of the table

npx_no_operand:
        .ascii  "CHS   "                ; D9 E0 to D9 FF 1
        .ascii  "ABS   "                ; 2
        .ascii  "??    "                ; 3
        .ascii  "??    "                ; 4
        .ascii  "TST   "                ; 5
        .ascii  "XAM   "                ; 6
        .ascii  "??    "                ; 7
        .ascii  "??    "                ; 8
        .ascii  "LD1   "                ; 9
        .ascii  "LDL2T "                ; 10
        .ascii  "LDL2E "                ; 11
        .ascii  "LDPI  "                ; 12
        .ascii  "LDLG2 "                ; 13
        .ascii  "LDLN2 "                ; 14
        .ascii  "LDZ   "                ; 15
        .ascii  "??    "                ; 16
        .ascii  "2XM1  "                ; 17
        .ascii  "YL2X  "                ; 18
        .ascii  "PTAN  "                ; 19
        .ascii  "PATAN "                ; 20
        .ascii  "XTRACT"                ; 21
        .ascii  "??    "                ; 22
        .ascii  "DECSTP"                ; 23
        .ascii  "INCSTP"                ; 24
        .ascii  "PREM  "                ; 25
        .ascii  "YL2XP1"                ; 26
        .ascii  "SQRT  "                ; 27
        .ascii  "??    "                ; 28
        .ascii  "RNDINT"                ; 29
        .ascii  "SCALE "                ; 30
        .ascii  "??    "                ; 31
        .ascii  "??    "                ; 32

npx_reg:
        .byte   0x00,0x01               ; operand ST(i): code and name
        .ascii  "LD  "
        .byte   0x08,0x01
        .ascii  "XCH "
        .byte   0x00,0x05
        .ascii  "FREE"
        .byte   0x10,0x05
        .ascii  "ST  "
        .byte   0x18,0x05
        .ascii  "STP "
        .byte   0,0                     ; end of the table

npx_control:
        .byte   0x20,0x03               ; control instructions: code and name
        .ascii  "ENI "
        .byte   0x21,0x03
        .ascii  "DISI"
        .byte   0x22,0x03
        .ascii  "CLEX"
        .byte   0x23,0x03
        .ascii  "INIT"
        .byte   0x10,0x01
        .ascii  "NOP "
        .byte   0,0                     ; end of the table

npx_sizes:
        .byte   8,8,0x0c,4              ; size codes: short real, 32-bit integer, long real, 16-bit integer

;------------------------------------------------------------------------------
; Coprocessor instruction without WAIT behind a NOP? CF = 1: yes, it was
; printed
;------------------------------------------------------------------------------
dasm_nowait:
        test    byte ptr [npx_flags],#1 ; coprocessor present?
        je      nowait_none
        seg     es
        mov     al,[si]
        and     al,#0xf8                ; ESC
        cmp     al,#0xd8
        jne     nowait_none
        seg     es
        mov     ax,[si]
        sub     al,#0xd8
        xchg    ah,al
        sub     al,#0xc0
        jnb     nowait_control
        and     ax,#0x0738
        mov     di,#npx_mem_nowait-8    ; one entry before npx_mem_nowait
        or      al,#0xc0

nowait_mem_loop:
        add     di,#8
        seg     cs
        mov     cx,[di]
        jcxz    nowait_none
        cmp     ax,cx
        jne     nowait_mem_loop
        or      byte ptr [dasm_flags],#4  ; "N" in the name
        inc     si
        jmp     npx_mem_rest
        nop                             ; padding: the assembler had reserved a long jump

nowait_control:
        mov     di,#npx_control-6       ; one entry before npx_control

nowait_ctl_loop:
        add     di,#6
        seg     cs
        mov     cx,[di]
        jcxz    nowait_none
        cmp     ax,cx
        jne     nowait_ctl_loop
        or      byte ptr [dasm_flags],#4
        inc     si
        br      npx_ctl_search

nowait_none:
        clc
        ret

;------------------------------------------------------------------------------
; Decode a coprocessor instruction
; AL = opcode, ES:SI = second byte. CF = 1: printed, CF = 0: unknown, SI
; unchanged.
;------------------------------------------------------------------------------
dasm_npx_instr:
        and     al,#7
        seg     es
        mov     ah,[si]                 ; second byte
        xchg    ah,al
        sub     al,#0xc0
        jnb     npx_register            ; mod 3: register form
        and     al,#0x38
        test    ah,#1                   ; even opcode: arithmetic with memory operand
        jne     npx_mem_odd
        mov     di,ax
        shr     di,#1
        and     di,#w_1c
        add     di,#npx_arith           ; "ADD MUL COM COMPSUB SUBRDIV DIVR"

npx_print_mem:
        mov     cx,#4
        mov     bl,ah
        and     bx,#w_6                 ; bits 1-2 of the opcode: number format
        shr     bx,#1
        seg     cs
        mov     al,[bx+npx_sizes]
        test    ah,#2
        je      npx_print_size
        or      al,#0x40

npx_print_size:
        or      al,#0x80
        or      [dasm_size],al
        and     al,#0x1c                ; no size name for control words etc.
        cmp     al,#0x14
        jne     npx_print_name
        and     byte ptr [dasm_size],#0x63

npx_print_name:
        call    npx_put_full
        call    put_rm                  ; memory or register operand
        stc
        ret

npx_mem_odd:
        mov     di,#npx_mem_1           ; "LD  ST  STP"
        mov     ch,#0
        or      al,#0xc0

npx_mem_1_loop:
        seg     cs
        mov     cl,[di]
        inc     di
        jcxz    npx_mem_rest
        cmp     al,cl
        je      npx_print_mem
        add     di,#4
        jmp     npx_mem_1_loop

npx_mem_rest:
        mov     di,#npx_mem_2-8         ; one entry before npx_mem_2

npx_mem_2_loop:
        add     di,#8
        seg     cs
        mov     cx,[di]
        jcxz    npx_unknown
        cmp     ax,cx
        jne     npx_mem_2_loop
        seg     cs
        mov     al,[di+7]
        add     di,#2
        mov     cx,#5
        jmp     npx_print_size

npx_unknown:
        dec     si
        clc
        ret

npx_register:
        inc     si
        test    ah,#1
        jne     npx_reg_odd
        test    al,#0x20                ; opcode DC/DE: SUB and SUBR, DIV and DIVR are exchanged
        je      npx_reg_arith
        xor     al,#8

npx_reg_arith:
        mov     di,ax
        and     di,#w_38
        shr     di,#1
        mov     cx,#4
        and     ax,#0x0707
        add     di,#npx_arith           ; "ADD MUL COM COMPSUB SUBRDIV DIVR"
        cmp     di,#npx_arith+8         ; COM and COMP have only one operand
        jb      npx_reg_two
        cmp     di,#npx_arith+16
        jb      npx_one_operand

npx_reg_two:
        cmp     ax,#0x0601              ; DE D9: FCOMPP
        jne     npx_two_operands
        call    npx_put_full
        stc
        ret

npx_not_reg:
        pop     ax

npx_ctl_search:
        mov     di,#npx_control-6

npx_ctl_loop:
        add     di,#6
        seg     cs
        mov     cx,[di]
        jcxz    npx_unknown
        cmp     ax,cx
        jne     npx_ctl_loop
        add     di,#2
        mov     cx,#4
        call    npx_put_full
        stc
        ret

npx_reg_odd:
        cmp     ax,#0x0120              ; D9 E0 to D9 FF
        jb      npx_reg_search
        cmp     ah,#1
        ja      npx_reg_search
        and     ax,#0x1f                ; index * 6
        mov     di,ax
        shl     di,#1
        add     di,ax
        shl     di,#1
        add     di,#npx_no_operand      ; "CHS   ABS   ??    ??    TST   XAM   ??    ??..."
        seg     cs
        cmp     byte ptr [di],#0x3f     ; "??"
        je      npx_unknown
        mov     cx,#6
        call    npx_put_full
        stc
        ret

npx_reg_search:
        push    ax
        and     al,#0xf8
        mov     di,#npx_reg-6           ; one entry before npx_reg

npx_reg_loop:
        add     di,#6
        seg     cs
        mov     cx,[di]
        jcxz    npx_not_reg
        cmp     ax,cx
        jne     npx_reg_loop
        pop     ax
        add     di,#2
        mov     cx,#4
        call    npx_put_full
        call    npx_put_st              ; operand ST(i)
        stc
        ret

npx_one_operand:
        call    npx_put_name
        cmp     al,#1
        jne     npx_last_st
        stc
        ret

npx_two_operands:
        call    npx_put_name
        test    ah,#4                   ; opcode bit 2: ST(i) is the destination
        mov     ah,#0
        jne     npx_st_order
        xchg    ah,al

npx_st_order:
        call    npx_put_st
        mov     al,#0x2c                ; ','
        call    dasm_char
        mov     al,ah

npx_last_st:
        call    npx_put_st
        stc
        ret

;------------------------------------------------------------------------------
; Print "F", the name at CS:DI and "P" if bit 1 of AH is set
;------------------------------------------------------------------------------
npx_put_name:
        push    ax
        mov     al,#0x46                ; 'F'
        call    dasm_char

npx_name_loop:
        seg     cs
        mov     al,[di]
        cmp     al,#0x20
        je      npx_name_pop
        call    dasm_char
        inc     di
        loop    npx_name_loop

npx_name_pop:
        test    ah,#2
        je      npx_name_fill
        mov     al,#0x50                ; 'P'
        call    dasm_char
        dec     cx

npx_name_fill:
        add     cx,#3
        mov     al,#0x20                ; blank

npx_name_blank:
        call    dasm_char
        loop    npx_name_blank
        pop     ax
        ret

;------------------------------------------------------------------------------
; Print "F" + "I" or "N" + name (CX characters) and blanks up to column 9
;------------------------------------------------------------------------------
npx_put_full:
        push    ax
        push    dx
        mov     dx,cx
        mov     al,#0x46                ; 'F'
        call    dasm_char
        inc     dx
        test    byte ptr [dasm_size],#0x40
        je      npx_full_n
        mov     al,#0x49                ; 'I'
        call    dasm_char
        inc     dx

npx_full_n:
        test    byte ptr [dasm_flags],#4
        je      npx_full_loop
        mov     al,#0x4e                ; 'N'
        call    dasm_char
        inc     dx

npx_full_loop:
        seg     cs
        mov     al,[di]
        call    dasm_char
        inc     di
        loop    npx_full_loop
        mov     cx,#8
        sub     cx,dx
        mov     al,#0x20                ; blank

npx_full_blank:
        call    dasm_char
        loop    npx_full_blank
        pop     dx
        pop     ax
        ret

;------------------------------------------------------------------------------
; Print ST or ST(i), i = AL
;------------------------------------------------------------------------------
npx_put_st:
        push    bx
        and     al,#7
        je      npx_put_st0
        mov     bx,#txt_st_paren        ; "ST("
        call    dasm_text
        add     al,#0x30
        call    dasm_char
        mov     al,#0x29                ; ')'
        call    dasm_char
        pop     bx
        ret

npx_put_st0:
        mov     bx,#txt_st              ; "ST"
        call    dasm_text
        pop     bx
        ret
        .byte   0xff,0xff,0xff,0xff,0xff,0xff,0xff  ; fill up to the next paragraph
