;==============================================================================
; kes.s - driver for floppy disks at the disk controller KES K5170
;
; The KES is programmed like the Intel iSBC 215/218: wake-up port, channel control block (CCB), controller invocation
; block (CIB) and I/O parameter block (IOPB) in the RAM. It works as bus master and transfers bytes. All block
; formats: KES manual, sections 3.1.3 and 3.2.
;
; The driver gives the KES the same commands in the same order as the original ROM, with the same variables in segment
; 006F (equ.s). Loaders of operating systems call kes_read and use the variables. New are only the waits:
; - All of them are measured with timer 1. The original counts instructions. At 15 MHz it waits 1.08 ms for the end of
;   a reset, but the KES needs 1.10 ms, so the original finds no drive (floppy-images/src/measure/README.md).
; - A command that never ends gives an error. The original waits for ever.
; - The next command waits for BUSY = 0.
; Not taken over: Winchester disks (units 0 to 7). The original has code for them, but no name in its device table.
;
; The far entries kes_open and kes_read change all registers except for BP, DS and SS:SP, like the original.
;==============================================================================
KES_DATA = 0x006f               ; segment of the variables
KES_WAKEUP = 0x0100             ; segment of the wake-up block, fixed by the KES
KES_FLOPPY = 8                  ; unit numbers from here on: floppy disks

;------------------------------------------------------------------------------
; Entry points at the addresses of the original driver, FD0D:01B9 and FD0D:0381
;------------------------------------------------------------------------------
        .org    KORG+0x01b9
kes_open_entry:
        jmpf    kes_open,ROMSEG

;------------------------------------------------------------------------------
; Tables
;------------------------------------------------------------------------------
kes_blocks:                             ; CCB, CIB
        .byte   1,0xff                  ; CCB: always 1, BUSY
        .word   0x0014,KES_DATA         ; pointer to the CIB (at + 4)
        .word   0
        .byte   1,0                     ; always 1, 0
        .word   0x000e,KES_DATA         ; pointer to the control pointer
        .word   0x0004                  ; control pointer, always 4
        .byte   0,0,0,0,0,0,0,0         ; CIB: status (+ 1), status semaphore (+ 3), + 4 to 7 always 0
        .word   kes_iopb,KES_DATA       ; pointer to the IOPB
        .word   0,0

        ; Drive parameters: cylinders (2), fixed heads, removable heads, sectors, bytes per sector (2), last byte:
        ; bit 0 = 1: MFM, bits 1-3 step rate (0 = 12 ms), bits 4-7 head load time (0 = 40 ms)
kes_flop_param:
        .byte   0x4d,0,0,1,0x1a,0x80,0,0  ; 8 inch, 1 head, 26 * 128, FM
        .byte   0x4d,0,0,1,0x1a,0,1,1   ; 8 inch, 1 head, 26 * 256, MFM
        .byte   0x4d,0,0,2,0x1a,0x80,0,0  ; 8 inch, 2 heads, 26 * 128, FM
        .byte   0x4d,0,0,2,0x1a,0,1,1   ; 8 inch, 2 heads, 26 * 256, MFM
        .byte   0x50,0,0,1,9,0,1,0      ; 5.25 inch, 1 head, 9 * 256, FM
        .byte   0x50,0,0,1,0x10,0,1,1   ; 5.25 inch, 1 head, 16 * 256, MFM
        .byte   0x50,0,0,2,9,0,1,0      ; 5.25 inch, 2 heads, 9 * 256, FM
        .byte   0x50,0,0,2,0x10,0,1,1   ; 5.25 inch, 2 heads, 16 * 256, MFM

        ; Number of blocks in track 0 (sectors with 128 bytes, FM) for the same formats. A block has 256 bytes
kes_track0:
        .word   26,13,26,13,8,8,8,8

        ; Names of the devices with 8 inch disks: FM drive 2, 3, MFM drive 2, 3. 5.25 inch: drives 0 to 3
kes_names:
        .word   name_wf2,name_wf3,name_wfd2,name_wfd3
        .word   name_fd0,name_fd1,name_fd2,name_fd3

txt_bad_read:
        .byte   0x0d,0x0a
        .asciz  "*Bad Read operation*"

;------------------------------------------------------------------------------
; Print the text CS:SI with the character output for user programs
;------------------------------------------------------------------------------
kes_print:
        seg     cs
        lodsb
        or      al,al
        je      kes_print_end
        push    ax
        callf   svc_co,ROMSEG
        jmp     kes_print

kes_print_end:
        ret

;------------------------------------------------------------------------------
; Wait until BUSY is 0, at most AX milliseconds. CF = 1: time is over
;------------------------------------------------------------------------------
kes_idle:
        call    time_set

kes_idle_loop:
        test    byte ptr [kes_ccb+1],#1 ; CF = 0
        je      kes_idle_end
        call    time_over
        jnb     kes_idle_loop

kes_idle_end:
        ret

;------------------------------------------------------------------------------
; Copy CX words from CS:SI to DS:DI
;------------------------------------------------------------------------------
kes_copy:
        push    ds
        pop     es

kes_copy_next:
        seg     cs
        lodsw
        stosw
        loop    kes_copy_next
        ret

        .org    KORG+0x0381
kes_read_entry:
        jmpf    kes_read,ROMSEG

;------------------------------------------------------------------------------
; Start the IOPB and wait for the end. DS = 006F here and in all other near routines
; Out: ZF = 1: no error. AL = operation status, FF = no answer in time
; kes_command_ax: limit AX milliseconds
; The KES sends a status only if the semaphore is 0. It writes status, semaphore, BUSY = 0 and requests IR5, in this
; order. It can also report "disk changed" (bit 2) at any time; such a status without bit 0 is skipped here.
;------------------------------------------------------------------------------
kes_command:
        mov     ax,#T_KES_COMMAND

kes_command_ax:
        push    dx
        mov     byte ptr [kes_sem_status],#0
        mov     byte ptr [kes_ccb+1],#0xff  ; BUSY
        call    time_set
        mov     dx,#KES_PORT
        mov     al,#1
        out     dx,al

kes_cmd_wait:
        test    byte ptr [kes_sem_status],#1
        jne     kes_cmd_status
        call    time_over
        jnb     kes_cmd_wait
        mov     al,#0xff
        jmp     kes_cmd_end

kes_cmd_status:
        mov     al,[kes_op_status]
        mov     byte ptr [kes_sem_status],#0
        test    al,#1                   ; operation complete?
        je      kes_cmd_wait
        push    ax
        mov     ax,#T_KES_BUSY
        call    kes_idle
        pop     ax

kes_cmd_end:
        pop     dx
        test    al,#0xc0                ; error bits
        ret

;------------------------------------------------------------------------------
; Reset the KES and give it the addresses of the control blocks. ZF = 1: it answered
; After a reset the first start command makes the KES read the wake-up block and keep the pointer to the CCB. It
; clears BUSY when it is idle again. The IOPB is 0 afterwards: function 0, device code 0, unit 0.
;------------------------------------------------------------------------------
kes_reset:
        mov     dx,#KES_PORT
        mov     al,#2                   ; reset on
        out     dx,al
        mov     ax,#1
        call    time_wait
        xor     al,al                   ; reset off
        out     dx,al
        mov     ax,#KES_WAKEUP
        mov     es,ax
        seg     es
        mov     word ptr [0],#1         ; always 1
        seg     es
        mov     word ptr [2],#kes_ccb
        seg     es
        mov     [4],ds
        mov     si,#kes_blocks          ; CCB and CIB
        mov     di,#kes_ccb
        mov     cx,#0x10
        call    kes_copy
        xor     ax,ax                   ; clear IOPB and drive parameters
        mov     cx,#0x13
        rep
        stosw
        mov     al,#1                   ; start
        out     dx,al
        mov     ax,#T_KES_RESET
        call    kes_idle
        sbb     al,al                   ; ZF = 1 if CF = 0
        ret

;------------------------------------------------------------------------------
; Buffer of the next command = variable AX
;------------------------------------------------------------------------------
kes_buffer:
        mov     [kes_iopb_buf],ax
        mov     [kes_iopb_buf+2],ds
        ret

;------------------------------------------------------------------------------
; Set the drive parameters CS:SI (8 bytes) with function 0 (initialize). ZF = 1: no error
;------------------------------------------------------------------------------
kes_set_param:
        push    ax
        push    cx
        mov     di,#kes_param
        mov     cx,#4
        call    kes_copy
        mov     ax,#kes_param
        call    kes_buffer
        mov     byte ptr [kes_iopb_func],#0
        call    kes_command
        pop     cx
        pop     ax
        ret

;------------------------------------------------------------------------------
; Read the first 128 bytes of the disk to kes_sector. ZF = 1: no error
;------------------------------------------------------------------------------
kes_read_first:
        mov     byte ptr [kes_iopb_func],#4  ; function 4: read
        mov     word ptr [kes_iopb_count],#0x80
        mov     ax,#kes_sector
        call    kes_buffer
        br      kes_command

;------------------------------------------------------------------------------
; Open a device (far)
; In: on the stack the unit number (removed), below it 2 other words and the offset of the name of the device.
; Out: AX = size of a block, 0 = not ready. The driver tries 5.25 inch and 8 inch, reads the volume label (iRMX format)
; at 180H and sets the drive parameters from it. A label replaces the name of the device.
;------------------------------------------------------------------------------
kes_open:
        push    bp
        mov     bp,sp
        push    ds
        cld
        mov     ax,#KES_DATA
        mov     ds,ax
        cmp     word ptr [bp+6],#KES_FLOPPY
        jb      kes_open_failed
        call    kes_reset
        jne     kes_open_failed
        mov     word ptr [kes_iopb_dev],#3  ; device code 3: 5.25 inch
        mov     al,[bp+6]
        add     al,#0x10-KES_FLOPPY     ; bit 4: removable medium
        mov     [kes_iopb_unit],al
        mov     byte ptr [kes_heads],#1
        mov     si,#kes_flop_param      ; 128 bytes, FM: only for track 0
        call    kes_set_param
        jne     kes_open_failed
        mov     byte ptr [kes_iopb_sect],#1  ; sectors are counted from 1
        or      byte ptr [kes_iopb_mod],#2  ; no retries by the KES
        mov     cx,#3                   ; 3 attempts

kes_open_try:
        call    kes_read_first
        je      kes_open_label
        mov     byte ptr [kes_iopb_dev],#1  ; device code 1: 8 inch
        mov     si,#kes_flop_param
        call    kes_set_param
        jne     kes_open_failed
        call    kes_read_first
        je      kes_open_label
        mov     byte ptr [kes_iopb_dev],#3
        mov     si,#kes_flop_param
        call    kes_set_param
        jne     kes_open_failed
        loop    kes_open_try

kes_open_failed:
        xor     ax,ax
        br      kes_open_end

kes_open_label:
        and     byte ptr [kes_iopb_mod],#0xfd  ; with retries again
        cmp     byte ptr [kes_sector],#1  ; program file of SCP or CP/K: its label is at 0BH
        jne     kes_open_long
        push    ds
        pop     es
        mov     si,#kes_sector+0x0b
        mov     di,#kes_lab_flags
        mov     cx,#0x2e
        rep
        movsb
        jmp     kes_open_type

kes_open_long:
        mov     word ptr [kes_iopb_count],#0x0200  ; the label is at 180H = kes_lab_flags - 10
        call    kes_command
        jne     kes_open_failed

kes_open_type:
        mov     byte ptr [kes_track0_state],#0
        mov     ax,[kes_par_bytes]      ; without a label: size of a sector
        mov     bl,[kes_lab_flags]
        test    bl,#1                   ; label valid?
        je      kes_open_ok
        mov     ax,[kes_lab_gran]
        test    bl,#8                   ; 5.25 inch
        jne     kes_open_mini
        and     bx,#2                   ; 8 inch: 2 = MFM
        test    byte ptr [bp+6],#1
        je      kes_open_name
        inc     bx
        jmp     kes_open_name

kes_open_mini:
        test    bl,#4                   ; two sides
        je      kes_open_ok
        inc     byte ptr [kes_heads]
        mov     si,#kes_flop_param+16
        call    kes_set_param
        mov     bx,[bp+6]
        and     bx,#3
        add     bx,#4

kes_open_name:
        shl     bx,#1
        seg     cs
        mov     bx,[bx+kes_names]
        mov     [bp+12],bx

kes_open_ok:
        mov     [kes_iopb_count],ax     ; number of bytes for each read operation

kes_open_end:
        pop     ds
        pop     bp
        retf    #2

;------------------------------------------------------------------------------
; Read one block (far)
; In: on the stack unit, number of the block (double word) and far address of the buffer, all removed. After 5 bad
; attempts it prints a message and goes to the monitor.
;------------------------------------------------------------------------------
kes_read:
        push    bp
        mov     bp,sp
        push    ds
        cld
        mov     ax,#KES_DATA
        mov     ds,ax
        mov     ax,[bp+10]              ; number of the block, DX:AX
        mov     dx,[bp+12]
        call    kes_track0_calc
        mov     bl,[kes_par_sect]
        xor     bh,bh
        div     bx                      ; AX = track, DX = sector
        push    dx
        xor     dx,dx
        mov     bl,[kes_heads]
        div     bx                      ; AX = cylinder, DX = head
        mov     [kes_iopb_cyl],ax
        mov     [kes_iopb_head],dl
        pop     ax
        inc     ax                      ; sectors are counted from 1
        mov     [kes_iopb_sect],al
        les     bx,[bp+6]
        mov     [kes_iopb_buf],bx
        mov     [kes_iopb_buf+2],es
        mov     byte ptr [kes_iopb_func],#4  ; function 4: read
        mov     cx,#5                   ; attempts; the KES itself repeats a bad read, too

kes_read_try:
        call    kes_command
        je      kes_read_end
        cmp     al,#0xff                ; no answer: further commands make no sense
        je      kes_read_bad
        loop    kes_read_try

kes_read_bad:
        push    si
        mov     si,#txt_bad_read
        call    kes_print
        pop     si
        int     #3                      ; to the monitor

kes_read_end:
        pop     ds
        pop     bp
        retf    #10

;------------------------------------------------------------------------------
; Convert the number of a block DX:AX for a disk whose track 0 has another format
; Track 0 has 26 or 16 sectors with 128 bytes in FM. The drive parameters are changed when the access goes from or to
; track 0.
;------------------------------------------------------------------------------
kes_track0_calc:
        mov     bl,[kes_lab_flags]
        test    bl,#1                   ; no valid label
        je      kes_track0_end
        test    bl,#0x0a                ; 8 inch, FM: all tracks are equal
        je      kes_track0_end
        and     bx,#0x000e
        or      dx,dx
        jne     kes_behind_track0
        seg     cs
        cmp     ax,[bx+kes_track0]
        jnb     kes_behind_track0
        cmp     byte ptr [kes_track0_state],#0
        je      kes_double
        mov     byte ptr [kes_track0_state],#0
        mov     si,#kes_flop_param      ; parameters of track 0
        call    kes_set_param

kes_double:
        shl     ax,#1                   ; 256 bytes = 2 sectors

kes_track0_end:
        ret

kes_behind_track0:
        seg     cs
        mov     cl,[bx+kes_track0]      ; number of blocks in track 0
        cmp     byte ptr [kes_track0_state],#0
        jne     kes_shift
        mov     byte ptr [kes_track0_state],#0xff
        shl     bx,#1                   ; BX = 2 * number of the format, 8 bytes for each
        shl     bx,#1
        lea     si,[bx+kes_flop_param]
        call    kes_set_param

kes_shift:
        mov     bl,[kes_par_sect]       ; add the blocks that are missing in track 0
        sub     bl,cl
        mov     bh,#0
        add     ax,bx
        adc     dx,#0
        ret

;------------------------------------------------------------------------------
; Function 1: get the error status of the last operation, 12 bytes at kes_status_buf. ZF = 1: no error
;------------------------------------------------------------------------------
kes_error_status:
        mov     byte ptr [kes_iopb_func],#1
        mov     ax,#kes_status_buf
        call    kes_buffer
        mov     ax,#T_KES_TEST
        br      kes_command_ax

;------------------------------------------------------------------------------
; Why has kes_open failed? CF = 0: the drive is not ready, CF = 1: something else
;------------------------------------------------------------------------------
kes_not_ready:
        call    kes_error_status
        jne     kes_not_ready_no
        test    byte ptr [kes_status_buf+1],#0x40  ; hard error: drive not ready or no index pulse. CF = 0
        jne     kes_not_ready_end

kes_not_ready_no:
        stc

kes_not_ready_end:
        ret

;------------------------------------------------------------------------------
; Execute a part of the self test of the KES (function 0F)
; In: AX = bit for the modifier: 0100 PROM, 0400 SRAM, 0800 CTC, 1000 DMA. BX = place of the error code in the error
; status. Out: AX = 0: good, FFFF: no answer, FF: no error code, else the error code
; Needs device code 0 and unit 0, so kes_reset has to come before.
;------------------------------------------------------------------------------
kes_diagnose:
        push    ax
        mov     byte ptr [kes_iopb_func],#0x0f
        or      [kes_iopb_mod],ax
        mov     ax,#T_KES_TEST
        call    kes_command_ax
        je      kes_diagnose_good
        cmp     al,#0xff
        cbw
        je      kes_diagnose_end        ; no answer
        call    kes_error_status
        mov     ax,[bx+kes_status_buf]
        jne     kes_diagnose_unknown
        or      ax,ax
        jne     kes_diagnose_end

kes_diagnose_unknown:
        mov     ax,#0x00ff
        jmp     kes_diagnose_end

kes_diagnose_good:
        xor     ax,ax

kes_diagnose_end:
        pop     cx
        not     cx
        and     [kes_iopb_mod],cx
        ret

;------------------------------------------------------------------------------
; Function 0E: transfer 4 KByte between ES:DI and the data buffer in the SRAM of the KES (2100-333F)
; In: AL = FF: to the KES, 0: from the KES. Out: ZF = 1: no error, AL = operation status
;------------------------------------------------------------------------------
kes_transfer:
        mov     byte ptr [kes_iopb_func],#0x0e
        mov     word ptr [kes_iopb_cyl],#0x2100
        mov     [kes_iopb_head],al
        mov     word ptr [kes_iopb_count],#0x1000
        mov     [kes_iopb_buf],di
        mov     [kes_iopb_buf+2],es
        mov     ax,#T_KES_TEST
        br      kes_command_ax

;------------------------------------------------------------------------------
; Call the near routine SI with DS = 006F. It gets and returns all other registers and the flags
;------------------------------------------------------------------------------
kes_near:
        push    ds
        push    cx
        mov     cx,#KES_DATA
        mov     ds,cx
        pop     cx
        call    si
        pop     ds
        ret
