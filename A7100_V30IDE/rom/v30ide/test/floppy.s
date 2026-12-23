;==============================================================================
; floppy.s - test program in the place of the loader of a system on a floppy with a boot label
;
; Prints the parameters that it gets from the ROM and reads blocks with the routine of the ROM. This program has the
; blocks 0 to 5 of the floppy, the label is at 180H. test_rom.py fills all other blocks with their numbers.
; Stack at the start: far return address, [bp+4] size of a block, [bp+6] unit, [bp+8] address of the read routine,
; [bp+12] address of the name of the device, [bp+16] address of the parameter.
;==============================================================================
        .org    0

begin:                                  ; the ROM has loaded only the first 256 bytes
        mov     bp,sp
        cld
        push    cs
        pop     es
        mov     ax,#1
        mov     bx,#0x0100

begin_next:
        push    ax
        push    bx
        push    es
        call    read_block
        pop     es
        pop     bx
        pop     ax
        inc     ax
        inc     bh
        cmp     al,#6
        jne     begin_next
        br      main

read_block:                             ; read block AX to ES:BX. The routine of the ROM removes its parameters
        push    word ptr [bp+6]
        xor     dx,dx
        push    dx
        push    ax
        push    es
        push    bx
        callf   [bp+8]
        ret

        .org    0x0180                  ; label in the format of iRMX
        .ascii  "TESTFLOPPY"            ; name of the volume
        .byte   0x0f                    ; flags: valid, 5.25 inch, 2 sides, MFM
        .org    0x019c
        .word   0x0100                  ; size of a block
        .org    0x0200

main:
        mov     si,#txt_begin
        call    print
        les     di,[bp+12]              ; name: length, characters
        seg     es
        mov     cl,[di]
        mov     ch,#0

name_next:
        inc     di
        seg     es
        mov     al,[di]
        call    print_char
        loop    name_next
        mov     si,#txt_unit
        call    print
        mov     ax,[bp+6]
        call    print_hex
        mov     si,#txt_size
        call    print
        mov     ax,[bp+4]
        call    print_hex
        mov     si,#txt_param
        call    print
        les     di,[bp+16]              ; parameter of the command, up to the CR. 0000:0000 = none
        mov     ax,es
        or      ax,di
        je      param_end

param_next:
        seg     es
        mov     al,[di]
        inc     di
        cmp     al,#0x20
        jb      param_end
        call    print_char
        jmp     param_next

param_end:
        mov     si,#txt_blocks
        call    print
        mov     si,#numbers

blocks_next:
        seg     cs
        lodsw
        cmp     ax,#0xffff
        je      blocks_good
        push    si
        push    ax
        mov     bx,#0x2000              ; buffer
        mov     es,bx
        xor     bx,bx
        call    read_block
        pop     ax
        pop     si
        mov     cx,#0x2000
        mov     es,cx
        xor     di,di
        mov     cx,#0x80
        repe
        scasw
        je      blocks_next
        mov     si,#txt_wrong
        call    print
        call    print_hex
        jmp     stay

blocks_good:
        call    print_result

stay:
        mov     si,#txt_end
        call    print

stay_loop:
        jmp     stay_loop

numbers:                                ; track 0 has 8 blocks, every other one 16; the last block is 2551
        .word   6,7,8,9,10,23,24,25,39,40,41,6,1000,7,2551,8,0xffff

txt_begin:
        .asciz  "TEST FLOPPY "

txt_unit:
        .asciz  " UNIT "

txt_size:
        .asciz  " BLOCK SIZE "

txt_param:
        .asciz  " PARAMETER ("

txt_blocks:
        .asciz  ") BLOCKS"

txt_wrong:
        .asciz  " WRONG: "

txt_end:
        .byte   13,10,0

        include print.s
