; ---------------------------------------------------------------------------------------------------------------------
; Tests that need a person. They are never part of "all tests"
; ---------------------------------------------------------------------------------------------------------------------

; 22: keyboard: shows the code of every character that comes. ESC pressed twice ends the test
t_keyboard:
        mov     ax,#txt_keys
        call    puts
        call    newline
        xor     bl,bl               ; last character
keyboard1:
        call    getpending
        jnb     keyboard21
        in      al,#USARTS
        mov     ah,al
        test    al,#0x38
        je      keyboard2
        mov     al,#0x17            ; clear the error
        out     #USARTS,al
        call    pause
        in      al,#USARTD
        mov     al,ah
        and     ax,#0x0038
        mov     cx,ax
        push    bx
        xor     bx,bx
        mov     ax,#txt_ekey
        call    fail2
        pop     bx
        call    newline
        j       keyboard1
keyboard2:
        test    al,#2
        je      keyboard1
        in      al,#USARTD
keyboard21:
        cmp     byte ptr col,#70
        jb      keyboard3
        call    newline
keyboard3:
        call    prbyte
        mov     ah,al
        mov     al,#0x3d
        call    putc
        mov     al,ah
        cmp     al,#0x20
        jbe     keyboard4
        cmp     al,#0x7f
        jnb     keyboard4
        call    putc
keyboard4:
        mov     al,#0x20
        call    putc
        call    putc
        cmp     ah,#0x1b
        mov     al,bl
        mov     bl,ah
        jne     keyboard1
        cmp     al,#0x1b
        jne     keyboard1
        br      newline
attributes:                         ; for test 21
        .byte   0x31
        .asciz  "BRIGHT"
        .byte   0x34
        .asciz  "UNDERLINED"
        .byte   0x35
        .asciz  "BLINKING"
        .byte   0x37
        .asciz  "INVERSE"
