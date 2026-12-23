;==============================================================================
; vectors.s - entry points at the end of the ROM, start after RESET, check word
;
; The same addresses as in the original ROM.
;==============================================================================

rom_free_end:                           ; end of the code, the rest up to 7FB5 is 0
        .org    0x7fb6

rom_mark_1:
        .byte   0xaa,0x55               ; marker of the original ROM

;------------------------------------------------------------------------------
; Entry points for user programs (far CALL FFFB:0008 ff. or F800:7FB8 ff.)
;------------------------------------------------------------------------------
        .org    0x7fb8
ent_csts:
        jmpf    svc_csts,ROMSEG         ; console status

        .org    0x7fc0
ent_uservec:
        jmpf    svc_uservec,ROMSEG      ; set the address of command U, V or W

        .org    0x7fc8
ent_service:
        jmpf    svc_dispatch,ROMSEG     ; service dispatcher, function number in BP

        .org    0x7fce
rom_mark_2:
        .byte   0x55,0xaa               ; marker of the original ROM

        .org    0x7fd0
ent_co:
        jmpf    svc_co,ROMSEG           ; character output, character on the stack

        .org    0x7fd8
ent_ci:
        jmpf    svc_ci,ROMSEG           ; character input, result in AL

        .org    0x7fe0
ent_isis:
        jmpf    svc_isis,ROMSEG         ; request to the host system (DCH)

        .org    0x7fe8
ent_load:
        jmpf    svc_load,ROMSEG         ; load a program from the host

;------------------------------------------------------------------------------
; Address FFFF0: start after RESET
;------------------------------------------------------------------------------
        .org    0x7ff0
reset_vector:
        jmpf    act_reset,ROMSEG

        .org    0x7ffc
rom_fix_high:
        .word   0                       ; for the sums of the EPROMs 261 and 259, set by rom_image.py

rom_sum:
        .word   0                       ; check word, set by rom_image.py
