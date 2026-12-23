;==============================================================================
; kernel.s - test program in the place of a MUTOS kernel on an IDE device
;
; Checks what the loader in the ROM (../loader.s) has put into the memory, and prints the result. test_rom.py fills
; text and data with other words and writes their sums to the table at the start.
;==============================================================================
        .org    0
        jmp     start
        .even
text_words:                             ; at 2: filled in by test_rom.py
        .word   0                       ; words from the end of this table to the end of the text
data_words:
        .word   0                       ; words of the data behind the first 1006H bytes
text_sum:
        .word   0
data_sum:
        .word   0
table_end:

start:
        cli
        cld
        mov     bp,sp
        mov     si,#txt_begin
        call    print
        mov     ax,ss
        call    print_hex
        mov     al,#':
        call    print_char
        mov     ax,bp
        call    print_hex
        mov     si,#txt_text
        call    print
        push    cs
        pop     es
        mov     di,#table_end
        seg     cs
        mov     cx,[text_words]
        xor     bx,bx
        call    sum_words
        seg     cs
        cmp     bx,[text_sum]
        call    print_result
        mov     si,#txt_data
        call    print
        xor     ax,ax
        mov     es,ax
        mov     di,#0x1006
        seg     cs
        mov     cx,[data_words]
        xor     bx,bx
        call    sum_words
        seg     cs
        cmp     bx,[data_sum]
        call    print_result
        mov     si,#txt_low             ; the first 1006H bytes of the data are EE and must not be copied
        call    print
        xor     di,di
        mov     cx,#0x0803
        mov     ax,#0xeeee

low_next:
        scasw
        je      low_end
        loop    low_next

low_end:
        or      cx,cx
        call    print_result
        mov     si,#txt_end
        call    print

stay:
        jmp     stay

txt_begin:
        .asciz  "TEST KERNEL, STACK "

txt_text:
        .asciz  ", TEXT"

txt_data:
        .asciz  ", DATA"

txt_low:
        .asciz  ", LOW MEMORY"

txt_end:
        .byte   13,10,0

        include print.s
        .even
