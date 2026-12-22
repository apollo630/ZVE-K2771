;==============================================================================
; mon_dev.s - device search for booting
;
; A7100 monitor/ACT ROM V1.1 (ZVE K2771.10), offset 0x2cd0 of segment F800
;==============================================================================

;------------------------------------------------------------------------------
; Find the device of a boot command
; In: far return address, device name ES:DI on the stack. The table is
; searched again and again while the name matches, but the drive is not ready,
; so the operator can still insert a disk.
; Out: ES:BX = read routine, CX = unit, AX = block size; on the stack the
; pointers to the device name (CS) and to the rest of the name are replaced.
; Unknown name: error message.
;------------------------------------------------------------------------------
find_device:
        push    bp
        mov     bp,sp
        mov     byte ptr [boot_found],#0

find_dev_table:
        mov     si,#dev_table

find_dev_next:
        mov     bx,si
        seg     cs
        mov     cl,[si]                 ; length of the name
        inc     si
        mov     ch,#0
        or      cx,cx
        je      find_dev_step           ; length 0: matches everything
        cmp     cl,#0xff                ; end of the table
        je      find_dev_end
        mov     di,[bp+8]               ; DI = name entered
        mov     es,[bp+10]

find_dev_compare:
        seg     cs
        lodsb
        cmp     al,#'a
        jb      find_dev_entered        ; make it an upper-case letter
        cmp     al,#'z
        ja      find_dev_entered
        sub     al,#0x20

find_dev_entered:
        seg     es
        mov     ah,[di]
        inc     di
        cmp     ah,#'a
        jb      find_dev_equal
        cmp     ah,#'z
        ja      find_dev_equal
        sub     ah,#0x20

find_dev_equal:
        cmp     ah,al
        jne     find_dev_skip
        loop    find_dev_compare
        mov     byte ptr [boot_found],#0xff  ; name found
        push    bx                      ; the driver can replace this pointer to the device name
        push    di
        push    si
        seg     cs
        push    word ptr [si]           ; unit
        seg     cs
        callf   [si+2]                  ; driver: open the device
        pop     si
        pop     di
        or      ax,ax
        jne     find_dev_ready          ; ready
        pop     ax                      ; not ready
        jmp     find_dev_step

find_dev_skip:
        add     si,cx
        dec     si

find_dev_step:
        add     si,#0x0a                ; behind unit and the two far pointers
        jmp     find_dev_next

find_dev_end:
        cmp     byte ptr [boot_found],#0
        jne     find_dev_table
        pop     bp
        br      find_any_device         ; no such device

find_dev_ready:
        pop     word ptr [bp+4]         ; device name (offset)
        mov     [bp+6],cs
        mov     [bp+8],di               ; rest of the name = file name
        seg     cs
        les     bx,[si+6]               ; read routine
        seg     cs
        mov     cx,[si]                 ; unit
        pop     bp
        ret
        .byte   0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff  ; fill up to the next paragraph

;------------------------------------------------------------------------------
; No device given: take the first one that is ready
;------------------------------------------------------------------------------
find_any_device:
        push    bp
        mov     bp,sp
        mov     si,#dev_table

find_any_next:
        seg     cs
        mov     al,[si]
        cmp     al,#0xff
        jne     find_any_open
        br      err_no_device           ; no device ready

find_any_open:
        push    si
        cbw
        inc     si                      ; skip the name
        add     si,ax
        push    di
        push    si
        seg     cs
        push    word ptr [si]
        seg     cs
        callf   [si+2]
        pop     si
        pop     di
        or      ax,ax
        jne     find_any_ready
        pop     ax
        add     si,#0x0a
        jmp     find_any_next

find_any_ready:
        pop     word ptr [bp+4]
        mov     [bp+6],cs
        seg     cs
        les     bx,[si+6]
        seg     cs
        mov     cx,[si]
        pop     bp
        ret
