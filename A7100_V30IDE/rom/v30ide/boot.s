;==============================================================================
; boot.s - boot routine for floppy disks and IDE devices
;
; Order of the devices: floppy drives :F0: to :F3:, IDE devices :I0: and :I1:.
; - Automatic start behind the ACT: the first floppy with a boot label. Without one it takes the IDE devices, but first
;   it waits 3 s for a key.
; - Command B or B name: the same without waiting.
; - Command B :device: or B :device:name: only this device. A floppy is started also without a boot label.
; A system on a floppy gets the parameter as with the original ROM. From IDE devices the ROM itself loads the MUTOS
; kernel "name", see loader.s.
;==============================================================================
BOOT_STACK = 0x009d             ; stack segment while a system is loaded, SP = 80: 009D0 to 00A4F, as in the original

;------------------------------------------------------------------------------
; Command B of the monitor
;------------------------------------------------------------------------------
boot_command:
        call    skip_blanks             ; DL = first character that is not a blank
        push    word ptr [line_ptr]     ; the parameter ends with CR, ";" or ">"

boot_command_skip:
        call    at_end
        jb      boot_command_end
        call    next_char
        jmp     boot_command_skip

boot_command_end:
        call    new_line
        mov     byte ptr [act_column],#1
        mov     byte ptr [boot_auto],#0
        pop     bx
        xor     ax,ax
        mov     es,ax
        jmp     boot

;------------------------------------------------------------------------------
; Automatic start behind the ACT. The key "T" selects the name "test"
;------------------------------------------------------------------------------
boot_automatic:
        mov     byte ptr [boot_auto],#1
        cmp     byte ptr [act_key],#'T
        je      boot_automatic_test
        call    act_print
        .ascii  "A C T  SUCCESSFUL...NOW BOOTING SYSTEM"
        .byte   0x0d,0
        xor     bx,bx                   ; no parameter: 0000:0000, as with the original ROM
        mov     es,bx
        jmp     boot

boot_automatic_test:
        call    act_print
        .ascii  'A C T  SUCCESSFUL...NOW BOOTING A SYSTEM called "TEST"'
        .byte   0x0d,0
        mov     bx,#txt_boot_test
        push    cs
        pop     es

;------------------------------------------------------------------------------
; Boot. ES:BX = parameter
;------------------------------------------------------------------------------
boot:
        cli
        cld
        xor     ax,ax
        mov     ss,ax
        mov     sp,#act_stack
        mov     al,#0xff                ; no device
        mov     cx,es
        or      cx,bx
        je      boot_param_ready
        seg     es
        cmp     byte ptr [bx],#':
        jne     boot_param_ready
        xor     al,al                   ; search the device

boot_device:
        call    dev_name
        inc     si
        mov     di,bx
        mov     cx,#4

boot_device_compare:
        seg     cs
        mov     ah,[si]
        seg     es
        mov     dl,[di]
        cmp     dl,#'a                  ; capital letter
        jb      boot_device_equal
        sub     dl,#0x20

boot_device_equal:
        inc     si
        inc     di
        cmp     ah,dl
        loope   boot_device_compare
        je      boot_device_found
        inc     ax
        cmp     al,#DEV_NUMBER
        jb      boot_device
        call    act_print
        .ascii  "UNKNOWN DEVICE"
        .byte   0x0d,0
        br      boot_failed

boot_device_found:
        mov     bx,di

boot_param_ready:
        mov     [boot_param],bx         ; rest of the parameter
        mov     [boot_param+2],es
        push    ax
        call    kernel_name
        pop     ax
        cmp     al,#0xff
        je      boot_search
        cmp     al,#DEV_FLOPPIES
        jb      boot_one_floppy
        call    boot_find_ide
        mov     bl,al
        lea     cx,[bx-DEV_FLOPPIES]
        mov     al,#1
        shl     al,cl
        and     [ide_state],al          ; only this device
        je      boot_not_ready
        br      boot_ide

boot_one_floppy:
        push    ax
        call    floppy_open
        pop     bx
        or      ax,ax
        je      boot_not_ready
        br      boot_floppy

boot_not_ready:
        mov     al,bl
        call    dev_print
        call    act_print
        .ascii  " NOT READY"
        .byte   0x0d,0
        br      boot_failed

;------------------------------------------------------------------------------
; Search a floppy with a boot label. After the ACT it is known which ones are there
;------------------------------------------------------------------------------
boot_search:
        mov     bh,#0x0f
        cmp     byte ptr [boot_auto],#0
        je      boot_search_all
        mov     bh,[dev_boot]

boot_search_all:
        mov     bl,#0

boot_search_next:
        shr     bh,#1
        jnb     boot_search_other
        push    bx
        mov     al,bl
        call    floppy_open
        pop     bx
        or      ax,ax
        je      boot_search_other
        call    floppy_label
        jb      boot_search_other
        br      boot_floppy

boot_search_other:
        inc     bx
        cmp     bl,#DEV_FLOPPIES
        jne     boot_search_next

;------------------------------------------------------------------------------
; No floppy: IDE devices
;------------------------------------------------------------------------------
        call    boot_find_ide
        cmp     byte ptr [boot_auto],#0
        je      boot_ide
        call    act_print
        .asciz  "NO BOOT FLOPPY. BOOTING FROM IDE, ANY KEY = MONITOR: "
        in      al,#USART_DATA          ; forget older keys
        pause
        in      al,#USART_DATA
        mov     bl,#T_IDE_BOOT

boot_wait_second:
        mov     al,bl
        call    act_hex4
        mov     ax,#1000
        call    time_set

boot_wait_key:
        in      al,#USART_CTL
        test    al,#0x42                ; character or BREAK
        jne     boot_wait_stop
        call    time_over
        jnb     boot_wait_key
        mov     al,#8
        call    act_putc
        dec     bl
        jne     boot_wait_second
        mov     al,#'0
        call    act_putc
        call    act_newline

boot_ide:
        mov     al,#DEV_FLOPPIES

boot_ide_next:
        shr     byte ptr [ide_state],#1
        jnb     boot_ide_other
        push    ax
        call    kernel_boot             ; comes back only after an error
        pop     ax

boot_ide_other:
        inc     ax
        cmp     al,#DEV_NUMBER
        jne     boot_ide_next

;------------------------------------------------------------------------------
; Nothing to boot, a message has been printed
;------------------------------------------------------------------------------
boot_failed:
        cmp     byte ptr [boot_auto],#0
        jne     boot_wait_monitor
        mov     sp,#mon_stack
        br      cmd_line

boot_wait_stop:
        call    act_newline

boot_wait_monitor:
        br      mon_start

;------------------------------------------------------------------------------
; Look for IDE devices. Without one: message and end. Keep AL
;------------------------------------------------------------------------------
boot_find_ide:
        push    ax
        mov     byte ptr [ide_state],#0
        cmp     byte ptr [cpu_v30],#0
        je      boot_find_none          ; the 8086 does not know INSW
        call    ide_present
        jb      boot_find_none
        call    ide_reset
        cmp     byte ptr [ide_state],#0
        je      boot_find_none
        pop     ax
        ret

boot_find_none:
        pop     ax
        pop     ax                      ; return address
        call    act_print
        .ascii  "NO DEVICE READY"
        .byte   0x0d,0
        jmp     boot_failed

;------------------------------------------------------------------------------
; Load the first block of the floppy in drive BL, which has just been opened, and start it
; AX = size of a block, CX = name of the device
; The first block goes to the highest 6 KByte of the RAM. If its first byte is not 1, it is the loader of a system and
; gets this stack: return address, size of a block, unit, far address of the read routine, far address of the name of
; the device, far address of the parameter. First byte 1: header of a program file of SCP 1700 or CP/K (code group with
; its length and load address in paragraphs). The ROM loads this file itself.
;------------------------------------------------------------------------------
boot_floppy:
        push    ax
        call    act_print
        .asciz  "BOOTING FROM "
        mov     al,bl
        call    dev_print
        call    act_newline
        pop     ax
        mov     bh,#0
        add     bx,#KES_FLOPPY          ; unit
        mov     dx,#BOOT_STACK
        mov     ss,dx
        mov     sp,#0x80
        push    word ptr [boot_param+2]
        push    word ptr [boot_param]
        push    cs
        push    cx
        mov     dx,#KESSEG              ; [bp+4] read routine, address as in the original ROM
        push    dx
        mov     dx,#kes_read_entry-KORG
        push    dx
        push    bx                      ; [bp+2] unit
        push    ax                      ; [bp+0] size of a block
        mov     bp,sp
        mov     ax,[act_ram_end]
        sub     ax,#0x0180
        mov     [boot_seg],ax
        mov     word ptr [boot_ofs],#0
        sub     sp,#4                   ; [bp-4] offset for the next block, [bp-2] its number
        mov     word ptr [bp-4],#0
        mov     word ptr [bp-2],#0
        call    boot_read
        call    nmi_enable
        les     bx,[boot_ofs]
        seg     es
        cmp     byte ptr [bx],#1
        je      boot_scp
        mov     sp,bp
        sti
        callf   [boot_ofs]              ; start the loader
        br      mon_start               ; if it comes back

boot_scp:
        seg     es
        mov     ax,[bx+3]               ; load segment
        mov     [boot_seg],ax
        seg     es
        mov     ax,[bx+1]               ; length
        mov     cl,#4
        shl     ax,cl                   ; in bytes
        mov     [boot_len],ax

boot_scp_next:
        call    boot_read
        mov     ax,[bp-4]
        add     ax,[bp+0]
        cmp     word ptr [bp-2],#0
        jne     boot_scp_stored
        sub     ax,#0x80                ; first block: remove the header, 128 bytes
        mov     cx,ax
        push    ds
        mov     ds,[boot_seg]
        push    ds
        pop     es
        mov     si,#0x80
        xor     di,di
        rep
        movsb
        pop     ds

boot_scp_stored:
        mov     [bp-4],ax
        inc     word ptr [bp-2]
        cmp     ax,[boot_len]
        jb      boot_scp_next
        callf   [boot_ofs]              ; start the system
        br      mon_start

boot_read:                              ; read the block [bp-2] to [boot_seg]:[bp-4]
        push    word ptr [bp+2]
        xor     ax,ax
        push    ax
        push    word ptr [bp-2]
        push    word ptr [boot_seg]
        push    word ptr [bp-4]
        callf   [bp+4]
        ret

txt_boot_test:
        .ascii  "test"
        .byte   0x0d,0x0a,0
