;==============================================================================
; mon_boot.s - boot command of the monitor, names of the devices
;
; Uses the place of the original boot routine, 0780 to 08BF. The new routine is in boot.s.
;==============================================================================
        .org    0x0780

;------------------------------------------------------------------------------
; Command B[:device:][file name] - boot
;------------------------------------------------------------------------------
cmd_b:
        br      boot_command

;------------------------------------------------------------------------------
; Names of the boot devices, in the order in which the ROM tries them. Each name has a byte with its length in front,
; the loaders on floppies get a pointer to it.
;------------------------------------------------------------------------------
DEV_FLOPPIES = 4                ; devices 0 to 3: floppy drives, 4 and 5: IDE devices
DEV_NUMBER = 6

dev_table:
        .byte   4
        .ascii  ":F0:"
        .byte   4
        .ascii  ":F1:"
        .byte   4
        .ascii  ":F2:"
        .byte   4
        .ascii  ":F3:"
        .byte   4
        .ascii  ":I0:"
        .byte   4
        .ascii  ":I1:"

        ; Names that the KES driver returns after it has found out the type of the disk (kes_open)
name_fd0:
        .byte   5
        .ascii  ":FD0:"

name_fd1:
        .byte   5
        .ascii  ":FD1:"

name_fd2:
        .byte   5
        .ascii  ":FD2:"

name_fd3:
        .byte   5
        .ascii  ":FD3:"

name_wf2:
        .byte   5
        .ascii  ":WF2:"

name_wf3:
        .byte   5
        .ascii  ":WF3:"

name_wfd2:
        .byte   6
        .ascii  ":WFD2:"

name_wfd3:
        .byte   6
        .ascii  ":WFD3:"

;------------------------------------------------------------------------------
; Offset of the name of device AL in dev_table: SI. Keep AX
;------------------------------------------------------------------------------
dev_name:
        push    ax
        mov     ah,#5
        mul     ah
        add     ax,#dev_table
        mov     si,ax
        pop     ax
        ret

;------------------------------------------------------------------------------
; Print the name of the device AL, 4 characters
;------------------------------------------------------------------------------
dev_print:
        push    ax
        push    cx
        push    si
        call    dev_name
        inc     si
        mov     cx,#4

dev_print_next:
        seg     cs
        lodsb
        call    act_putc
        loop    dev_print_next
        pop     si
        pop     cx
        pop     ax
        ret

        .org    0x08c0
