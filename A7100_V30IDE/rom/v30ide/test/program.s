;==============================================================================
; program.s - test program file in the format of SCP 1700 and CP/K, which the ROM loads itself
;
; The first 128 bytes of the floppy are the header, the first byte is 1. The boot label is at 0BH there.
; test_rom.py writes the length and the sum, and fills the rest of the program.
;==============================================================================
        .org    0

begin:
        jmp     start
        .even
words:                                  ; at 2: filled in by test_rom.py
        .word   0                       ; words from the end of this table to the end of the program
sum:
        .word   0
table_end:

start:
        mov     bp,sp
        cld
        mov     si,#txt_begin
        call    print
        mov     ax,cs
        call    print_hex
        mov     si,#txt_sum
        call    print
        push    cs
        pop     es
        mov     di,#table_end
        seg     cs
        mov     cx,[words]
        xor     bx,bx
        call    sum_words
        seg     cs
        cmp     bx,[sum]
        call    print_result
        mov     si,#txt_end
        call    print

stay:
        jmp     stay

txt_begin:
        .asciz  "TEST PROGRAM AT "

txt_sum:
        .asciz  " SUM"

txt_end:
        .byte   13,10,0

        include print.s
        .even
