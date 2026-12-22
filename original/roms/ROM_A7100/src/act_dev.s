;==============================================================================
; act_dev.s - ACT: test of KES and storage devices
;
; A7100 monitor/ACT ROM V1.1 (ZVE K2771.10), offset 0x4ca0 of segment F800
;==============================================================================

;------------------------------------------------------------------------------
; Messages of the storage device test, format as for the other ACT messages
;------------------------------------------------------------------------------
msg_storage:
        .byte   0xff,0x0d
        .asciz  "STORAGE-DEVICES"

msg_kes:
        .byte   0,3
        .asciz  "KES"

msg_dev_indent:
        .byte   0,4,0

msg_kes_rom:
        .byte   0,3
        .asciz  "ROM: "

msg_kes_ram:
        .byte   0,0x0c
        .asciz  "RAM: "

msg_kes_ctc:
        .byte   0,0x17
        .asciz  "CTC: "

msg_kes_dma:
        .byte   0
        .asciz  " DMA: "

msg_kes_int:
        .byte   0
        .asciz  ")INT: "

msg_kes_trf:
        .byte   0
        .asciz  "2TRF: "

dev_seg:
        .word   0x0104                  ; segment of the buffer: 0000-0FFF read buffer, 1000-1FFF write buffer,
                                        ; 2000 a device is ready, 2001-2007 error codes of the KES (1 ROM, 2 and 3
                                        ; RAM, 4 CTC, 5 DMA, 6 INT, 7 TRF)

;------------------------------------------------------------------------------
; No device ready until now
;------------------------------------------------------------------------------
dev_ok_clear:
        push    ds
        seg     cs
        mov     ds,[dev_seg]
        mov     byte ptr [0x2000],#0
        pop     ds
        ret

;------------------------------------------------------------------------------
; At least one device is ready
;------------------------------------------------------------------------------
dev_ok_set:
        push    ds
        seg     cs
        mov     ds,[dev_seg]
        mov     byte ptr [0x2000],#0xff
        pop     ds
        ret

;------------------------------------------------------------------------------
; ZF = 1: at least one device is ready
;------------------------------------------------------------------------------
dev_ok_test:
        push    ds
        seg     cs
        mov     ds,[dev_seg]
        cmp     byte ptr [0x2000],#0xff
        pop     ds
        ret

;------------------------------------------------------------------------------
; Clear the error codes of the KES
;------------------------------------------------------------------------------
kes_err_clear:
        seg     cs
        mov     es,[dev_seg]
        mov     di,#0x2001
        mov     cx,#7
        xor     al,al
        cld
        rep
        stosb
        ret

;------------------------------------------------------------------------------
; Store the error code AL at DI
;------------------------------------------------------------------------------
kes_err_store:
        push    ds
        seg     cs
        mov     ds,[dev_seg]
        mov     [di],al
        pop     ds
        ret

;------------------------------------------------------------------------------
; Get the next error code (SI) in AL
;------------------------------------------------------------------------------
kes_err_load:
        push    ds
        seg     cs
        mov     ds,[dev_seg]
        lodsb
        pop     ds
        ret

;------------------------------------------------------------------------------
; Clear the read buffer and fill the write buffer with a test pattern
;------------------------------------------------------------------------------
trf_fill:
        push    es
        seg     cs
        mov     es,[dev_seg]
        mov     di,#0
        mov     cx,#0x0800
        xor     ax,ax
        cld
        rep
        stosw
        mov     cx,#0x0200

trf_fill_ones:
        stosw                           ; 0000 and FFFF alternately
        not     ax
        loop    trf_fill_ones
        mov     cx,#0x0200
        mov     ax,#0x5555

trf_fill_55:
        stosw                           ; 55 and AA in turns
        test    cl,#1
        jne     trf_fill_high
        not     al
        jmp     trf_fill_next

trf_fill_high:
        not     ah

trf_fill_next:
        loop    trf_fill_55
        mov     cx,#0x0400
        mov     ax,#1

trf_fill_shift:
        stosw                           ; walking 1, then walking 0
        rol     ax,#1
        cmp     cx,#0x0201
        jne     trf_fill_step
        mov     ax,#0xfffe

trf_fill_step:
        loop    trf_fill_shift
        pop     es
        ret

;------------------------------------------------------------------------------
; Compare both buffers. ZF = 1: equal
;------------------------------------------------------------------------------
trf_compare:
        push    es
        push    ds
        seg     cs
        mov     ds,[dev_seg]
        mov     si,#0
        push    ds
        pop     es
        mov     di,#0x1000
        mov     cx,#0x1000
        cld
        rep
        cmpsb
        pop     ds
        pop     es
        ret

;------------------------------------------------------------------------------
; Print the error codes of the KES that are not 0
;------------------------------------------------------------------------------
kes_err_print:
        mov     si,#0x2001
        call    kes_err_load
        or      al,al                   ; ROM: no error
        je      kes_err_print_ram
        push    ax
        mov     dx,#msg_kes_rom         ; "ROM:"
        push    dx
        call    act_print
        pop     ax
        call    put_hex8                ; print AL hexadecimal
        add     byte ptr [act_column],#2

kes_err_print_ram:
        call    kes_err_load
        xchg    ah,al                   ; two bytes, low byte first
        call    kes_err_load
        xchg    ah,al
        or      ax,ax
        je      kes_err_print_ctc
        push    ax
        mov     dx,#msg_kes_ram         ; "RAM:"
        push    dx
        call    act_print
        pop     ax
        call    put_hex16               ; print AX hexadecimal
        add     byte ptr [act_column],#4

kes_err_print_ctc:
        call    kes_err_load
        or      al,al
        je      kes_err_print_dma
        push    ax
        mov     dx,#msg_kes_ctc         ; "CTC:"
        push    dx
        call    act_print
        pop     ax
        call    put_hex8                ; print AL hexadecimal
        add     byte ptr [act_column],#2

kes_err_print_dma:
        call    kes_err_load
        or      al,al
        je      kes_err_print_int
        push    ax
        mov     dx,#msg_kes_dma         ; "DMA:"
        push    dx
        call    act_print
        pop     ax
        call    put_hex8                ; print AL hexadecimal
        add     byte ptr [act_column],#2

kes_err_print_int:
        call    kes_err_load
        or      al,al
        je      kes_err_print_trf
        push    ax
        mov     dx,#msg_kes_int         ; "INT:"
        push    dx
        call    act_print
        pop     ax
        call    put_hex8                ; print AL hexadecimal
        add     byte ptr [act_column],#2

kes_err_print_trf:
        call    kes_err_load
        or      al,al
        je      kes_err_print_end
        push    ax
        mov     dx,#msg_kes_trf         ; "TRF:"
        push    dx
        call    act_print
        pop     ax
        call    put_hex8                ; print AL hexadecimal
        add     byte ptr [act_column],#2

kes_err_print_end:
        ret

;------------------------------------------------------------------------------
; Test of the storage devices
; First the disk controller KES: reset, ROM, RAM, CTC, DMA, interrupt and data
; transfer (7 dots, or the error codes). Then all devices of dev_table are
; opened. The ACT is NOGO if no device is ready. Without KES only the first
; "?" is printed.
; Error codes (KES manual, section 3.2.3):
; ROM: bits 0-3 = PROM 1-4 of the KES, 4-5 = PROM 1-2 of the AFS (floppy
; controller), 6-7 = PROM 1-2 of the AFP (hard disk controller)
; RAM: address of the first bad byte, bit 15 = more than one
; CTC: bits 2, 1, 0 = part 1, 2, 3 of the test
; DMA: bits 7 to 4 = part 1 to 4 of the test, bit 3 = time-out
; INT, TRF: operation status of the KES or FF = time-out
;------------------------------------------------------------------------------
storage_test:
        push    bp
        mov     bp,sp
        push    si
        mov     byte ptr [act_result],#0xff  ; result GO
        mov     word ptr [act_result_msg],#msg_go  ; "GO"
        call    dev_ok_clear
        call    kes_err_clear
        lea     ax,[msg_storage]        ; "STORAGE-DEVICES"
        push    ax
        call    act_print
        lea     ax,[msg_kes]            ; "KES"
        push    ax
        call    act_print
        lea     ax,[msg_col16]
        push    ax
        call    act_print
        callf   kes_reset_far-KORG,KESSEG  ; reset of the controller
        jne     sto_no_kes
        lea     ax,[msg_dot_blank]      ; "."
        push    ax
        call    act_print
        jmp     sto_rom

sto_no_kes:
        lea     ax,[msg_quest_blank]    ; "?"
        push    ax
        call    act_print
        lea     ax,[msg_nogo]           ; "NOGO <--------"
        push    ax
        call    act_print
        br      sto_nogo                ; no KES: NOGO

sto_rom:
        mov     ax,#0x100               ; PROM test, error code at offset 7 of the status
        push    ax
        mov     ax,#7
        push    ax
        callf   kes_diagnose-KORG,KESSEG
        jne     sto_rom_bad
        lea     ax,[msg_dot_blank]      ; "."
        push    ax
        call    act_print
        jmp     sto_ram

sto_rom_bad:
        mov     di,#0x2001
        call    kes_err_store
        lea     ax,[msg_quest_blank]    ; "?"
        push    ax
        call    act_print
        mov     byte ptr [act_result],#0  ; result NOGO
        mov     word ptr [act_result_msg],#msg_nogo  ; "NOGO <--------"

sto_ram:
        mov     ax,#0x0400              ; SRAM test, address of the error at offset 9
        push    ax
        mov     ax,#9
        push    ax
        callf   kes_diagnose-KORG,KESSEG
        jne     sto_ram_bad
        lea     ax,[msg_dot_blank]      ; "."
        push    ax
        call    act_print
        jmp     sto_ctc

sto_ram_bad:
        mov     di,#0x2002
        call    kes_err_store
        xchg    al,ah
        inc     di
        call    kes_err_store
        lea     ax,[msg_quest_blank]    ; "?"
        push    ax
        call    act_print
        mov     byte ptr [act_result],#0  ; result NOGO
        mov     word ptr [act_result_msg],#msg_nogo  ; "NOGO <--------"

sto_ctc:
        mov     ax,#0x0800              ; CTC test, error code at offset 8
        push    ax
        mov     ax,#8
        push    ax
        callf   kes_diagnose-KORG,KESSEG
        jne     sto_ctc_bad
        lea     ax,[msg_dot_blank]      ; "."
        push    ax
        call    act_print
        jmp     sto_dma

sto_ctc_bad:
        mov     di,#0x2004
        call    kes_err_store
        lea     ax,[msg_quest_blank]    ; "?"
        push    ax
        call    act_print
        mov     byte ptr [act_result],#0  ; result NOGO
        mov     word ptr [act_result_msg],#msg_nogo  ; "NOGO <--------"

sto_dma:
        mov     ax,#0x1000              ; DMA test, error code at offset 8
        push    ax
        mov     ax,#8
        push    ax
        callf   kes_diagnose-KORG,KESSEG
        jne     sto_dma_bad
        lea     ax,[msg_dot_blank]      ; "."
        push    ax
        call    act_print
        jmp     sto_int

sto_dma_bad:
        mov     di,#0x2005
        call    kes_err_store
        lea     ax,[msg_quest_blank]    ; "?"
        push    ax
        call    act_print
        mov     byte ptr [act_result],#0  ; result NOGO
        mov     word ptr [act_result_msg],#msg_nogo  ; "NOGO <--------"

sto_int:
        mov     byte ptr [act_int_flag],#0
        callf   kes_int_clear-KORG,KESSEG  ; clear the interrupt request of the KES
        mov     al,#0xdd                ; enable IR1 and IR5
        seg     cs
        mov     dx,[cfg_pic_data]
        out     dx,al
        pushf
        sti
        callf   kes_status_int-KORG,KESSEG  ; command with interrupt at the end
        jne     sto_int_bad
        mov     ax,#0x5a                ; time-out, about 10 ms

sto_int_wait:
        mov     cl,#0x78                ; delay: shift by 120 bits, about 0.1 ms
        shr     cl,cl
        dec     ax
        jne     sto_int_wait
        cmp     byte ptr [act_int_flag],#0  ; isr_kes sets the flag
        je      sto_int_bad             ; AL is 0 here, so "INT:" is not printed
        lea     ax,[msg_dot_blank]      ; "."
        push    ax
        call    act_print
        jmp     sto_transfer

sto_int_bad:
        mov     di,#0x2006
        call    kes_err_store
        lea     ax,[msg_quest_blank]    ; "?"
        push    ax
        call    act_print
        mov     byte ptr [act_result],#0  ; result NOGO
        mov     word ptr [act_result_msg],#msg_nogo  ; "NOGO <--------"

sto_transfer:
        popf
        mov     al,#0xfd                ; enable IR1 only
        seg     cs
        mov     dx,[cfg_pic_data]
        out     dx,al
        call    trf_fill
        mov     ax,#0x0104              ; write buffer
        push    ax
        mov     ax,#0x1000
        push    ax
        mov     ax,#0xffff              ; direction: to the KES
        push    ax
        mov     ax,#0x1000              ; number of bytes
        push    ax
        callf   kes_buffer_io-KORG,KESSEG
        jne     sto_trf_error
        mov     ax,#0x0104              ; read buffer
        push    ax
        mov     ax,#0
        push    ax
        xor     ax,ax                   ; direction: from the KES
        push    ax
        mov     ax,#0x1000
        push    ax
        callf   kes_buffer_io-KORG,KESSEG
        jne     sto_trf_error
        call    trf_compare
        jne     sto_trf_bad
        lea     ax,[msg_dot_blank]      ; "."
        push    ax
        call    act_print
        jmp     sto_kes_status

sto_trf_error:
        mov     di,#0x2007
        call    kes_err_store

sto_trf_bad:
        lea     ax,[msg_quest_blank]    ; "?"
        push    ax
        call    act_print
        mov     byte ptr [act_result],#0  ; result NOGO
        mov     word ptr [act_result_msg],#msg_nogo  ; "NOGO <--------"

sto_kes_status:
        call    act_status              ; print GO or NOGO
        cmp     byte ptr [act_result],#0xff
        je      sto_devices
        call    kes_err_print           ; details of the error, no device test
        br      sto_end

sto_devices:
        mov     si,#dev_table

sto_dev_loop:
        seg     cs
        mov     al,[si]
        cmp     al,#0xff                ; end of the table
        jne     sto_dev_name
        br      sto_no_device

sto_dev_name:
        cbw
        push    ax
        push    si
        call    act_newline
        lea     ax,[msg_dev_indent]
        push    ax
        call    act_print
        pop     si
        pop     ax
        mov     cx,ax                   ; length of the name
        inc     si
        cld

sto_dev_char:
        seg     cs
        lodsb
        push    ax
        call    act_putc
        inc     byte ptr [act_column]
        loop    sto_dev_char
        push    si
        lea     ax,[msg_col16]
        push    ax
        call    act_print
        seg     cs                      ; unit
        push    word ptr [si]
        seg     cs                      ; open the device
        callf   [si+2]
        or      ax,ax
        je      sto_dev_failed
        lea     ax,[msg_dot_blank]      ; "."
        push    ax
        call    act_print
        pop     si
        seg     cs
        cmp     word ptr [si],#4        ; units from 4: no drive test
        push    si
        jb      sto_winchester
        call    dev_ok_set
        lea     ax,[msg_go]             ; GO
        push    ax
        call    act_print
        jmp     sto_dev_next

sto_dev_failed:
        callf   kes_not_ready-KORG,KESSEG
        cmp     al,#0xff                ; not ready is no error
        jne     sto_dev_bad
        lea     ax,[msg_dot_blank]      ; "."
        push    ax
        call    act_print
        lea     ax,[msg_not_ready]      ; "NOT READY"
        push    ax
        call    act_print
        jmp     sto_dev_next

sto_winchester:
        callf   kes_drive_test-KORG,KESSEG  ; check the diagnostic track of the Winchester drive
        or      al,al
        je      sto_dev_bad
        lea     ax,[msg_dot_blank]      ; "."
        push    ax
        call    act_print
        call    dev_ok_set
        lea     ax,[msg_go]             ; "GO"
        push    ax
        call    act_print
        jmp     sto_dev_next

sto_dev_bad:
        lea     ax,[msg_quest_blank]    ; "?"
        push    ax
        call    act_print
        lea     ax,[msg_nogo]           ; "NOGO <--------"
        push    ax
        call    act_print

sto_dev_next:
        pop     si
        add     si,#0x0a                ; next entry
        br      sto_dev_loop

sto_no_device:
        call    dev_ok_test             ; no device ready: NOGO
        je      sto_end

sto_nogo:
        mov     byte ptr [act_total],#0

sto_end:
        pop     si
        pop     bp
        ret
        .byte   0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff  ; fill up to the next paragraph
