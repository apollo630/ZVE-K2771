;==============================================================================
; v30ide.s - main file: ROM of the A7100_V30IDE, monitor V1.5 with new self test (ACT), disk drivers and boot routines
;
; Board: ZVE K2771.10 with NEC V30 and the V30IDE board (clock switch, IDE interface), or without this board and with NEC V30
;        or Intel 8086. All code uses only instructions of the 8086
; ROM:   32 KByte, F8000 to FFFFF, one code segment F800
;
; The monitor is the one of the original ROM. Its files are included from original/roms/ROM_A7100/src and are at the
; same addresses as there, 0000 to 2CCF. Three parts are changed (see below), so rom_image.py sets its version to V1.5.
; Everything else is new, see README.md.
;==============================================================================

        .text
        .org    0

        include config.s
        include ../../../original/roms/ROM_A7100/src/equ.s
        include vars.s
        include macros.s

;------------------------------------------------------------------------------
; 0000-2CCF: monitor V1.5. Changed parts: command list (Q and OFF, in mon_cmds.s), 0780-08BF boot command, 1952-196F delay
;------------------------------------------------------------------------------
        include ../../../original/roms/ROM_A7100/src/mon_cmd.s
        include ../../../original/roms/ROM_A7100/src/mon_regs.s
        include mon_boot.s
        include ../../../original/roms/ROM_A7100/src/mon_conf.s
        include ../../../original/roms/ROM_A7100/src/mon_parse.s
        include ../../../original/roms/ROM_A7100/src/mon_comm.s
        include ../../../original/roms/ROM_A7100/src/mon_init.s
        include mon_delay.s
        include ../../../original/roms/ROM_A7100/src/mon_io.s
        include ../../../original/roms/ROM_A7100/src/mon_dasm.s

;------------------------------------------------------------------------------
; 2CD0-5288: self test
;------------------------------------------------------------------------------
        include title.s
        include mon_cmds.s
        include start.s
        include fatal.s
        include time.s
        include clock.s
        include power.s
        include out.s
        include keyb.s
        include ram.s
        include screen.s
        include act.s
        include pic.s
        include general.s
        include storage.s
        include ide.s

;------------------------------------------------------------------------------
; 5289-7FB7: disk drivers and boot routines. The entry points of the KES driver are at the addresses of the original
; ROM, because floppies could contain them
;------------------------------------------------------------------------------
        include kes.s
        include boot.s
        include loader.s

;------------------------------------------------------------------------------
; 7FB8-7FFF: entry points, start after RESET, check word
;------------------------------------------------------------------------------
        include vectors.s
