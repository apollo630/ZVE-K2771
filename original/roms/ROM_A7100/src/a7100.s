;==============================================================================
; a7100.s - main file: ROM of the A7100, monitor V1.1 with self test (ACT)
;
; Board: ZVE K2771.10 (CPU card with K1810WM86 = 8086)
; ROM:   32 KByte, F8000 to FFFFF, all code in segment F800 except the KES
;        driver in segment FD0D
;
; These sources were made by disassembling the ROM. All names and comments are
; new, the original ASM86/PLM86 sources are not known. "make" builds the ROM
; image and compares it with the original, see README.md.
;==============================================================================

        .text
        .org    0

; Fill bytes FF (erased EPROM) for the unused area
        macro   fill16
        .word   0xffff,0xffff,0xffff,0xffff,0xffff,0xffff,0xffff,0xffff
        mend
        macro   fill256
        fill16
        fill16
        fill16
        fill16
        fill16
        fill16
        fill16
        fill16
        fill16
        fill16
        fill16
        fill16
        fill16
        fill16
        fill16
        fill16
        mend
        macro   fill4096
        fill256
        fill256
        fill256
        fill256
        fill256
        fill256
        fill256
        fill256
        fill256
        fill256
        fill256
        fill256
        fill256
        fill256
        fill256
        fill256
        mend
        include equ.s
        include mon_cmd.s
        include mon_regs.s
        include mon_boot.s
        include mon_conf.s
        include mon_parse.s
        include mon_comm.s
        include mon_init.s
        include mon_delay.s
        include mon_io.s
        include mon_dasm.s
        include mon_dev.s
        include act_main.s
        include act_init.s
        include act_abs.s
        include act_pic.s
        include act_rom.s
        include act_ram.s
        include act_par.s
        include act_gen.s
        include act_dev.s
        include kes.s
        include vectors.s
        include wide.s
