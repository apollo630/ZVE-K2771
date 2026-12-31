;==============================================================================
; storage.s - test STORAGE-DEVICES: disk controller KES, floppy drives, IDE devices
;==============================================================================
TEST_SEGMENT = 0x0104           ; buffers for the KES test: 01040-0303F, as in the original ROM

;------------------------------------------------------------------------------
; Out: [dev_ready] and [dev_boot]: bits 0 to 3 = floppy drives, 4 and 5 = IDE devices
; The ACT ends with NOGO if KES or IDE interface have an error, or if no device is ready. Without the V30IDE board there is
; no test of the IDE interface. A drive with a disk that
; cannot be read gets NOGO in its line, but this does not count, as in the original ROM.
;------------------------------------------------------------------------------
storage_main:
        mov     byte ptr [dev_ready],#0
        mov     byte ptr [dev_boot],#0
        call    act_print
        .ascii  "STORAGE-DEVICES"
        .byte   0x0d,0
        mov     si,#txt_kes
        mov     bx,#test_kes
        call    run_test
        jnb     storage_floppies
        call    kes_print_codes         ; no test of the drives with a bad controller
        jmp     storage_ide

storage_floppies:
        xor     al,al

storage_floppy:
        call    floppy_line
        inc     ax
        cmp     al,#DEV_FLOPPIES
        jne     storage_floppy

storage_ide:
        mov     byte ptr [ide_state],#0
        cmp     byte ptr [board],#0     ; an original ZVE has no IDE interface, this is no error
        jne     storage_ide_test
        mov     si,#txt_ide
        call    act_text
        call    to_dots
        call    act_skip
        call    print_not_fitted
        jmp     storage_ready

storage_ide_test:
        mov     si,#txt_ide
        mov     bx,#test_ide
        call    run_test
        jnb     storage_ide_lines
        cmp     byte ptr [ide_state],#0 ; one device can be good although the other one does not become ready
        je      storage_ready

storage_ide_lines:
        mov     al,#DEV_FLOPPIES
        call    ide_line
        inc     ax
        call    ide_line

storage_ready:
        cmp     byte ptr [dev_ready],#0
        jne     storage_end
        mov     byte ptr [act_total],#0
        call    act_print
        .asciz  "  NO DEVICE IS READY"
        mov     byte ptr [line_bad],#1
        call    act_line_end

storage_end:
        ret

txt_kes:
        .asciz  "  KES"

txt_ide:
        .asciz  "  IDE"

;------------------------------------------------------------------------------
; Test KES
; Dots: 1 it answers after a reset, 2 ROM, 3 RAM, 4 CTC, 5 DMA, 6 interrupt, 7 transfer of 4 KByte to the KES and back
; If it does not answer in time, the test ends, and the other dots are "-".
; Out: [kes_codes] = error codes of the parts 2 to 7, 0 = good, FFFF = no answer. ROM, RAM, CTC, DMA: see KES manual,
; section 3.2.3; the others are the operation status of the KES. FF = no code, no interrupt or wrong data.
;------------------------------------------------------------------------------
test_kes:
        push    ds
        pop     es
        mov     di,#kes_codes
        mov     cx,#6
        xor     ax,ax
        rep
        stosw
        mov     [kes_part],al
        mov     si,#kes_reset
        call    kes_near
        je      test_kes_present
        stc                             ; no KES
        br      act_dot

test_kes_present:
        clc
        call    act_dot
        mov     di,#test_kes_parts
        mov     cx,#4

test_kes_next:
        push    cx
        seg     cs
        mov     ax,[di]
        seg     cs
        mov     bx,[di+2]
        add     di,#4
        mov     si,#kes_diagnose
        call    kes_near
        call    test_kes_result
        pop     cx
        je      test_kes_dead
        loop    test_kes_next
        jmp     test_kes_ir5

test_kes_dead:                          ; the other parts would only wait
        cmp     byte ptr [kes_part],#12
        je      test_kes_end
        add     byte ptr [kes_part],#2
        call    act_skip
        jmp     test_kes_dead

test_kes_end:
        ret

        ; Interrupt at the end of a command
test_kes_ir5:
        mov     dx,#KES_PORT            ; clear the request of the last command
        xor     al,al
        out     dx,al
        mov     al,#0xdd                ; IR5 and BREAK
        call    pic_enable
        mov     si,#kes_error_status
        call    kes_near
        cbw                             ; time is over: FFFF
        jne     test_kes_interrupt
        mov     ax,#20
        call    pic_wait
        mov     ax,#0
        jnb     test_kes_interrupt
        mov     al,#0xff

test_kes_interrupt:
        push    ax
        mov     al,#MASK_BREAK
        out     #PIC_DATA,al
        sti
        pop     ax
        call    test_kes_result
        je      test_kes_dead

        ; Transfer
        mov     ax,#TEST_SEGMENT
        mov     es,ax
        mov     di,#0x1000              ; 2048 different words
        mov     cx,#0x0800
        mov     ax,#0x1234

test_kes_fill:
        stosw
        add     ax,#0x6f35
        loop    test_kes_fill
        mov     di,#0x1000              ; to the KES
        mov     al,#0xff
        mov     si,#kes_transfer
        call    kes_near
        cbw
        jne     test_kes_result
        xor     di,di                   ; from the KES to another place
        xor     al,al
        call    kes_near
        cbw
        jne     test_kes_result
        push    ds
        push    es
        pop     ds
        xor     si,si
        mov     di,#0x1000
        mov     cx,#0x0800
        repe
        cmpsw
        pop     ds
        mov     ax,#0
        je      test_kes_result
        mov     al,#0xff

test_kes_result:                        ; AX = error code of the next part, 0 = good. Out: ZF = 1: no answer
        push    bx
        mov     bl,[kes_part]
        mov     bh,#0
        mov     [bx+kes_codes],ax
        add     byte ptr [kes_part],#2
        pop     bx
        cmp     ax,#1
        cmc                             ; CF = 1 if not 0
        call    act_dot
        cmp     ax,#0xffff
        ret

test_kes_parts:                         ; modifier for function 0F, place of the error code
        .word   0x0100,7                ; PROM
        .word   0x0400,9                ; SRAM
        .word   0x0800,8                ; CTC
        .word   0x1000,8                ; DMA

;------------------------------------------------------------------------------
; Print the error codes of the KES that are not 0. The one of the RAM has 4 digits
;------------------------------------------------------------------------------
kes_print_codes:
        xor     bx,bx

kes_print_next:
        mov     ax,[bx+kes_codes]
        or      ax,ax
        je      kes_print_skip
        call    act_print
        .asciz  "    "
        push    ax
        mov     si,bx
        shl     si,#1
        mov     cx,#4

kes_print_name:
        seg     cs
        mov     al,[si+kes_part_names]
        inc     si
        call    act_putc
        loop    kes_print_name
        pop     ax
        cmp     bx,#2
        jne     kes_print_byte
        xchg    al,ah
        call    act_hex8
        xchg    al,ah

kes_print_byte:
        call    act_hex8

kes_print_skip:
        inc     bx
        inc     bx
        cmp     bx,#12
        jne     kes_print_next
        cmp     byte ptr [act_column],#1
        je      kes_print_done
        call    act_newline

kes_print_done:
        ret

kes_part_names:                         ; 4 characters for each
        .byte   'R,'O,'M,0x20
        .byte   'R,'A,'M,0x20
        .byte   'C,'T,'C,0x20
        .byte   'D,'M,'A,0x20
        .byte   'I,'N,'T,0x20
        .byte   'T,'R,'F,0x20

;------------------------------------------------------------------------------
; Test the floppy drive AL and print its line. Keep AL
;------------------------------------------------------------------------------
floppy_line:
        push    ax
        call    act_print
        .asciz  "  "
        call    dev_print
        call    to_dots
        push    ax
        call    floppy_open
        pop     cx
        or      ax,ax
        jne     floppy_ready
        mov     si,#kes_not_ready
        call    kes_near
        call    act_dot
        cmp     byte ptr [line_bad],#0
        jne     floppy_line_end

print_not_ready:                        ; also used by ide_line
        mov     al,#COL_READY
        call    act_tab
        call    act_print
        .ascii  "NOT READY"
        .byte   0x0d,0
        pop     ax
        ret

print_not_fitted:                       ; for a part that the original card does not have
        mov     al,#COL_READY
        call    act_tab
        call    act_print
        .ascii  "NOT FITTED"
        .byte   0x0d,0
        ret

floppy_ready:
        clc
        call    act_dot
        call    to_info
        mov     al,#1
        shl     al,cl
        or      [dev_ready],al
        call    floppy_label
        jb      floppy_no_label
        or      [dev_boot],al
        call    floppy_print_label
        jmp     floppy_line_end

floppy_no_label:
        call    act_print
        .asciz  "NO BOOT LABEL"

floppy_line_end:
        call    act_line_end
        pop     ax
        ret

;------------------------------------------------------------------------------
; Open the floppy drive AL. Out: AX = size of a block, 0 = not ready. CX = name of the device in segment CS, length first
; Changes all registers except for BP
;------------------------------------------------------------------------------
floppy_open:
        call    dev_name
        push    si                      ; the driver replaces this pointer if the disk has a label
        push    si
        push    si
        mov     ah,#0
        add     al,#KES_FLOPPY
        push    ax
        callf   kes_open,ROMSEG
        pop     cx
        pop     cx
        pop     cx
        ret

;------------------------------------------------------------------------------
; Is there a boot label on the disk that was opened last? CF = 1: no. Keep all registers
; The label (iRMX format) is at 180H, or at 0BH of a program file of SCP and CP/K. Bit 0 of its flags = 1: valid. The
; bits 4 to 7 are not used. A block has 128 or 256 bytes.
;------------------------------------------------------------------------------
floppy_label:
        push    ax
        push    ds
        mov     ax,#KES_DATA
        mov     ds,ax
        mov     al,[kes_lab_flags]
        and     al,#0xf1
        cmp     al,#1
        jne     floppy_label_bad
        mov     ax,[kes_lab_gran]
        cmp     ax,#0x0080
        je      floppy_label_end        ; CF = 0
        cmp     ax,#0x0100
        je      floppy_label_end

floppy_label_bad:
        stc

floppy_label_end:
        pop     ds
        pop     ax
        ret

;------------------------------------------------------------------------------
; Print the name in the label, 10 characters at 180H, or the kind of the disk
;------------------------------------------------------------------------------
floppy_print_label:
        mov     ax,#KES_DATA
        mov     es,ax
        seg     es
        cmp     byte ptr [kes_sector],#1
        jne     floppy_print_name
        call    act_print
        .asciz  "SCP OR CP/K"
        ret

floppy_print_name:
        mov     si,#kes_lab_flags-10
        mov     cx,#10

floppy_print_next:
        seg     es
        lodsb
        call    act_putc_safe
        loop    floppy_print_next
        ret
