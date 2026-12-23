; Start floppy: boots another floppy with the fast clock (15 MHz) for the A7100_V30IDE
;
; Description:
; - The ROM cannot boot at 15 MHz, because its floppy driver does not wait long enough after the reset of the KES.
;   So nobody knows if the systems themselves can start at 15 MHz. This program makes a test possible without a new ROM.
; - It switches to 15 MHz, lets the user change the floppy, opens the drive with a copy of the ROM driver that waits
;   longer, and then goes on with the boot routine of the ROM. The clock stays at 15 MHz.
; - Nothing is written to a floppy.
;
; Assembler: as86 (Ubuntu package bin86). Build: ./build.sh
; ---------------------------------------------------------------------------------------------------------------------
; Memory: 10000 this program, 28000 copy of the KES driver of the ROM
; ---------------------------------------------------------------------------------------------------------------------

PROGSEG     =   0x1000
SEG_DRV     =   0x2800

; ROM V1.1, equal in the original and in the patched version. Names: original/roms/ROM_A7100/src
ROMSEG      =   0xf800
ROM_BOOT    =   0x07a5              ; inside "boot", behind the call of find_device
NAME_F0     =   0x0842              ; dev_table: entries of 15 bytes, they begin with the name ":F0:"
KESSEG      =   0xfd0d              ; segment of the KES driver, its offset 0 is F800:50D0
KES_OPEN    =   0x01b9              ; kes_open (far): unit on the stack -> AX = block size, 0 = not ready
KES_READ    =   0x0381              ; kes_read (far): unit, record (2 words), address of the buffer (2 words)
KES_LIMIT   =   0x01ab              ; operand of MOV CX,#200 in kes_reset: number of turns to wait for the KES
KES_SIZE    =   0x0547
CO_SEG      =   0xfffb              ; character output of the monitor (far): character on the stack
CO_OFF      =   0x0020
BOOTSS      =   0x009d              ; stack of the boot routine
CMDLINE     =   0x04f5              ; command line of the monitor, behind the letter B

PPIA        =   0xc8                ; bit 4 = clock (0 fast, 1 slow), bit 5 = soft reset
PPICTL      =   0xce
USARTD      =   0xd8
USARTS      =   0xda
KESPORT     =   0x0100              ; 2 = reset on

; ---------------------------------------------------------------------------------------------------------------------
; First record (256 bytes). The ROM calls it with the unit (8 to 11 = F0 to F3) on the stack.
; It loads the complete program to PROGSEG:0
; ---------------------------------------------------------------------------------------------------------------------
org 0
        mov     bp,sp
        mov     di,6[bp]            ; unit: behind the return address and the record size
        xor     si,si               ; record
load:
        push    si                  ; the routine of the ROM changes SI and DI
        push    di
        push    di                  ; unit
        xor     ax,ax               ; record, high and low word
        push    ax
        push    si
        mov     ax,#PROGSEG         ; buffer: record * 256
        push    ax
        mov     ax,si
        xchg    al,ah
        push    ax
        call    #KESSEG:#KES_READ   ; takes the five words from the stack
        pop     di
        pop     si
        inc     si
        cmp     si,#(progend+255)/256
        jb      load
        jmp     #PROGSEG:#main

; ---------------------------------------------------------------------------------------------------------------------
; Volume label: tells the ROM the format of the floppy, as on a MUTOS floppy
; ---------------------------------------------------------------------------------------------------------------------
IF * > 0x180
FAIL
ENDIF
org 0x180
        .ascii  "V30BOOT15 "
        .byte   0x0f                ; valid label, 5.25 inch, MFM, two sides. Track 0 side 0 is always FM
        .byte   5,0,1,0,0,0x0a,0,0,0,0,0,0,0,0,0,0,0
        .word   256                 ; bytes per record
        .byte   0,0,0,0,0x30,0,0,0,0,0,0,0,0,0,0,0,0,0
        .byte   0x50,0,0,2,0x10,0,1,1   ; drive parameters: 80 cylinders, 2 heads, 16 sectors of 256 bytes, MFM
IF * > 0x1c0
FAIL
ENDIF
org 0x1c0

; ---------------------------------------------------------------------------------------------------------------------
; Main program
; ---------------------------------------------------------------------------------------------------------------------
main:
        cli
        cld
        mov     ax,cs
        mov     ds,ax
        mov     es,ax
        mov     ss,ax
        mov     sp,#0xfffe
        mov     unit,di
        mov     ax,di
        add     al,#0x28            ; 8 -> "0"
        mov     drive,al
        mov     ax,#txt_title
        call    puts

        xor     al,al               ; test for the V30, as in the IDE boot loader: its MUL does not change the zero flag
        mov     al,#0x40
        mul     al,al
        jne     stop1
        mov     ax,#ROMSEG          ; is this the ROM V1.1? The routines are called with fixed addresses
        mov     es,ax
        seg     es
        cmp     word ptr [ROM_BOOT],#0x5306
        jne     stop1
        seg     es
        cmp     word ptr [ROM_BOOT+2],#0x5051
        jne     stop1
        seg     es
        cmp     word ptr [0x50d0+KES_LIMIT],#0x00c8
        je      copy
stop1:
        mov     ax,#txt_wrong
        call    puts
stop2:
        j       stop2

copy:                               ; copy of the KES driver, the limit of kes_reset is 65535 turns instead of 200
        mov     ax,#SEG_DRV
        mov     es,ax
        mov     ax,#KESSEG
        mov     ds,ax
        xor     si,si
        xor     di,di
        mov     cx,#KES_SIZE
        rep
        movsb
        seg     es
        mov     word ptr [KES_LIMIT],#0xffff
        mov     ax,cs
        mov     ds,ax

        mov     al,#0x84            ; clock switch, see measure.asm: bit 4 of port A = 0 is the fast clock
        out     #PPICTL,al
        call    pause
        mov     al,#0x94
        out     #PPICTL,al
        call    pause
        mov     al,#9               ; PC4 = 1 as in the monitor
        out     #PPICTL,al
        call    pause
        in      al,#PPIA
        test    al,#0x10
        jne     stop1
        mov     ax,#txt_fast
        call    puts

again:
        mov     ax,#txt_change
        call    puts
        in      al,#USARTD          ; remove an old character
key:
        in      al,#USARTS
        test    al,#2
        je      key
        in      al,#USARTD
        mov     ax,#txt_boot
        call    puts

        mov     dx,#KESPORT         ; the reset pulse of the driver is only about 1 us long at 15 MHz: begin it earlier
        mov     al,#2
        out     dx,al
        mov     cx,#0x2000          ; about 9 ms
reset1:
        loop    reset1

        mov     al,unit             ; name of the drive: the driver replaces this pointer
        sub     al,#8
        mov     ah,#15
        mul     ah
        add     ax,#NAME_F0
        push    ax
        push    ax                  ; two words that the ROM has there, too
        push    ax
        push    unit
        call    #SEG_DRV:#KES_OPEN
        pop     cx
        pop     cx
        pop     si                  ; name
        or      ax,ax
        jne     ready
        mov     ax,#txt_notready
        call    puts
        j       again

ready:                              ; go on in the ROM with the state that it has after find_device
        mov     cx,unit
        xor     bx,bx
        mov     ds,bx
        mov     byte ptr [CMDLINE],#13  ; no file name for the IDE boot loader
        mov     dx,#BOOTSS
        mov     ss,dx
        mov     sp,#0x80
        push    ds                  ; pointer to the rest of the command: empty
        mov     dx,#CMDLINE
        push    dx
        mov     dx,#ROMSEG          ; pointer to the name of the drive
        push    dx
        push    si
        mov     dx,#KESSEG          ; ES:BX = read routine, CX = unit, AX = record size, DS = 0
        mov     es,dx
        mov     bx,#KES_READ
        jmp     #ROMSEG:#ROM_BOOT

pause:                              ; pause between two accesses to a chip
        ret

puts:                               ; print the text AX, its end is 0
        mov     si,ax
puts1:
        lodsb
        or      al,al
        je      pause
        push    ax
        call    #CO_SEG:#CO_OFF     ; takes the character from the stack, keeps all registers
        j       puts1

; ---------------------------------------------------------------------------------------------------------------------
; Texts and data
; ---------------------------------------------------------------------------------------------------------------------
txt_title:
        .byte   13,10
        .ascii  "V30IDE START FLOPPY FOR 15 MHZ 1.0, 2026-12-23"
        .byte   13,10,0
txt_wrong:
        .ascii  "No V30, no fast clock or another ROM. Press reset."
        .byte   0
txt_fast:
        .ascii  "The CPU runs at 15 MHz now, until the next reset."
        .byte   13,10,0
txt_change:
        .ascii  "Change the floppy in drive F"
drive:
        .ascii  "0"
        .ascii  ", then press RETURN: "
        .byte   0
txt_boot:
        .byte   13,10
        .ascii  "Booting"
        .byte   13,10,0
txt_notready:
        .ascii  "The drive is not ready."
        .byte   13,10,0
        .even
unit:   .word   0
progend:
