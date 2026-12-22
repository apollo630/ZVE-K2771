;==============================================================================
; vectors.s - entry points at the end of the ROM and reset vector
;
; A7100 monitor/ACT ROM V1.1 (ZVE K2771.10), offset 0x5617 of segment F800
;==============================================================================

;------------------------------------------------------------------------------
; The ROM is empty up to the entry points
;------------------------------------------------------------------------------
        fill4096
        fill4096
        fill256
        fill256
        fill256
        fill256
        fill256
        fill256
        fill256
        fill256
        fill256
        fill16
        fill16
        fill16
        fill16
        fill16
        fill16
        fill16
        fill16
        fill16
        .byte   0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff

rom_mark_1:
        .byte   0xaa,0x55               ; marker

;------------------------------------------------------------------------------
; Entry points with fixed addresses for user programs (far CALL FFFB:0008 ff.
; or F800:7FB8 ff.)
;------------------------------------------------------------------------------
ent_csts:
        jmpf    svc_csts,ROMSEG         ; console status
        .byte   0xff,0xff,0xff          ; fill up to the next paragraph

ent_uservec:
        jmpf    svc_uservec,ROMSEG      ; set the address of command U, V or W
        .byte   0xff,0xff,0xff          ; fill up to the next paragraph

ent_service:
        jmpf    svc_dispatch,ROMSEG     ; service dispatcher, function number in BP
        .byte   0xff                    ; fill up to the next paragraph

rom_mark_2:
        .byte   0x55,0xaa               ; marker

ent_co:
        jmpf    svc_co,ROMSEG           ; character output, character on the stack
        .byte   0xff,0xcc,0xcc

ent_ci:
        jmpf    svc_ci,ROMSEG           ; character input, result in AL
        .byte   0xff,0xff,0xff          ; fill up to the next paragraph

ent_isis:
        jmpf    svc_isis,ROMSEG         ; request to the host system (DCH)
        .byte   0xff,0xff,0xff          ; fill up to the next paragraph

ent_load:
        jmpf    svc_load,ROMSEG         ; load a program from the host
        .byte   0xff,0xff,0xff          ; fill up to the next paragraph

;------------------------------------------------------------------------------
; Reset address FFFF0 of the 8086
;------------------------------------------------------------------------------
reset_vector:
        jmpf    act_reset,ROMSEG
        .byte   0xff,0xff,0xff

rom_ident:
        .byte   0xf0,0xf0,0x33,0x33,0xff,0xff  ; meaning unknown, not referenced

rom_sum:
        .byte   0x75,0x5b               ; check sum tested by ACT: sums of all bytes at even and at odd addresses
