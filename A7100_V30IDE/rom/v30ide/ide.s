;==============================================================================
; ide.s - IDE interface of the V30IDE board: test, device names, reading of sectors
;
; Two devices, polling (the interrupt of the devices is switched off), sector numbers with LBA.
;==============================================================================
IDE_MISSING = 500               ; ms: if the status stays FF for this time, nobody drives the data lines

;------------------------------------------------------------------------------
; Test IDE. Dots: 1 the interface answers in time, 2 the devices are ready after a reset
; Out: [ide_state]: bits 0 and 1 = device 0, 1 present
;------------------------------------------------------------------------------
test_ide:
        mov     byte ptr [ide_state],#0
        call    ide_present
        pushf
        call    act_dot
        popf
        jb      test_ide_end
        call    ide_reset
        call    act_dot

test_ide_end:
        ret

;------------------------------------------------------------------------------
; Is the interface there? CF = 1: no, the ZVE had to end the access after 10 ms
;------------------------------------------------------------------------------
ide_present:
        call    general_start
        mov     dx,#IDE_CONTROL
        in      al,dx
        call    general_stop            ; CF = 0: 7 to 15 ms
        cmc
        ret

;------------------------------------------------------------------------------
; Reset both devices and look which ones are present: [ide_state]. CF = 1: one is still busy after T_IDE_RESET
;------------------------------------------------------------------------------
ide_reset:
        mov     byte ptr [ide_state],#0
        mov     dx,#IDE_CONTROL
        mov     al,#6                   ; reset on, no interrupts
        out     dx,al
        mov     ax,#1
        call    time_wait
        mov     al,#2                   ; reset off
        out     dx,al
        mov     ax,#3                   ; the status is valid after 2 ms
        call    time_wait
        mov     byte ptr [ide_unit],#0
        call    ide_probe
        jb      ide_reset_end
        mov     byte ptr [ide_unit],#1
        call    ide_probe

ide_reset_end:
        ret

;------------------------------------------------------------------------------
; Is the device [ide_unit] present? Then set its bit in [ide_state]. CF = 1: it is still busy after T_IDE_RESET
; A present device keeps two different values in two registers. If only the other device is present, it may answer
; these accesses, too, but it does not execute the command IDENTIFY. Changes ES and the buffer.
;------------------------------------------------------------------------------
ide_probe:
        xor     al,al
        call    ide_select
        mov     ax,#IDE_MISSING
        call    time_set
        mov     dx,#IDE_STATUS

ide_probe_float:
        in      al,dx
        cmp     al,#0xff
        jne     ide_probe_driven
        call    time_over
        jnb     ide_probe_float
        jmp     ide_probe_missing

ide_probe_driven:
        mov     ax,#T_IDE_RESET
        call    ide_wait
        jb      ide_probe_end
        mov     dx,#IDE_COUNT
        mov     al,#0x55
        out     dx,al
        mov     dx,#IDE_SECTOR
        mov     al,#0xaa
        out     dx,al
        mov     dx,#IDE_COUNT
        in      al,dx
        mov     ah,al
        mov     dx,#IDE_SECTOR
        in      al,dx
        cmp     ax,#0x55aa
        jne     ide_probe_missing
        call    ide_buffer
        call    ide_identify
        jb      ide_probe_missing
        mov     cl,[ide_unit]
        mov     al,#1
        shl     al,cl
        or      [ide_state],al

ide_probe_missing:
        clc

ide_probe_end:
        ret

;------------------------------------------------------------------------------
; Select the device [ide_unit]. AL = bits 24 to 27 of the sector number. Changes AX, CL, DX
;------------------------------------------------------------------------------
ide_select:
        mov     ah,[ide_unit]
        mov     cl,#4
        shl     ah,cl
        and     al,#0x0f
        or      al,ah
        or      al,#0xe0                ; LBA; the bits 5 and 7 are 1 for old devices
        mov     dx,#IDE_HEAD
        out     dx,al
        pause                           ; the status is valid after 400 ns
        ret

;------------------------------------------------------------------------------
; Wait until the device is not busy, at most AX milliseconds. Out: AL = status, CF = 1: still busy. Changes DX
;------------------------------------------------------------------------------
ide_wait:
        call    time_set
        mov     dx,#IDE_STATUS

ide_wait_loop:
        in      al,dx
        test    al,#IDE_BSY             ; CF = 0
        je      ide_wait_end
        call    time_over
        jnb     ide_wait_loop

ide_wait_end:
        ret

;------------------------------------------------------------------------------
; Wait for one sector of data and read it to ES:DI. Out: DI behind it, CF = 1: error. Changes AX, CX, DX
;------------------------------------------------------------------------------
ide_data:
        mov     ax,#T_IDE_COMMAND
        call    ide_wait
        jb      ide_wait_end
        and     al,#IDE_DF+IDE_DRQ+IDE_ERR
        cmp     al,#IDE_DRQ
        stc
        jne     ide_wait_end
        mov     dx,#IDE_DATA
        mov     cx,#256
        cld

ide_data_word:                          ; no INSW, the 8086 does not have it
        in      ax,dx
        stosw
        loop    ide_data_word
        clc
        ret

;------------------------------------------------------------------------------
; Read CX sectors (1 to 255) from sector DX:AX of the device [ide_unit] to ES:DI. Out: DI behind them, CF = 1: error.
; Changes AX, BX, CX, DX
;------------------------------------------------------------------------------
ide_read:
        push    cx
        mov     bx,ax
        push    dx
        mov     ax,#T_IDE_COMMAND       ; the registers must not be written while the device is busy
        call    ide_wait
        pop     ax
        jb      ide_read_failed
        push    ax
        mov     al,ah
        call    ide_select
        mov     ax,#T_IDE_COMMAND       ; it could be the other device now
        call    ide_wait
        pop     ax
        jb      ide_read_failed
        mov     dx,#IDE_CYL_HIGH
        out     dx,al                   ; bits 16 to 23
        mov     dx,#IDE_CYL_LOW
        mov     al,bh
        out     dx,al
        mov     dx,#IDE_SECTOR
        mov     al,bl
        out     dx,al
        pop     bx
        mov     dx,#IDE_COUNT
        mov     al,bl
        out     dx,al
        mov     al,#0x20                ; READ SECTORS
        call    ide_start

ide_read_next:
        call    ide_data
        jb      ide_read_end
        dec     bx
        jne     ide_read_next
        ret

ide_read_failed:
        pop     cx
        stc

ide_read_end:
        ret

;------------------------------------------------------------------------------
; Start the command AL. Changes AX, DX
;------------------------------------------------------------------------------
ide_start:
        push    ax
        mov     dx,#IDE_CONTROL         ; no interrupts
        mov     al,#2
        out     dx,al
        mov     dx,#IDE_ERROR           ; features: none
        xor     al,al
        out     dx,al
        pop     ax
        mov     dx,#IDE_STATUS
        out     dx,al
        pause                           ; the status is valid after 400 ns
        ret

;------------------------------------------------------------------------------
; Command IDENTIFY for the device [ide_unit], 256 words to ES:0. CF = 1: no such device or error
;------------------------------------------------------------------------------
ide_identify:
        xor     al,al
        call    ide_select
        mov     ax,#T_IDE_COMMAND
        call    ide_wait
        jb      ide_identify_end
        mov     al,#0xec
        call    ide_start
        xor     di,di
        call    ide_data

ide_identify_end:
        ret

;------------------------------------------------------------------------------
; Set ES to the buffer: highest 6 KByte of the RAM, where also the first block from a floppy goes. Changes AX
;------------------------------------------------------------------------------
ide_buffer:
        mov     ax,[act_ram_end]
        sub     ax,#0x0180
        mov     es,ax
        ret

;------------------------------------------------------------------------------
; Print the line of the IDE device AL (4 or 5) with its name and size. Keep AL
;------------------------------------------------------------------------------
COL_IDE = 20                    ; name with up to 28 characters

ide_line:
        push    ax
        call    act_print
        .asciz  "  "
        call    dev_print
        call    to_dots
        mov     cl,al
        sub     al,#DEV_FLOPPIES
        mov     [ide_unit],al
        inc     ax                      ; bit in [ide_state]
        test    al,[ide_state]
        je      ide_line_missing
        push    cx
        call    ide_buffer
        call    ide_identify
        pop     cx
        jnb     ide_line_present

ide_line_missing:
        clc                             ; no error
        call    act_dot
        br      print_not_ready

ide_line_present:
        mov     al,#1
        shl     al,cl
        or      [dev_ready],al
        clc
        call    act_dot
        mov     al,#COL_IDE
        call    act_tab
        mov     bx,#54+38               ; words 27 to 46: name, high byte first. Without blanks at the end, at most 28

ide_line_blank:
        seg     es
        cmp     word ptr [bx],#0x2020
        jne     ide_line_name
        sub     bx,#2
        cmp     bx,#54
        ja      ide_line_blank

ide_line_name:
        cmp     bx,#54+26
        jna     ide_line_print
        mov     bx,#54+26

ide_line_print:
        mov     si,#54

ide_line_next:
        seg     es
        lodsw
        xchg    al,ah
        call    act_putc_safe
        mov     al,ah
        cmp     si,bx
        jna     ide_line_second
        cmp     al,#0x20                ; the last character can be a blank
        je      ide_line_size

ide_line_second:
        call    act_putc_safe
        cmp     si,bx
        jna     ide_line_next

ide_line_size:
        call    act_print
        .asciz  ", "
        seg     es
        mov     ax,[120]                ; words 60 and 61: number of sectors with LBA. 2048 are 1 MiB
        seg     es
        mov     dx,[122]
        mov     cx,#11

ide_line_shift:
        shr     dx,#1
        rcr     ax,#1
        loop    ide_line_shift
        call    act_dec
        call    act_print
        .asciz  " MiB"
        call    act_line_end
        pop     ax
        ret
