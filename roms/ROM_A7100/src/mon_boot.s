;==============================================================================
; mon_boot.s - register save/restore, B command, device table, configuration, messages
;
; A7100 monitor/ACT ROM V1.1 (ZVE K2771.10), offset 0x06d0 of segment F800
;==============================================================================

;------------------------------------------------------------------------------
; Common start of all exceptions and services
; Called with a far CALL right after an interrupt or INT/far CALL of the user
; program. The registers are pushed into the SAVE area (sav_ax to sav_fl), so
; that the monitor commands can show and change them. Uses 8 words of the user
; stack. NMI is masked (PPI PC7 = 0) while the monitor runs.
; Stack of the user on entry: ret IP, ret CS (into the monitor), IP, CS,
; flags.
;------------------------------------------------------------------------------
save_regs:
        push    ds
        seg     cs
        mov     ds,[mon_dseg]           ; DS = 0000
        mov     [sav_es],es
        mov     [sav_bx],bx
        mov     bx,ss                   ; ES:BX = user stack
        mov     es,bx
        mov     bx,sp
        pushf                           ; not needed any more
        cli
        seg     cs                      ; monitor stack = top of the SAVE area
        mov     ss,[mon_dseg]
        mov     sp,#sav_end
        seg     es
        push    word ptr [bx-2]         ; value of the PUSHF
        push    ax
        seg     es
        mov     ax,[bx+2]               ; return address into the monitor
        mov     [ret_ip],ax
        seg     es
        mov     ax,[bx+4]
        mov     [ret_cs],ax
        pop     ax
        seg     es
        push    word ptr [bx+6]         ; sav_ip = IP of the user (offset 6 with DS on the stack)
        sub     sp,#2                   ; room for sav_es, it is stored directly
        push    es                      ; sav_ss
        seg     es
        push    word ptr [bx]           ; sav_ds
        seg     es
        push    word ptr [bx+8]         ; sav_cs
        push    di                      ; sav_di
        push    si                      ; sav_si
        push    bp                      ; sav_bp
        add     bx,#0x0a                ; user SP before the interrupt, flags still on the stack
        push    bx                      ; sav_sp
        push    dx                      ; sav_dx
        push    cx                      ; sav_cx
        sub     sp,#2                   ; room for sav_bx, it is stored directly
        push    ax                      ; sav_ax
        seg     cs
        mov     dx,[cfg_ppi_ctl]        ; PPI control port
        mov     al,#0x0e                ; PC7 = 0: mask NMI
        out     dx,al
        lea     sp,[mon_stack]          ; work stack of the monitor
        jmpf    [ret_ip]                ; back into the exception routine

;------------------------------------------------------------------------------
; Return to the user program with the registers of the SAVE area
;------------------------------------------------------------------------------
resume:
        seg     cs
        mov     dx,[cfg_ppi_ctl]
        mov     al,#0x0f                ; PC7 = 1: enable NMI
        out     dx,al
        mov     sp,#sav_ax              ; pop the registers from the SAVE area
        mov     es,[sav_ss]             ; user stack
        sub     word ptr [sav_sp],#8    ; room for DS, IP, CS and flags
        mov     bx,[sav_sp]
        mov     ax,[sav_ds]
        seg     es
        mov     [bx],ax
        mov     ax,[sav_ip]
        seg     es
        mov     [bx+2],ax
        mov     ax,[sav_cs]
        seg     es
        mov     [bx+4],ax
        mov     ax,[sav_fl]
        seg     es
        mov     [bx+6],ax
        pop     ax                      ; now all registers
        pop     bx
        pop     cx
        pop     dx
        pop     bp                      ; value of SP, not used here
        pop     bp
        pop     si
        pop     di
        pop     es                      ; CS, DS and SS are skipped, the last one is ES
        pop     es
        pop     es
        pop     es
        mov     sp,[sav_sp]
        mov     ss,[sav_ss]
        pop     ds                      ; the four words prepared above
        iret
        .byte   0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff  ; fill up to the next paragraph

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

;------------------------------------------------------------------------------
; Configuration of the hardware (ports and mode words)
;------------------------------------------------------------------------------
cfg_baud:
        .word   0x2580                  ; fixed baud rate 9600; 0 = detect the baud rate from the characters typed

cfg_baud_cnt:
        .word   0x0008                  ; counter 2 for this baud rate: 1.229 MHz / 16 / 8 = 9600

cfg_auto_cnt:
        .word   0x0008                  ; first count value of the baud rate search

cfg_1200_cnt:
        .word   0x0040                  ; count value for 1200 baud

cfg_pit_ctl:
        .word   0x00d6                  ; PIT control

cfg_pit_cnt2:
        .word   0x00d4                  ; PIT counter 2 (baud rate)

cfg_pit_mode2:
        .byte   0xb6                    ; counter 2: mode 3, 16 bits, binary (B6H)

cfg_pit_mode0:
        .byte   0x30                    ; counter 0: mode 0 (30H)

cfg_pit_mode1:
        .byte   0x70                    ; counter 1: mode 0 (70H)

cfg_has_usart:
        .byte   0xff                    ; FF = serial port present

cfg_usart_data:
        .word   0x00d8                  ; USART data

cfg_usart_ctl:
        .word   0x00da                  ; USART mode, command, status

cfg_usart_mode:
        .byte   0xce                    ; 2 stop bits, no parity, 8 bits, clock / 16 (CEH)

cfg_usart_cmd:
        .byte   0x17                    ; RTS, error reset, receiver on, DTR, transmitter on (17H)

cfg_has_ppi:
        .byte   0xff                    ; FF = parallel port present

cfg_ppi_a:
        .word   0x00c8                  ; PPI port A

cfg_ppi_b:
        .word   0x00ca                  ; PPI port B, printer data

cfg_ppi_c:
        .word   0x00cc                  ; PPI port C

cfg_ppi_ctl:
        .word   0x00ce                  ; PPI control

cfg_ppi_mode:
        .byte   0x94                    ; port A input, port B output in mode 1 (94H)

cfg_ppi_init:
        .byte   9                       ; PC4 = 1: printer port is an output

cfg_has_pic:
        .byte   0xff                    ; FF = PIC present

cfg_pic_cmd:
        .word   0x00c0                  ; PIC ICW1, OCW2, OCW3

cfg_pic_data:
        .word   0x00c2                  ; PIC ICW2 to ICW4, mask

cfg_icw1:
        .word   0x0017                  ; edge triggered, single PIC, ICW4 follows

cfg_icw2:
        .word   0x0020                  ; interrupt types 20H to 27H

cfg_icw4:
        .word   0x001d                  ; 8086 mode, special fully nested, buffered master, normal EOI (1DH)

cfg_pic_mask:
        .byte   0xfd                    ; only level 1 (BREAK) enabled (FDH)

cfg_has_abs:
        .byte   0xff                    ; FF = screen on ABS/KGS, not on the serial port

cfg_abs_stat:
        .word   0x0200                  ; ABS/KGS status port

cfg_abs_data:
        .word   0x0202                  ; ABS/KGS data port

msg_divide:
        .byte   0x1b
        .ascii  "[p"
        .byte   0x0d,0x0a
        .asciz  "*Division by 0 attempted*"

msg_nmi:
        .byte   0x1b
        .ascii  "[p"
        .byte   0x0d,0x0a
        .asciz  "*NMI occurred*"

msg_break_at:
        .byte   0x1b
        .ascii  "[p"
        .byte   0x0d,0x0a
        .asciz  "*Break* at "

msg_break_with:
        .byte   0x1b
        .ascii  "[p"
        .byte   0x0d,0x0a
        .asciz  "*Break* with "

msg_equal:
        .asciz  " = "

msg_overflow:
        .byte   0x1b
        .ascii  "[p"
        .byte   0x0d,0x0a
        .asciz  "*Overflow occurred*"

msg_pic_level:
        .byte   0x1b
        .ascii  "[p"
        .byte   0x0d,0x0a
        .asciz  "*INT on PIC Level "

msg_syntax:
        .asciz  "Syntax Error"

msg_no_npx:
        .asciz  "NPX unavailable"

msg_bad_cmd:
        .asciz  "Bad Command"

msg_bad_expr:
        .asciz  "Invalid Expression"

msg_control_c:
        .asciz  "*Control C*"

msg_bad_patch:
        .byte   0x0d,0x0a
        .asciz  "Bad Patch Byte = "

msg_bad_emds:
        .byte   0x0d,0x0a
        .asciz  "Bad EMDS Connection"

msg_nesting:
        .byte   0x0d,0x0a
        .asciz  "Improper nesting of repeat factors"

msg_no_write:
        .asciz  "Cannot write in Location "

msg_no_lp:
        .byte   0x0d,0x0a
        .asciz  ":LP: not available"

msg_no_device:
        .byte   0x0d,0x0a
        .asciz  "No device ready"

;------------------------------------------------------------------------------
; Printer initialisation: length and characters, 0 = none
;------------------------------------------------------------------------------
lp_init:
        .byte   0

cfg_npx_cmds:
        .byte   0                       ; FF = monitor with coprocessor commands; 0 in the A7100
