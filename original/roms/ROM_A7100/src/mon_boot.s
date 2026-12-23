;==============================================================================
; mon_boot.s - B command, boot routine, device table
;
; A7100 monitor/ACT ROM V1.1 (ZVE K2771.10), offset 0x0780 of segment F800
;==============================================================================

;------------------------------------------------------------------------------
; Command B[:device:][file name] - boot
; Without a device name the first ready drive of dev_table is used.
;------------------------------------------------------------------------------
cmd_b:
        call    skip_blanks             ; DL = first character that is not a blank
        push    word ptr [line_ptr]     ; start of the parameter

b_skip:
        call    at_end                  ; skip to the end of the command
        jb      b_param
        call    next_char               ; go to the next character (DL)
        jmp     b_skip

b_param:
        pop     bx
        push    ds                      ; ES:BX = parameter, ends with CR
        pop     es

;------------------------------------------------------------------------------
; Boot. ES:BX = device and file name, also entered from ACT
; 1. The driver reads the boot sector into the highest 6 KB of the RAM. 2. If
; its first byte is not 1, the sector is the bootstrap loader of BOS 1810 /
; MUTOS 1700 and is called. 3. First byte 1 = header of an SCP 1700 command
; file (code group): the monitor loads the system itself.
;------------------------------------------------------------------------------
boot:
        seg     cs
        mov     ss,[boot_sseg]          ; SS = 009D, SP = 80: stack at 009D0 to 00A4F
        mov     sp,#0x80
        push    es                      ; parameter pointer for boot_device
        push    bx
        xor     ax,ax
        push    ax                      ; room for the pointer to the device name
        push    ax
        call    find_device             ; returns ES:BX = read routine, CX = unit, AX = record size; on the stack
                                        ; the pointers to the device name and to the rest of the parameter (file
                                        ; name)
        push    es                      ; [bp+6] read routine, segment
        push    bx                      ; [bp+4] offset
        push    cx                      ; [bp+2] unit
        push    ax                      ; [bp+0] record size
        mov     bp,sp
        push    cx                      ; read routine: unit
        xor     ax,ax                   ; record number 0, 32 bits
        push    ax
        push    ax
        mov     dx,[act_ram_end]        ; end of the RAM as segment
        sub     dx,#0x0180              ; minus 6 KB = xC800
        push    dx                      ; buffer
        push    ax
        mov     [boot_ofs],ax
        mov     [boot_seg],dx
        callf   [bp+4]                  ; read the first record
        seg     cs
        mov     dx,[cfg_ppi_ctl]        ; enable NMI
        mov     al,#0x0f
        out     dx,al
        les     bx,[boot_ofs]
        seg     es
        cmp     byte ptr [bx],#1        ; type 1 = code group of an SCP command file?
        je      boot_scp
        sti
        callf   [boot_ofs]              ; no: start the bootstrap loader

        ; SCP 1700: header with type (byte), length and load address in paragraphs
boot_scp:
        mov     word ptr [boot_ofs],#0  ; start with IP = 0
        seg     es
        mov     ax,[0x0003]             ; load segment
        mov     [boot_seg],ax
        mov     cl,#4
        seg     es
        mov     ax,[0x0001]             ; length
        shl     ax,cl                   ; in bytes
        mov     [boot_len],ax
        sub     sp,#4                   ; local variables: [bp-4] load offset, [bp-2] record number
        mov     word ptr [bp-4],#0
        mov     word ptr [bp-2],#0

boot_scp_read:
        push    word ptr [bp+2]
        xor     ax,ax                   ; high word of the record number
        push    ax
        push    word ptr [bp-2]
        push    word ptr [boot_seg]
        push    word ptr [bp-4]
        callf   [bp+4]
        mov     ax,[bp-4]
        add     ax,[bp+0]               ; next offset
        cmp     word ptr [bp-2],#0      ; first record: remove the 128 bytes of the header
        jne     boot_scp_next
        sub     ax,#0x80
        mov     cx,ax
        mov     es,[boot_seg]
        xor     di,di
        mov     si,#0x80
        rep
        seg     es
        movsb                           ; move the rest down

boot_scp_next:
        mov     [bp-4],ax
        inc     word ptr [bp-2]
        cmp     ax,[boot_len]           ; everything loaded?
        jb      boot_scp_read
        callf   [boot_ofs]              ; start the system

boot_sseg:
        .word   0x009d                  ; stack segment while booting

;------------------------------------------------------------------------------
; Device table for B and for the ACT test STORAGE-DEVICES
; One entry: length and name, unit number, far pointer to the open routine,
; far pointer to the read routine. FF ends the table.
;------------------------------------------------------------------------------
dev_table:
        .byte   4
        .ascii  ":F0:"
        .word   0x0008                  ; unit number of the KES driver: 8 + drive
        .word   kes_open-KORG,KESSEG    ; open: unit -> AX = device granularity, 0 = not ready
        .word   kes_read-KORG,KESSEG    ; read one record

dev_f1:
        .byte   4                       ; length and name
        .ascii  ":F1:"
        .word   0x0009                  ; unit number of the KES driver: 8 + drive
        .word   kes_open-KORG,KESSEG    ; open: unit -> AX = device granularity, 0 = not ready
        .word   kes_read-KORG,KESSEG    ; read one record

dev_f2:
        .byte   4                       ; length and name
        .ascii  ":F2:"
        .word   0x000a                  ; unit number of the KES driver: 8 + drive
        .word   kes_open-KORG,KESSEG    ; open: unit -> AX = device granularity, 0 = not ready
        .word   kes_read-KORG,KESSEG    ; read one record

dev_f3:
        .byte   4                       ; length and name
        .ascii  ":F3:"
        .word   0x000b                  ; unit number of the KES driver: 8 + drive
        .word   kes_open-KORG,KESSEG    ; open: unit -> AX = device granularity, 0 = not ready
        .word   kes_read-KORG,KESSEG    ; read one record

        ; Device names that the KES driver returns after it has found out the type
        ; of the disk (see kes_open)
dev_table_end:
        .byte   0xff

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
        .byte   0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff  ; fill up to the next paragraph
