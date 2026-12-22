;==============================================================================
; kes.s - driver for the floppy/hard disk controller KES
;
; A7100 monitor/ACT ROM V1.1 (ZVE K2771.10), offset 0x50d0 of segment F800
;==============================================================================

;------------------------------------------------------------------------------
; Constants of the KES driver
; The KES K5170 (disk controller) is programmed like the Intel iSBC 215/218:
; wake-up port, channel control block (CCB), controller invocation block (CIB)
; and I/O parameter block (IOPB) in the RAM. It works as bus master and transfers
; bytes. The card AFS K5171 connects floppy disk drives, the AFP K5172 hard
; disks. All block formats: KES manual, sections 3.1.3 and 3.2.
; The driver has its own code segment KESSEG = FD0D; all its constants are
; addressed as "label-KORG".
;------------------------------------------------------------------------------
kes_wakeup:
        .word   0x0100                  ; wake-up port of channel 1 and segment of the wake-up block (port * 16)

kes_dev_code:
        .byte   0                       ; device code of the Winchester drives; + 1 = floppy 8 inch, + 3 = 5.25 inch

        ; Drive parameters until the label of the disk was read
kes_wini_param:
        .word   0x0100                  ; cylinders

kes_wini_heads:
        .byte   2,0,9                   ; fixed heads, removable heads, sectors
        .word   0x0400                  ; bytes per sector
        .byte   5                       ; alternate cylinders

kes_data_seg:
        .word   0x006f                  ; data segment of the driver

kes_code_seg:
        .word   0xfd0d

        ; Templates for CCB and CIB
kes_ccb_init:
        .byte   1,0xff                  ; CCB: always 1, busy flag
        .word   0x0014                  ; pointer to the CIB (at + 4)
        .word   0x006f
        .word   0x0000
        .byte   1,0                     ; always 1, 0
        .word   0x000e                  ; pointer to the control pointer
        .word   0x006f
        .word   0x0004                  ; control pointer, always 4
        .byte   0,0,0,0,0,0,0,0         ; CIB: status (+ 1), status semaphore (+ 3), + 4 to 7 always 0
        .word   0x0020                  ; pointer to the IOPB
        .word   0x006f
        .word   0x0000
        .word   0x0000

        ; Drive parameters of floppy disks: cylinders (2), fixed heads, removable
        ; heads, sectors, bytes per sector (2), last byte: bit 0 = 1: MFM, bits 1-3 step rate (0 = 12 ms), bits
        ; 4-7 head load time (0 = 40 ms)
kes_flop_param:
        .byte   0x4d,0,0,1,0x1a,0x80,0,0  ; 8 inch, 1 head, 26 * 128, FM
        .byte   0x4d,0,0,1,0x1a,0,1,1   ; 8 inch, 1 head, 26 * 256, MFM
        .byte   0x4d,0,0,2,0x1a,0x80,0,0  ; 8 inch, 2 heads, 26 * 128, FM
        .byte   0x4d,0,0,2,0x1a,0,1,1   ; 8 inch, 2 heads, 26 * 256, MFM
        .byte   0x50,0,0,1,9,0,1,0      ; 5.25 inch, 1 head, 9 * 256, FM
        .byte   0x50,0,0,1,0x10,0,1,1   ; 5.25 inch, 1 head, 16 * 256, MFM

kes_flop_read:
        .byte   0x50,0,0,2,9,0,1,0      ; parameters of the last 5.25 inch formats
        .byte   0x50,0,0,2,0x10,0,1,1   ; 5.25 inch, 2 heads, 16 * 256, MFM

kes_track0:
        .word   0x001a                  ; number of 256 byte records in track 0 (128 byte sectors, FM), same order
        .word   0x000d
        .word   0x001a
        .word   0x000d
        .word   0x0008
        .word   0x0008
        .word   0x0008
        .word   0x0008

txt_bad_read:
        .byte   0x0d,0x0a
        .asciz  "*Bad Read operation*"

;------------------------------------------------------------------------------
; Print the text KESSEG:SI with the far entry of the monitor
;------------------------------------------------------------------------------
kes_print:
        push    ax
        cld

kes_print_loop:
        seg     cs
        lodsb
        or      al,al
        je      kes_print_end
        push    ax
        callf   svc_co,ROMSEG
        jmp     kes_print_loop

kes_print_end:
        pop     ax
        ret

;------------------------------------------------------------------------------
; Start the IOPB and wait for the end. ZF = 1: no error
; The KES sends a status only if the semaphore is 0. It can also report "disk
; changed" (bit 2) at any time; such a status without bit 0 is skipped here.
; Modifier bit 0 is not set, so the KES also requests IR5 after each operation.
;------------------------------------------------------------------------------
kes_command:
        push    cx
        mov     byte ptr [kes_sem_status],#0  ; clear the status semaphore
        seg     cs
        mov     dx,[kes_wakeup-KORG]
        mov     al,#1                   ; start the controller
        out     dx,al
        cmp     byte ptr [kes_no_wait],#0xff  ; test mode: do not wait
        je      kes_cmd_end
        mul     al,al                   ; delay

kes_cmd_wait:
        test    byte ptr [kes_sem_status],#1
        je      kes_cmd_wait            ; wait for the status
        mov     cx,#0x1e

kes_cmd_delay:
        mul     al,al
        loop    kes_cmd_delay
        mov     al,[kes_op_status]      ; status
        mov     byte ptr [kes_sem_status],#0
        test    al,#1                   ; operation complete?
        je      kes_cmd_wait
        test    al,#0xc0                ; error bits

kes_cmd_end:
        pop     cx
        ret

;------------------------------------------------------------------------------
; Set the drive parameters: copy 8 bytes from KESSEG:SI and execute function 0
; (initialize)
;------------------------------------------------------------------------------
kes_set_param:
        push    ax
        push    cx
        push    dx
        push    ds
        seg     cs
        mov     ds,[kes_code_seg-KORG]
        lea     di,[kes_param]
        seg     cs
        mov     es,[kes_data_seg-KORG]
        mov     cx,#4
        rep
        movsw
        pop     ds
        mov     word ptr [kes_iopb_buf],#kes_param
        mov     [kes_iopb_buf+2],ds
        mov     byte ptr [kes_iopb_func],#0  ; function 0: initialize
        call    kes_command             ; execute it
        pop     dx
        pop     cx
        pop     ax
        ret

;------------------------------------------------------------------------------
; Convert a record number DX:AX for a floppy disk whose track 0 has another
; format
; Track 0 has 26 or 16 sectors with 128 bytes in FM. The drive parameters are
; changed when the access goes from or to track 0.
;------------------------------------------------------------------------------
kes_track0_calc:
        mov     bl,[kes_lab_flags]
        test    bl,#1                   ; no valid label
        je      kes_track0_end
        test    bl,#0x0a                ; 8 inch FM disk: all tracks are equal
        je      kes_track0_end
        and     bl,#0x0e
        mov     bh,#0
        mov     cl,[kes_track0_state]
        seg     cs
        cmp     ax,[bx+w_kes_track0]    ; record in track 0?
        jb      kes_in_track0
        seg     cs
        mov     ch,[bx+w_kes_track0]
        or      cl,cl                   ; parameters are already those of the other tracks
        jne     kes_behind_track0
        not     byte ptr [kes_track0_state]
        mov     cl,#2                   ; index * 4 = 8 bytes per entry
        shl     bx,cl
        lea     si,[bx+w_kes_flop_param]
        call    kes_set_param           ; set the drive parameters

kes_behind_track0:
        mov     bl,[kes_par_sect]
        sub     bl,ch                   ; skip the records which are missing in track 0
        mov     bh,#0
        add     ax,bx
        jmp     kes_track0_end

kes_in_track0:
        or      cl,cl
        je      kes_double
        not     byte ptr [kes_track0_state]  ; parameters of track 0
        lea     si,[kes_flop_param-KORG]
        call    kes_set_param           ; set the drive parameters

kes_double:
        shl     ax,#1                   ; 256 bytes = 2 sectors
        rol     dx,#1

kes_track0_end:
        ret

;------------------------------------------------------------------------------
; Reset the controller and give it the addresses of the control blocks. ZF =
; 1: it answered
; After a reset the first start command makes the KES read the wake-up block and
; keep the pointer to the CCB. It clears the busy flag when it is idle again.
;------------------------------------------------------------------------------
kes_reset:
        seg     cs
        mov     dx,[kes_wakeup-KORG]
        mov     al,#2                   ; reset on
        out     dx,al
        mov     al,#0                   ; reset off
        out     dx,al
        seg     cs                      ; wake-up block at 0100:0000 (physical 01000)
        mov     es,[kes_wakeup-KORG]
        seg     es
        mov     word ptr [0],#1         ; always 1
        seg     es
        mov     word ptr [0x0002],#0    ; pointer to the CCB
        seg     es
        mov     [0x0004],ds
        lea     si,[kes_ccb_init-KORG]  ; copy CCB and CIB
        seg     cs
        mov     ds,[kes_code_seg-KORG]
        lea     di,[kes_ccb]
        seg     cs
        mov     es,[kes_data_seg-KORG]
        mov     cx,#0x10
        rep
        movsw
        seg     cs                      ; clear the IOPB and the parameters
        mov     ds,[kes_data_seg-KORG]
        xor     ax,ax
        mov     cx,#0x13
        rep
        stosw
        mov     al,#1                   ; start: the controller reads the blocks
        out     dx,al
        mov     cx,#0xc8                ; time-out

kes_reset_wait:
        mul     al,al
        test    byte ptr [kes_ccb+1],#1 ; busy flag of the CCB gets 0
        je      kes_reset_end
        loop    kes_reset_wait

kes_reset_end:
        ret

;------------------------------------------------------------------------------
; Open a device (far, KESSEG:01B9)
; In: unit (word on the stack, removed): 0-3 Winchester (fixed heads), 4-7
; Winchester (removable heads), 8-11 floppy disks. Out: AX = block size, 0 =
; not ready. The driver tries the formats, reads the volume label (iRMX
; format) and sets the drive parameters from it. For floppy disks the pointer
; to the device name in the caller's frame is replaced.
;------------------------------------------------------------------------------
kes_open:
        push    bp
        mov     bp,sp
        push    ds
        seg     cs
        mov     ds,[kes_data_seg-KORG]
        mov     byte ptr [kes_no_wait],#0
        call    kes_reset
        je      kes_open_1

kes_open_failed:
        xor     ax,ax
        br      kes_open_end

kes_open_1:
        mov     word ptr [kes_iopb_buf],#kes_param
        mov     [kes_iopb_buf+2],ds
        seg     cs
        mov     al,[kes_dev_code-KORG]
        xor     ah,ah
        mov     [kes_iopb_dev],ax
        mov     al,[bp+6]
        seg     cs                      ; number of fixed heads
        mov     ah,[kes_wini_heads-KORG]
        cmp     al,#4                   ; units 4-7: removable part of a Winchester drive
        jb      kes_open_wini
        add     al,#0x0c                ; bit 4 = 1: removable medium, units 10H to 13H
        seg     cs                      ; number of removable heads
        mov     ah,[kes_wini_heads+1-KORG]
        cmp     al,#0x14                ; units 8-11: floppy disk
        jnb     kes_open_floppy

kes_open_wini:
        lea     si,[kes_wini_param-KORG]
        jmp     kes_open_unit

kes_open_floppy:
        sub     al,#4                   ; drive 0-3 with bit 4
        mov     ah,#1
        add     word ptr [kes_iopb_dev],#3  ; device code 3: floppy disk 5.25 inch
        lea     si,[kes_flop_param-KORG]

kes_open_unit:
        mov     [kes_iopb_unit],al
        mov     [kes_heads],ah
        call    kes_set_param           ; set the drive parameters

kes_open_error:
        jne     kes_open_failed
        test    word ptr [kes_iopb_dev],#1  ; floppy disk?
        je      kes_open_try
        inc     byte ptr [kes_iopb_sect]  ; sectors are counted from 1
        or      byte ptr [kes_iopb_mod],#2  ; modifier bit 1: no retries by the controller
        mov     cx,#3                   ; 3 attempts

kes_open_try:
        mov     byte ptr [kes_iopb_func],#4  ; function 4: read
        mov     word ptr [kes_iopb_count],#0x80  ; the first 128 bytes
        mov     word ptr [kes_iopb_buf],#kes_sector
        mov     [kes_iopb_buf+2],ds
        call    kes_command             ; execute it
        je      kes_open_label          ; data are read
        sub     byte ptr [kes_iopb_dev],#2  ; device code 1: floppy disk 8 inch
        lea     si,[kes_flop_param-KORG]
        call    kes_set_param           ; set the drive parameters

kes_open_error2:
        jne     kes_open_error
        mov     byte ptr [kes_iopb_func],#4
        mov     word ptr [kes_iopb_count],#0x80
        mov     word ptr [kes_iopb_buf],#kes_sector
        mov     [kes_iopb_buf+2],ds
        call    kes_command             ; execute it
        je      kes_open_label
        add     byte ptr [kes_iopb_dev],#2  ; 5.25 inch again
        lea     si,[kes_flop_param-KORG]
        call    kes_set_param           ; set the drive parameters
        jne     kes_open_error2
        loop    kes_open_try
        br      kes_open_failed

kes_open_label:
        and     byte ptr [kes_iopb_mod],#0xfd  ; with retries again
        cmp     byte ptr [kes_sector],#1  ; sector with a mark
        je      kes_label_copy
        mov     word ptr [kes_iopb_count],#0x0200
        call    kes_command             ; execute it
        jne     kes_open_error2
        jmp     kes_open_type

kes_label_copy:
        push    ds
        pop     es
        lea     si,[kes_sector+11]      ; copy the volume label
        lea     di,[kes_lab_flags]
        mov     cx,#0x2e
        cld
        rep
        movsb

kes_open_type:
        test    word ptr [kes_iopb_dev],#1
        jne     kes_open_flop2
        cmp     word ptr [kes_lab_wini],#0  ; parameters in the label?
        je      kes_open_nolabel
        mov     word ptr [kes_iopb_buf],#kes_lab_wini  ; set these parameters
        mov     byte ptr [kes_iopb_func],#0
        call    kes_command             ; execute it
        jne     kes_open_error2
        mov     al,[kes_lab_sect]
        mov     [kes_par_sect],al
        mov     al,[bp+6]
        mov     ah,[kes_lab_fixed]      ; fixed heads
        cmp     al,#4
        jb      kes_open_heads
        add     al,#0x0c
        mov     ah,[kes_lab_remov]      ; removable heads

kes_open_heads:
        mov     [kes_heads],ah
        mov     ax,[kes_lab_gran]       ; block size
        br      kes_open_ok

kes_open_flop2:
        mov     byte ptr [kes_track0_state],#0
        test    byte ptr [kes_lab_flags],#1  ; valid label?
        jne     kes_open_flags

kes_open_nolabel:
        mov     ax,[kes_par_bytes]      ; block size = sector size
        jmp     kes_open_ok

kes_open_flags:
        mov     ax,[kes_lab_gran]
        test    byte ptr [kes_lab_flags],#8  ; 5.25 inch
        jne     kes_open_mini
        test    byte ptr [kes_lab_flags],#2  ; density
        jne     kes_open_mfm
        test    word ptr [bp+6],#1
        jne     kes_name_1
        mov     word ptr [bp+12],#name_wf2
        jmp     kes_open_ok

kes_name_1:
        mov     word ptr [bp+12],#name_wf3
        jmp     kes_open_ok

kes_open_mfm:
        test    word ptr [bp+6],#1
        jne     kes_name_3
        mov     word ptr [bp+12],#name_wfd2
        jmp     kes_open_ok

kes_name_3:
        mov     word ptr [bp+12],#name_wfd3
        jmp     kes_open_ok

kes_open_mini:
        test    byte ptr [kes_lab_flags],#4  ; number of sides
        je      kes_open_ok
        inc     byte ptr [kes_heads]
        lea     si,[kes_flop_param+16-KORG]
        call    kes_set_param           ; set the drive parameters
        test    word ptr [bp+6],#3
        jne     kes_name_f1
        mov     word ptr [bp+12],#name_fd0
        jmp     kes_open_ok

kes_name_f1:
        test    word ptr [bp+6],#2
        jne     kes_name_f2
        mov     word ptr [bp+12],#name_fd1
        jmp     kes_open_ok

kes_name_f2:
        test    word ptr [bp+6],#1
        jne     kes_name_f3
        mov     word ptr [bp+12],#name_fd2
        jmp     kes_open_ok

kes_name_f3:
        mov     word ptr [bp+12],#name_fd3

kes_open_ok:
        mov     [kes_iopb_count],ax     ; number of bytes for one read operation

kes_open_end:
        pop     ds
        pop     bp
        retf    #2

;------------------------------------------------------------------------------
; Read one block (far, KESSEG:0381)
; In: on the stack the block number (double word) and the far address of the
; buffer, all removed. 5 attempts, then error message and INT 3.
;------------------------------------------------------------------------------
kes_read:
        push    bp
        mov     bp,sp
        push    ds
        seg     cs
        mov     ds,[kes_data_seg-KORG]
        mov     ax,[bp+10]              ; block number DX:AX
        mov     dx,[bp+12]
        call    kes_track0_calc
        mov     bl,[kes_par_sect]       ; sectors per track
        xor     bh,bh
        div     bx                      ; AX = track, DX = sector
        push    dx
        xor     dx,dx
        mov     bl,[kes_heads]
        div     bx                      ; AX = cylinder, DX = head
        mov     [kes_iopb_cyl],ax
        mov     [kes_iopb_head],dl
        pop     ax
        test    byte ptr [kes_iopb_dev],#1  ; floppy disk: sectors are counted from 1
        je      kes_read_sector
        inc     al

kes_read_sector:
        mov     [kes_iopb_sect],al
        les     bx,[bp+6]
        mov     [kes_iopb_buf],bx
        mov     [kes_iopb_buf+2],es
        mov     byte ptr [kes_iopb_func],#4  ; function 4: read
        mov     cx,#5                   ; attempts; the KES itself repeats a bad read, too

kes_read_try:
        call    kes_command             ; execute it
        je      kes_read_ok
        loop    kes_read_try
        push    si
        lea     si,[txt_bad_read-KORG]
        call    kes_print
        pop     si
        int     #3                      ; to the monitor

kes_read_ok:
        pop     ds
        pop     bp
        retf    #10
        .byte   0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff  ; fill up to the next paragraph

;------------------------------------------------------------------------------
; AL = FF: drive not ready (far). Function 1: transfer the error status of the
; last operation
;------------------------------------------------------------------------------
kes_not_ready:
        push    bp
        mov     bp,sp
        push    ds
        seg     cs
        mov     ds,[kes_data_seg-KORG]
        mov     byte ptr [kes_iopb_func],#1
        mov     word ptr [kes_iopb_buf],#kes_status_buf
        mov     [kes_iopb_buf+2],ds
        call    kes_command             ; execute it
        mov     ax,[kes_status_buf]
        test    ax,#0x4000              ; hard error byte 1, bit 6: drive not ready or no index pulse
        je      kes_ready
        mov     al,#0xff
        jmp     kes_not_ready_end

kes_ready:
        mov     al,#0

kes_not_ready_end:
        pop     ds
        pop     bp
        retf
        .byte   0xff,0xff,0xff,0xff     ; fill up to the next paragraph

;------------------------------------------------------------------------------
; Test of a Winchester drive (far). AL = FF: no error. Function 0F
; (diagnostic) with modifier 0: check the diagnostic track, the last track of
; head 0
;------------------------------------------------------------------------------
kes_drive_test:
        push    bp
        mov     bp,sp
        push    ds
        seg     cs
        mov     ds,[kes_data_seg-KORG]
        mov     byte ptr [kes_iopb_func],#0x0f
        mov     word ptr [kes_iopb_mod],#0
        call    kes_command             ; execute it
        jne     kes_drive_bad
        mov     al,#0xff
        jmp     kes_drive_end

kes_drive_bad:
        mov     al,#0

kes_drive_end:
        pop     ds
        pop     bp
        retf
        .byte   0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff  ; fill up to the next paragraph

;------------------------------------------------------------------------------
; Start the IOPB and wait for the end with time-out. ZF = 1: no error; AL =
; FF: time-out
;------------------------------------------------------------------------------
kes_command_to:
        push    cx
        push    dx
        mov     byte ptr [kes_sem_status],#0
        seg     cs
        mov     dx,[kes_wakeup-KORG]
        mov     al,#1
        out     dx,al

kes_cto_start:
        mov     cx,#0xc350

kes_cto_wait:
        mul     al,al
        test    byte ptr [kes_sem_status],#1
        jne     kes_cto_status
        loop    kes_cto_wait
        mov     al,#0xff
        jmp     kes_cto_end

kes_cto_status:
        mov     al,[kes_op_status]
        mov     byte ptr [kes_sem_status],#0
        test    al,#1
        je      kes_cto_start

kes_cto_end:
        test    al,#0xc0
        pop     dx
        pop     cx
        ret

;------------------------------------------------------------------------------
; Reset the controller (far). ZF = 1: it answered
;------------------------------------------------------------------------------
kes_reset_far:
        push    bp
        mov     bp,sp
        push    ds
        seg     cs
        mov     ds,[kes_data_seg-KORG]
        mov     byte ptr [kes_no_wait],#0
        call    kes_reset
        pop     ds
        pop     bp
        retf

;------------------------------------------------------------------------------
; Execute a part of the self test of the controller (far)
; In: on the stack the mask for the modifier (selects the part: 0100 PROM, 0400
; SRAM, 0800 CTC, 1000 DMA; needs device code 0 and drive 0) and the offset
; of the error code in the status buffer, both removed. ZF = 1 and AX = 0: no
; error, else AX = error code, FFFF = time-out.
;------------------------------------------------------------------------------
kes_diagnose:
        push    bp
        mov     bp,sp
        push    ds
        seg     cs
        mov     ds,[kes_data_seg-KORG]
        mov     byte ptr [kes_iopb_func],#0x0f  ; function 0F: diagnostic
        mov     ax,[bp+8]
        or      [kes_iopb_mod],ax
        mov     dx,ax
        call    kes_command_to          ; execute it
        jne     kes_diag_error          ; error
        xor     ax,ax
        jmp     kes_diag_end

kes_diag_error:
        cmp     al,#0xff                ; time-out?
        jne     kes_diag_status
        cbw                             ; AX = FFFF
        jmp     kes_diag_end

kes_diag_status:
        mov     byte ptr [kes_iopb_func],#1  ; function 1: transfer status
        mov     di,#kes_status_buf
        mov     [kes_iopb_buf],di
        mov     [kes_iopb_buf+2],ds
        call    kes_command_to          ; execute it
        je      kes_diag_code
        mov     ax,#0xffff
        jmp     kes_diag_end

kes_diag_code:
        mov     bx,[bp+6]
        mov     ax,[bx+di]              ; error code

kes_diag_end:
        not     dx                      ; modifier back
        and     [kes_iopb_mod],dx
        or      ax,ax
        pop     ds
        pop     bp
        retf    #4

;------------------------------------------------------------------------------
; Clear the interrupt request of the controller (far)
;------------------------------------------------------------------------------
kes_int_clear:
        push    ds
        seg     cs
        mov     ds,[kes_data_seg-KORG]
        seg     cs
        mov     dx,[kes_wakeup-KORG]
        xor     al,al
        out     dx,al
        pop     ds
        retf

;------------------------------------------------------------------------------
; Read the status (far). The modifier is 0, so the controller requests an
; interrupt at the end. ZF = 1: no error
;------------------------------------------------------------------------------
kes_status_int:
        push    ds
        seg     cs
        mov     ds,[kes_data_seg-KORG]
        mov     byte ptr [kes_iopb_func],#1
        mov     word ptr [kes_iopb_buf],#kes_status_buf
        mov     [kes_iopb_buf+2],ds
        call    kes_command_to          ; execute it
        pop     ds
        retf

;------------------------------------------------------------------------------
; Transfer between the RAM and the buffer of the controller (far)
; In: on the stack segment and offset of the buffer, direction (FFFF = to the
; controller, 0 = from the controller) and number of bytes, all removed. ZF =
; 1: no error
;------------------------------------------------------------------------------
kes_buffer_io:
        push    bp
        mov     bp,sp
        push    ds
        seg     cs
        mov     ds,[kes_data_seg-KORG]
        mov     byte ptr [kes_iopb_func],#0x0e  ; function 0E: buffer I/O
        mov     word ptr [kes_iopb_cyl],#0x2100  ; address in the SRAM of the KES, data buffer (2100-333F)
        mov     ax,[bp+6]
        mov     [kes_iopb_count],ax
        mov     ax,[bp+8]
        mov     [kes_iopb_head],al      ; direction: FF = to the KES, 0 = from the KES
        mov     ax,[bp+10]
        mov     [kes_iopb_buf],ax
        mov     ax,[bp+12]
        mov     [kes_iopb_buf+2],ax
        call    kes_command_to          ; execute it
        pop     ds
        pop     bp
        retf    #8
