; ---------------------------------------------------------------------------------------------------------------------
; Tests that need a person. They are never part of "all tests"
; ---------------------------------------------------------------------------------------------------------------------

; 21: screen: all characters, attributes, a full page with lines of different length, positions of the cursor
t_screen:
        mov     ax,#txt_clear
        call    puts
        call    newline
        mov     al,#0x20            ; the 95 characters
screen1:
        call    putc
        inc     al
        cmp     al,#0x50
        jne     screen11
        call    newline
screen11:
        cmp     al,#0x7f
        jb      screen1
        call    newline
        call    newline
        mov     cx,#5               ; attributes: 0 normal, 1 bright, 4 underlined, 5 blinking, 7 inverse
        mov     si,#attributes
screen2:
        lodsb
        push    ax
        mov     ax,#txt_csi
        call    puts
        pop     ax
        call    putc
        mov     al,#0x6d            ; m
        call    putc
        mov     ax,si
        call    puts
screen3:                            ; next text
        lodsb
        or      al,al
        jne     screen3
        mov     ax,#txt_normal
        call    puts
        call    newline
        loop    screen2
        call    newline
        mov     bl,#2               ; staircase, made with positions of the cursor
screen4:
        mov     ax,#txt_csi
        call    puts
        mov     al,bl               ; line 12 + BL / 2, column 5 * BL
        shr     al,#1
        add     al,#11
        call    screennum
        mov     al,#0x3b
        call    putc
        mov     al,bl
        add     al,bl
        add     al,bl
        add     al,bl
        add     al,bl
        call    screennum
        mov     al,#0x48            ; H
        call    putc
        mov     al,#0x2a
        call    putc
        add     bl,#2
        cmp     bl,#16
        jbe     screen4
        mov     byte ptr col,#0
        call    newline
        mov     cx,#79
screen5:
        mov     al,#0x23
        call    putc
        loop    screen5
        call    newline
        mov     ax,#txt_screen
        call    ask
        push    ax
        call    newlrem
        pop     ax
        or      al,al
        jne     screen9
        mov     ax,#txt_escreen
        call    error
screen9:
        ret

screennum:
        push    cx
        push    bx
        xor     ah,ah
        mov     cx,#0x0100
        call    prword
        pop     bx
        pop     cx
        ret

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
attributes:
        .byte   0x30
        .asciz  "NORMAL"
        .byte   0x31
        .asciz  "BRIGHT"
        .byte   0x34
        .asciz  "UNDERLINED"
        .byte   0x35
        .asciz  "BLINKING"
        .byte   0x37
        .asciz  "INVERSE"
