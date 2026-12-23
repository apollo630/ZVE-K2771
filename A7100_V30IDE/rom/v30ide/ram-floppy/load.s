;==============================================================================
; load.s - boot floppy that runs the new ROM in the RAM: loader
;
; The ROM in the EPROMs starts this program like the loader of an operating system: the first block (256 bytes) is at the
; highest 6 KByte of the RAM, the stack holds
;   [bp+0] return address, [bp+4] size of a block, [bp+6] unit, [bp+8] far address of the read routine.
; Floppy: blocks 0 to 3 this program with the label at 180H, blocks 4 to 131 the copy of the ROM.
; The copy of the ROM is made for RUN_SEG, see make_floppy.py. This program could be in the way there, so it moves first.
;==============================================================================
RUN_SEG = 0xf000                ; the ROM runs here: F0000-F7FFF
EPROM_SEG = 0xf800
OWN_SEG = 0x2000                ; this program
IMAGE_SEG = 0x3000              ; copy of the ROM while it is read and checked
OWN_BLOCKS = 4
IMAGE_BLOCKS = 128
ROM_RESET = 0x7ff0              ; start after RESET
ROM_SUM = 0x7ffe                ; check word

        .text
        .org    0

begin:
        cld
        mov     bp,sp
        push    cs
        pop     ds
        mov     ax,#OWN_SEG
        mov     es,ax
        xor     si,si
        xor     di,di
        mov     cx,#0x80
        rep
        movsw
        jmpf    moved,OWN_SEG

moved:
        push    cs
        pop     ds
        mov     dx,#1                   ; read the rest of this program
        mov     bx,#0x0100

own_next:
        mov     ax,#OWN_SEG
        call    read_block
        inc     dx
        add     bx,#0x0100
        cmp     dx,#OWN_BLOCKS
        jne     own_next
        br      main

;------------------------------------------------------------------------------
; Read the block DX to AX:BX with the routine of the ROM, which removes its parameters. Keep BX, DX, BP, DS
; After 5 bad attempts the ROM prints a message and goes to its monitor.
;------------------------------------------------------------------------------
read_block:
        push    bx
        push    dx
        push    word ptr [bp+6]         ; unit
        xor     cx,cx
        push    cx                      ; number of the block, high word first
        push    dx
        push    ax                      ; buffer
        push    bx
        callf   [bp+8]
        pop     dx
        pop     bx
        ret

;------------------------------------------------------------------------------
; Label in the iRMX format. Bit 4 of the flags is not used: the ROM in the EPROMs ignores it, but for the new ROM the
; label is not plausible, so it does not start this floppy again by itself.
;------------------------------------------------------------------------------
        .org    0x0180
        .ascii  "V30IDE ROM"            ; name of the volume
        .byte   0x1f                    ; flags: valid, MFM, 2 sides, 5.25 inch; bit 4 see above
        .org    0x019c
        .word   0x0100                  ; size of a block

        .org    0x0200
image_sum:
        .word   0                       ; sum of all words of the copy, set by make_floppy.py

main:
        mov     si,#txt_begin
        call    print
        mov     ax,#RUN_SEG             ; every access to missing RAM takes 10 ms, so test only the first word
        mov     es,ax
        xor     bx,bx
        seg     es
        mov     word ptr [bx],#0x5aa5
        seg     es
        mov     word ptr [bx+2],#0xa55a
        mov     si,#txt_no_ram
        seg     es
        cmp     word ptr [bx],#0x5aa5
        je      ram_there
        br      failed

ram_there:
        mov     si,#txt_loading
        call    print
        mov     dx,#OWN_BLOCKS
        mov     ax,#IMAGE_SEG
        xor     bx,bx

image_next:
        push    ax
        call    read_block
        test    dl,#7                   ; a dot for 2 KByte
        jne     image_no_dot
        mov     al,#'.
        call    print_char

image_no_dot:
        pop     ax
        inc     dx
        add     bx,#0x0100
        cmp     dx,#OWN_BLOCKS+IMAGE_BLOCKS
        jne     image_next

        mov     ax,#IMAGE_SEG           ; sum
        call    sum
        mov     si,#txt_bad_sum
        cmp     bx,[image_sum]
        jne     failed
        mov     ax,#IMAGE_SEG           ; copy
        push    ds
        mov     ds,ax
        mov     ax,#RUN_SEG
        mov     es,ax
        xor     si,si
        xor     di,di
        mov     cx,#0x4000
        rep
        movsw
        pop     ds
        mov     ax,#RUN_SEG
        call    sum
        mov     si,#txt_bad_ram
        cmp     bx,[image_sum]
        jne     failed
        mov     si,#txt_start
        call    print
        mov     cx,#0                   ; time for the last characters

last_chars:
        loop    last_chars
        cli
        mov     ax,#EPROM_SEG           ; ROMCHECKSUM checks the EPROMs, not the copy: take their check word
        mov     ds,ax
        mov     ax,[ROM_SUM]
        seg     es
        mov     [ROM_SUM],ax
        jmpf    ROM_RESET,RUN_SEG

failed:
        call    print
        mov     sp,bp
        retf                            ; to the monitor in the EPROMs

;------------------------------------------------------------------------------
; BX = sum of all words of the 32 KByte at AX:0. Changes AX, CX, SI
;------------------------------------------------------------------------------
sum:
        push    ds
        mov     ds,ax
        xor     bx,bx
        xor     si,si
        mov     cx,#0x4000

sum_next:
        lodsw
        add     bx,ax
        loop    sum_next
        pop     ds
        ret

;------------------------------------------------------------------------------
; Print the text DS:SI up to 0, print the character AL. The terminal card has the status at 0200, bit 1 = busy
;------------------------------------------------------------------------------
print:
        lodsb
        or      al,al
        je      print_end
        call    print_char
        jmp     print

print_char:
        push    dx
        push    ax
        mov     dx,#0x0200

print_wait:
        in      al,dx
        test    al,#2
        jne     print_wait
        pop     ax
        mov     dx,#0x0202
        out     dx,al
        pop     dx

print_end:
        ret

txt_begin:
        .byte   0x0d,0x0a
        .ascii  "NEW V30IDE ROM FROM THE FLOPPY, IT WILL RUN IN THE RAM AT F0000"
        .byte   0x0d,0x0a,0

txt_loading:
        .asciz  "LOADING "

txt_start:
        .ascii  " OK"
        .byte   0x0d,0x0a
        .ascii  "STARTING. THE SCREEN DOES NOT CHANGE UNTIL THE RAM TEST IS OVER, ABOUT 9 S"
        .byte   0x0d,0x0a,0x0a,0

txt_bad_sum:
        .byte   0x0d,0x0a
        .ascii  "THE FLOPPY IS DAMAGED (WRONG SUM)"
        .byte   0x0d,0x0a,0

txt_bad_ram:
        .byte   0x0d,0x0a
        .ascii  "BAD RAM IN F0000-F7FFF"
        .byte   0x0d,0x0a,0

txt_no_ram:
        .ascii  "NO RAM AT F0000. THIS FLOPPY NEEDS THE 1 MIB SRAM CARD"
        .byte   0x0d,0x0a,0
