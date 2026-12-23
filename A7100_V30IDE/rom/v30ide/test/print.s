;==============================================================================
; print.s - output of the test programs directly to the terminal card
;==============================================================================

;------------------------------------------------------------------------------
; Print the text CS:SI, it ends with 0
;------------------------------------------------------------------------------
print:
        seg     cs
        lodsb
        or      al,al
        je      print_end
        call    print_char
        jmp     print

print_end:
        ret

print_char:                             ; AL
        push    ax
        push    dx
        mov     ah,al
        mov     dx,#0x0200

print_wait:
        in      al,dx
        test    al,#2                   ; IBF: the last character has not been taken yet
        jne     print_wait
        mov     al,ah
        mov     dx,#0x0202
        out     dx,al
        pop     dx
        pop     ax
        ret

;------------------------------------------------------------------------------
; Print AX as hexadecimal number
;------------------------------------------------------------------------------
print_hex:
        push    ax
        push    cx
        mov     cx,#0x0404

print_digit:
        rol     ax,cl
        push    ax
        and     al,#15
        add     al,#0x90                ; 0 to 9, A to F
        daa
        adc     al,#0x40
        daa
        call    print_char
        pop     ax
        dec     ch
        jne     print_digit
        pop     cx
        pop     ax
        ret

;------------------------------------------------------------------------------
; Print GOOD if ZF = 1, else BAD
;------------------------------------------------------------------------------
print_result:
        mov     si,#txt_good
        je      print
        mov     si,#txt_bad
        jmp     print

txt_good:
        .asciz  " GOOD"

txt_bad:
        .asciz  " BAD"

;------------------------------------------------------------------------------
; Sum of the CX words from ES:DI on to BX. Changes CX, DI
;------------------------------------------------------------------------------
sum_words:
        jcxz    sum_end
        seg     es
        add     bx,[di]
        inc     di
        inc     di
        loop    sum_words

sum_end:
        ret
