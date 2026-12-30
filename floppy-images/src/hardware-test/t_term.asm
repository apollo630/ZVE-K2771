; ---------------------------------------------------------------------------------------------------------------------
; Terminal card ABS or KGS with ABG: 1D without a person, 21 with a person who looks at the pictures
; ---------------------------------------------------------------------------------------------------------------------
STATIN      =   2                   ; status register of the card: the card has not taken the last character yet
STATOUT     =   1                   ; a character for the CPU
STATINT     =   4                   ; interrupt request, STATINT + STATERR: wrong control sequence
STATERR     =   0x80

; 1D: status register, wrong and cancelled sequences, identification, interrupt level 7, result of the self-test, KGS: diagnosis
; data. Only if this is the one test that was selected: reset with a new self-test, second character set, KGS: test picture
t_term:
        call    go
        call    termstat
        jb      term9
        call    termident
        jb      term9
        call    termself
        jb      term9
        call    termint
        cmp     byte ptr termtype,#0x33
        jne     term1
        call    termdiag
        jb      term9
term1:
        cmp     byte ptr single,#0
        je      term9
        cmp     word ptr list+2,#0  ; or the results of other tests
        jne     term9
        cmp     word ptr errs,#0    ; the reset erases the messages
        jne     term9
        call    termreset
        jb      term9
        call    termself
        jb      term9
        call    loadset
        call    pattern
        cmp     byte ptr termtype,#0x33
        jne     term2
        call    termpicture
term2:
        call    newline
        mov     ax,#txt_1d
        call    puts
        mov     ax,#n_term
        call    puts
        mov     al,#COLREM
        call    tab
term9:
        br      termclear

termstat:                           ; every character of the sequence ESC [ s, which has no effect, sets INT and not ERR
        mov     ax,#30              ; the card may still work on the last line
        call    waitms
        call    termclear
        in      al,dx
        mov     cl,al
        and     cx,#STATIN+STATOUT+STATINT+STATERR
        xor     bx,bx
        mov     ax,#txt_etstat
        call    fail2if
        mov     si,#seqnone
        mov     bx,#STATINT
        call    termseq
        jb      termstat9
        mov     si,#seqcancel       ; the character CAN ends a sequence without an error
        call    termseq
        jb      termstat9
        mov     si,#seqwrong        ; an unknown last character sets also ERR
        mov     bx,#STATINT+STATERR
        call    termseq
termstat9:
        ret

termseq:                            ; send SI, the status after the last character has to be BX, before that INT. CF = 1: no answer
        lodsb
        call    termsend
        jb      termno
        mov     cl,al
        and     cx,#STATINT+STATERR
        push    bx
        cmp     byte ptr [si],#0
        je      termseq1
        mov     bx,#STATINT
termseq1:
        mov     ax,#txt_etstat
        call    fail2if
        pop     bx
        call    termclear           ; a write to the status register clears INT and ERR
        in      al,dx
        mov     cl,al
        and     cx,#STATINT+STATERR
        push    bx
        xor     bx,bx
        mov     ax,#txt_etstat
        call    fail2if
        pop     bx
        cmp     byte ptr [si],#0
        jne     termseq
        clc
        ret

termno:
        mov     ax,#txt_eterm
        call    error
        stc
        ret

termident:                          ; ESC [ c, ten times
        mov     cx,#10
termid1:
        push    cx
        mov     ax,#txt_da
        mov     bl,#0x63
        call    termask
        pop     cx
        jb      termno
        mov     al,results+5        ; the digit 1 is the ABS, 3 the KGS
        mov     termtype,al
        push    cx
        mov     si,#results
        mov     di,#txt_ident
        mov     cx,#5
        repe
        cmpsb
        pop     cx
        jne     termid8
        loop    termid1
        mov     ax,#txt_abs
        cmp     byte ptr termtype,#0x33
        jne     termid2
        mov     ax,#txt_kgs
termid2:
        call    remark
        call    puts
        clc
        ret
termid8:
        mov     cx,results
        mov     bx,#0x5b1b
        cmp     cx,bx
        jne     termid9
        mov     cx,results+2
        mov     bx,#0x323f
termid9:
        mov     ax,#txt_etermans
        call    fail2
        clc
        ret

termself:                           ; ESC [ 5 n: the answer is ESC [ 0 n, or ESC [ 3 n after an error in the self-test of the card
        mov     ax,#txt_dsr
        mov     bl,#0x6e
        call    termask
        jb      termno
        mov     cl,results+2
        xor     ch,ch
        mov     bx,#0x30
        mov     ax,#txt_etself
        call    fail2if
        clc
        ret

termint:                            ; interrupt at the level 7
        call    allvec
        mov     al,#0x27
        mov     bx,#int_count
        call    setvec
        call    picsingle
        call    termclear
        mov     al,#0x7f
        call    picmask
        mov     al,#0x18            ; CAN
        call    termput
        mov     ax,#500
        call    waitint
        jnb     termint1
        mov     ax,#txt_ernoint7
        call    error
termint1:
        cli
        mov     al,#0xff
        out     #PIC1,al
        mov     cx,badints
        xor     bx,bx
        mov     ax,#txt_ebadint
        call    fail2if
        br      termclear

termdiag:                           ; KGS: ESC ] asks for 15 bytes with the results of its tests. CF = 1: no answer
        mov     ax,#txt_osc
        call    termraw
        jb      termdiag8
        call    termget
        jb      termdiag8
        xor     ah,ah
        mov     cx,ax
        mov     bx,#15
        mov     ax,#txt_etdiagn
        call    fail2if
        mov     di,#results
        mov     cx,#15
termdiag1:
        push    cx
        call    termget
        pop     cx
        jb      termdiag8
        stosb
        loop    termdiag1
        mov     cl,results+1        ; bits 0 to 5: ROM, RAM, RAM of the ABG, CTC, SIO, tests broken off
        and     cx,#0x3f
        xor     bx,bx
        mov     ax,#txt_etdiag
        call    fail2if
        mov     si,#results+2       ; ROM copy, RAM data and addresses, both planes of the ABG, selection of the planes, SIO
        mov     dl,#3
termdiag2:
        lodsb
        or      al,al
        je      termdiag3
        mov     cl,al
        mov     ch,dl
        mov     bl,#0
        mov     bh,dl
        push    dx
        mov     ax,#txt_etdiagb
        call    fail2
        pop     dx
termdiag3:
        inc     dl
        cmp     dl,#11
        jb      termdiag2
        mov     ax,#txt_kgsrom
        call    remark
        call    puts
        mov     al,results+14
        call    prbyte
        clc
        ret
termdiag8:
        br      termno

termreset:                          ; ESC c: the card tests itself again, the screen is dark for some seconds
        mov     ax,#txt_ris
        call    termraw
        jnb     termwait
        br      termno
termwait:                           ; wait up to 60 s until the card works again. It takes the last character of a long command at once,
        mov     ax,#100             ; so STATIN = 0 does not tell that it is ready. CAN has no effect: INT after it does. CF = 1: no answer
        call    waitms
        call    termclear
        mov     cx,#120
termwait1:
        push    cx
        mov     dx,#TERM
        in      al,dx
        test    al,#STATIN
        jne     termwait2           ; the last CAN still waits
        mov     dx,#TERM+2
        mov     al,#0x18
        out     dx,al
termwait2:
        mov     ax,#500
        call    setlimit
termwait3:
        mov     dx,#TERM
        in      al,dx
        test    al,#STATINT
        jne     termwait4
        call    over
        jnb     termwait3
        pop     cx
        loop    termwait1
        br      termno
termwait4:
        pop     cx
        call    termclear
        clc
        ret

termpicture:                        ; KGS: ESC ^ shows the test picture for about 20 s
        call    newline
        mov     ax,#txt_picture
        call    puts
        call    newline
        mov     ax,#txt_pm
        call    termraw
        j       termwait

pattern:                            ; four lines: characters, inverse, second set, attributes
        call    newline
        mov     ax,#txt_ttitle       ; inverse title
        call    puts
        call    newline
        mov     al,#0x20
        call    patline
        mov     ax,#txt_inverse
        call    puts
        mov     al,#0x30
        call    patline
        mov     ax,#txt_normal
        call    puts
        mov     cx,#79              ; the 16 mosaic characters of the second set
        mov     al,#0xc0
pattern1:
        push    cx
        push    ax
        call    termput
        pop     ax
        pop     cx
        inc     al
        and     al,#0xcf
        loop    pattern1
        call    newline
        mov     ax,#txt_attrs
        call    puts
        br      newline

patline:                            ; 79 characters from AL on
        mov     cx,#79
patline1:
        call    putc
        inc     al
        cmp     al,#0x7f
        jb      patline2
        mov     al,#0x20
patline2:
        loop    patline1
        br      newline

; Second character set: 0C0H to 0CFH mosaic of four fields, 0D0H and 0D1H squares, 0D2H full raster. DLE, character, 16 lines
loadset:
        mov     bl,#0xc0
loadset1:
        call    loadhead
        mov     bh,#0               ; upper half: bits 0 and 1, lower half: bits 2 and 3
        test    bl,#1
        je      loadset2
        mov     bh,#0xf0
loadset2:
        test    bl,#2
        je      loadset3
        or      bh,#0x0f
loadset3:
        mov     al,bh
        mov     cx,#8
        call    loadlines
        mov     bh,#0
        test    bl,#4
        je      loadset4
        mov     bh,#0xf0
loadset4:
        test    bl,#8
        je      loadset5
        or      bh,#0x0f
loadset5:
        mov     al,bh
        mov     cx,#8
        call    loadlines
        inc     bl
        cmp     bl,#0xd0
        jne     loadset1
        call    loadhead            ; left half of a square: line above and on the left side
        mov     al,#0xff
        mov     cx,#1
        call    loadlines
        mov     al,#0x80
        mov     cx,#15
        call    loadlines
        inc     bl
        call    loadhead            ; right half
        mov     al,#0xff
        mov     cx,#1
        call    loadlines
        mov     al,#0
        mov     cx,#15
        call    loadlines
        inc     bl
        call    loadhead
        mov     bh,#8
loadset6:
        mov     al,#0xaa
        mov     cx,#1
        call    loadlines
        mov     al,#0x55
        mov     cx,#1
        call    loadlines
        dec     bh
        jne     loadset6
        ret
loadhead:
        mov     al,#0x10
        call    termput
        mov     al,bl
        j       termput
loadlines:                          ; CX times AL
        push    ax
        push    cx
        call    termput
        pop     cx
        pop     ax
        loop    loadlines
        ret

termclear:                          ; writing to the status register clears the interrupt request. DX = its address
        mov     dx,#TERM
        xor     al,al
        out     dx,al
        ret

termput:                            ; send AL when the card is ready. CF = 1: it is not
        push    ax
        mov     ax,#1000
        call    setlimit
termput1:
        mov     dx,#TERM
        in      al,dx
        test    al,#STATIN
        je      termput2
        call    over
        jnb     termput1
        pop     ax
        stc
        ret
termput2:
        pop     ax
        mov     dx,#TERM+2
        out     dx,al               ; CF = 0
        clc
        ret

termsend:                           ; send AL and wait for INT. AL = status, CF = 1: no answer
        call    termput
        jb      termsend9
        mov     ax,#1000
        call    setlimit
termsend1:
        mov     dx,#TERM
        in      al,dx
        test    al,#STATINT
        jne     termsend9           ; CF = 0
        call    over
        jnb     termsend1
termsend9:
        ret

termraw:                            ; send the text AX. An old character of the card is thrown away. CF = 1: it takes nothing
        mov     dx,#TERM+2
        push    ax
        in      al,dx
        pop     si
termraw1:
        lodsb
        or      al,al
        je      termraw9
        call    termput
        jnb     termraw1
termraw9:
        ret

; The card does not send the first character of an answer before the CPU has cleared INT of the request, also if the CPU does not
; use INT at all. The time when INT appears is not known, so it is cleared whenever it is active
termget:                            ; AL = character of the card. CF = 1: none in 500 ms
        mov     ax,#500
        call    setlimit
termget1:
        mov     dx,#TERM
        in      al,dx
        mov     ah,al
        test    ah,#STATINT
        je      termget2
        xor     al,al
        out     dx,al
termget2:
        test    ah,#STATOUT
        jne     termget3
        call    over
        jnb     termget1
        ret
termget3:
        mov     dx,#TERM+2
        in      al,dx
        clc
        ret

termask:                            ; send the text AX and read the answer up to the character BL to results. CF = 1: no answer
        call    termraw
        jb      termask9
        mov     di,#results
termask1:
        call    termget
        jb      termask9
        stosb
        cmp     al,bl
        je      termask9            ; CF = 0
        cmp     di,#results+30
        jb      termask1
        stc
termask9:
        ret

; ---------------------------------------------------------------------------------------------------------------------
; 21: display. Every part asks if the picture was right, E ends the test. A table with the answers follows
; ---------------------------------------------------------------------------------------------------------------------
t_screen:
        mov     cx,#7
        mov     di,#results+32
        mov     al,#0x2d
        rep
        stosb
        call    termident
        blo     screen9
        mov     si,#screens
screen1:
        mov     ax,#txt_clear
        call    puts
        mov     byte ptr col,#0
        push    si
        call    [si]
        pop     si
        mov     ax,#txt_question    ; line 25: name of the part, question
        call    puts
        mov     ax,2[si]
        call    puts
        mov     ax,#txt_screen
        call    puts
screen2:
        call    waitkey
        cmp     al,#0x59            ; Y, N, E
        je      screen3
        cmp     al,#0x4e
        je      screen3
        cmp     al,#0x45
        jne     screen2
screen3:
        call    putc
        mov     bx,si
        sub     bx,#screens
        shr     bx,#1
        shr     bx,#1
        mov     results+32[bx],al
        cmp     al,#0x45
        je      screen4
        add     si,#4
        cmp     si,#screens9
        jb      screen1
screen4:
        mov     ax,#txt_clear
        call    puts
        call    newline
        mov     si,#screens         ; table
        mov     di,#results+32
screen5:
        call    newline
        mov     al,#4
        call    tab
        mov     ax,2[si]
        call    puts
        mov     al,#24
        call    tab
        mov     al,[di]
        mov     bx,#txt_good
        cmp     al,#0x59
        je      screen6
        mov     bx,#txt_notdone
        cmp     al,#0x4e
        jne     screen6
        mov     bx,#txt_bad
        cmp     word ptr errs,#0xffff
        je      screen6
        inc     word ptr errs
screen6:
        mov     ax,bx
        call    puts
        inc     di
        add     si,#4
        cmp     si,#screens9
        jb      screen5
        br      newlrem
screen9:
        ret

scrbasic:                           ; four lines with both character sets, KGS: test picture
        call    loadset
        cmp     byte ptr termtype,#0x33
        jne     scrbasic1
        call    termpicture
scrbasic1:
        br      pattern

scrformat:                          ; 25 lines with 80 characters: all characters of the first set, each line begins one later
        mov     bl,#0
scrform1:
        push    bx
        mov     al,bl               ; ESC [ line H
        inc     al
        call    scrline
        mov     al,bl
        add     al,#0x20
        mov     cx,#80
scrform2:
        push    cx
        push    ax
        call    termput
        pop     ax
        pop     cx
        inc     al
        cmp     al,#0x7f
        jb      scrform3
        mov     al,#0x20
scrform3:
        loop    scrform2
        pop     bx
        inc     bl
        cmp     bl,#25
        jb      scrform1
        ret

scrline:                            ; cursor to the line AL, column 1
        push    ax
        mov     ax,#txt_csi
        call    puts
        pop     ax
        push    ax
        call    scrnum
        mov     al,#0x48
        call    putc
        pop     ax
        ret
scrnum:                             ; print AL as a decimal number
        push    cx
        xor     ah,ah
        mov     cx,#0x0100
        call    prword
        pop     cx
        ret

scrroll:                            ; up by whole lines, up line by line of the picture, down
        mov     ax,#txt_hard
        call    scrroll1
        mov     ax,#txt_softon
        call    puts
        mov     ax,#txt_soft
        call    scrroll1
        mov     ax,#txt_softoff
        call    puts
        mov     cx,#10
scrroll2:
        mov     ax,#txt_down
        call    puts
        mov     al,cl
        call    scrnum
        mov     ax,#100
        push    cx
        call    waitms
        pop     cx
        loop    scrroll2
        ret
scrroll1:
        mov     temp,ax
        mov     al,#25
        call    scrline
        mov     cx,#30
scrroll3:
        call    newline
        mov     ax,temp
        call    puts
        mov     al,#31
        sub     al,cl
        call    scrnum
        loop    scrroll3
        ret

scrcursor:                          ; each movement is checked with the question for the position, then a picture
        mov     si,#cursors
scrcur1:
        mov     ax,si
        push    si
        call    termraw
        mov     temp,si             ; behind the text
        mov     ax,#txt_cpr
        mov     bl,#0x52            ; R
        call    termask
        pop     dx
        jb      scrcur8
        mov     si,#results+2       ; ESC [ line ; column R
        call    number
        mov     ch,al
        call    number
        mov     cl,al
        mov     si,temp
        lodsw
        xchg    al,ah
        mov     bx,ax
        mov     ax,#txt_ecursor
        cmp     bx,cx
        je      scrcur3
        push    si
        call    fail2
        mov     si,dx               ; and the sequence itself
        call    scrshow
        pop     si
scrcur3:
        cmp     si,#cursors9
        jb      scrcur1
        mov     cx,#25              ; vertical tabulators again on all lines
        mov     al,#1
scrcur4:
        call    scrline
        push    ax
        mov     ax,#txt_vts
        call    puts
        pop     ax
        inc     al
        loop    scrcur4
        mov     al,#3
        call    scrline
        mov     bl,#1               ; two crossing lines of stars: column 3 * BL, lines 3 + BL and 23 - BL
scrcur5:
        mov     al,bl
        add     al,#3
        call    scrstar
        mov     al,#23
        sub     al,bl
        call    scrstar
        inc     bl
        cmp     bl,#20
        jb      scrcur5
        mov     ax,#txt_cross
        br      puts
scrcur8:
        br      termno

scrstar:
        push    ax
        mov     ax,#txt_csi
        call    puts
        pop     ax
        call    scrnum
        mov     al,#0x3b
        call    putc
        mov     al,bl
        add     al,bl
        add     al,bl
        call    scrnum
        mov     al,#0x48
        call    putc
        mov     al,#0x2a
        br      putc

number:                             ; AL = decimal number at SI, SI behind the next character
        mov     bl,#0
number1:
        lodsb
        sub     al,#0x30
        cmp     al,#10
        jnb     number9
        mov     ah,al
        mov     al,bl
        mov     bl,#10
        push    ax
        mul     bl
        mov     bl,al
        pop     ax
        add     bl,ah
        j       number1
number9:
        mov     al,bl
        ret

scrshow:                            ; print the sequence SI with ^ for control characters
        mov     al,#0x20
        call    putc
scrshow1:
        lodsb
        or      al,al
        je      number9x
        cmp     al,#0x20
        jnb     scrshow2
        push    ax
        mov     al,#0x5e
        call    putc
        pop     ax
        add     al,#0x40
scrshow2:
        call    putc
        j       scrshow1
number9x:
        ret

scrattr:                            ; 16 combinations of the attributes, then parts of the screen are erased
        xor     bl,bl
scrattr1:
        mov     al,bl
        shr     al,#1
        inc     al
        call    scrline
        test    bl,#1
        je      scrattr2
        mov     ax,#txt_right
        call    puts
scrattr2:
        mov     si,#attributes
        mov     bh,bl
        mov     cx,#4
        mov     al,bl
        call    scrnum
        mov     al,#0x20
        call    putc
scrattr3:                           ; switch on
        push    si
        shr     bh,#1
        jnb     scrattr4
        mov     ax,#txt_csi
        call    puts
        lodsb
        call    putc
        mov     al,#0x6d
        call    putc
        mov     ax,si
        call    puts
        mov     al,#0x20
        call    putc
scrattr4:
        pop     si
scrattr5:
        lodsb
        or      al,al
        jne     scrattr5
        loop    scrattr3
        mov     ax,#txt_normal
        call    puts
        inc     bl
        cmp     bl,#16
        jb      scrattr1
        mov     bl,#10              ; lines 10 to 24 full of #
scrattr6:
        mov     al,bl
        call    scrline
        mov     cx,#79
scrattr7:
        mov     al,#0x23
        call    putc
        loop    scrattr7
        inc     bl
        cmp     bl,#25
        jb      scrattr6
        mov     ax,#txt_erase
        br      puts

scrgeometry:                        ; 24 lines with 40 squares of the second set
        call    loadset
        mov     bl,#1
scrgeo1:
        mov     al,bl
        call    scrline
        mov     cx,#40
scrgeo2:
        push    cx
        mov     al,#0xd0
        call    termput
        mov     al,#0xd1
        call    termput
        pop     cx
        loop    scrgeo2
        inc     bl
        cmp     bl,#25
        jb      scrgeo1
        ret

scrvt52:                            ; mode VT52: a picture with its sequences, identification, back to the normal mode
        mov     ax,#txt_vt52
        call    puts
        mov     ax,#txt_vt52id
        mov     bl,#0x5a
        call    termask
        jb      scrvt8
        cmp     word ptr results,#0x2f1b    ; ESC /
        je      scrvt1
        mov     cx,results
        mov     bx,#0x2f1b
        mov     ax,#txt_etermans
        call    fail2
scrvt1:
        mov     ax,#txt_vt52end
        call    puts
        ret
scrvt8:
        mov     ax,#txt_vt52end
        call    puts
        br      termno

screens:
        .word   scrbasic,txt_s1
        .word   scrformat,txt_s2
        .word   scrroll,txt_s3
        .word   scrcursor,txt_s4
        .word   scrattr,txt_s5
        .word   scrgeometry,txt_s6
        .word   scrvt52,txt_s7
screens9:

seqnone:                            ; ESC [ s: no effect
        .byte   27,0x5b,0x73,0
seqcancel:                          ; ESC [ 1 CAN
        .byte   27,0x5b,0x31,0x18,0
seqwrong:                           ; ESC [ 5 x
        .byte   27,0x5b,0x35,0x78,0

cursors:                            ; sequence, position after it: line, column
        .byte   27,91,49,48,59,52,48,72,0,10,40
        .byte   27,91,51,65,0,7,40
        .byte   27,91,50,107,0,5,40
        .byte   27,91,52,66,0,9,40
        .byte   27,91,101,0,10,40
        .byte   27,91,53,67,0,10,45
        .byte   27,91,97,0,10,46
        .byte   27,91,54,68,0,10,40
        .byte   27,91,50,106,0,10,38
        .byte   27,91,50,48,71,0,10,20
        .byte   27,91,51,48,96,0,10,30
        .byte   27,91,49,50,100,0,12,30
        .byte   27,91,50,70,0,10,1
        .byte   27,91,51,69,0,13,1
        .byte   27,91,73,0,13,9
        .byte   27,91,50,73,0,13,25
        .byte   27,91,90,0,13,17
        .byte   27,91,89,0,14,17
        .byte   27,91,50,48,59,55,48,102,0,20,70
        .byte   27,69,0,21,1
        .byte   27,68,0,22,1
        .byte   27,77,0,21,1
        .byte   27,91,53,59,54,72,27,55,27,91,72,27,56,0,5,6
        .byte   27,91,57,57,65,0,1,6
        .byte   27,91,57,57,68,0,1,1
        .byte   27,91,57,57,66,0,25,1
        .byte   27,91,57,57,67,0,25,80
        .byte   27,91,57,57,59,57,57,72,0,25,80
        .byte   27,91,72,0,1,1
        .byte   27,91,51,59,53,72,27,72,9,0,3,9
        .byte   13,9,0,3,5
        .byte   27,91,103,13,9,0,3,9
        .byte   27,91,53,59,50,48,59,51,51,32,78,13,9,9,0,3,20
        .byte   27,91,49,59,57,59,49,55,59,50,53,59,51,51,59,52,49,59,52,57,59,53,55,59,54,53,59,55,51,32,78,13,9,9,0,3,17
        .byte   8,0,3,16
        .byte   10,0,4,16
        .byte   13,0,4,1
        .byte   11,0,5,1
        .byte   27,91,52,103,27,91,49,48,59,49,72,27,74,27,91,49,59,49,72,11,0,10,1
cursors9:
        .even
