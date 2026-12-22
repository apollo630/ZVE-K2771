;==============================================================================
; act_abs.s - ACT: test of the screen controller ABS or KGS/ABG
;
; A7100 monitor/ACT ROM V1.1 (ZVE K2771.10), offset 0x3c46 of segment F800
;==============================================================================

;------------------------------------------------------------------------------
; Test of the ABS (alphanumeric terminal card) or KGS/ABG (graphics)
; Ports: 0200 status (read) and interrupt reset (write), 0202 data. The test
; runs before the first character is sent to the ABS. Result in AX and
; act_abs_bits.
; Status bits: 0 OBF (character for the CPU), 1 IBF (character from the CPU
; not read yet), 2 INT, 7 ERR. INT and ERR are cleared together by writing any
; value to the status port.
; Result bits: 0 OBF, 1 IBF, 2 INT, 3 ERR, 4 data, 5 self test of the ABS/KGS
; (except bits 6 and 7), 6 its EPROM check sum, 7 graphics card ABG. The card
; checks the same signals from its side; its error byte is ORed to the result.
; The sequence is described in the KGS manual, section 3.2.2: RESET sets OBF
; and IBF, both sides make a blind read, CPU sends AA, card answers 55, CPU
; sends 55, card sets INT and ERR, CPU clears them, card sends the error byte.
;------------------------------------------------------------------------------
abs_test:
        push    bp
        mov     bp,sp
        seg     cs                      ; console is not the ABS: no test
        cmp     byte ptr [cfg_has_abs],#0
        jne     abs_test_start
        pop     bp
        ret

abs_test_start:
        push    bx
        push    cx
        push    si
        mov     bx,#0x0200              ; status port
        mov     cx,#0x0202              ; data port
        xor     si,si                   ; errors
        mov     dx,bx
        in      al,dx
        test    al,#1                   ; RESET sets OBF = 1
        jne     abs_t1
        or      si,#w_1

abs_t1:
        test    al,#4                   ; no interrupt
        je      abs_t2
        or      si,#w_4

abs_t2:
        test    al,#0x80                ; no error
        je      abs_t3
        or      si,#w_8

abs_t3:
        mov     dx,cx                   ; blind read, OBF gets 0
        in      al,dx
        mov     ax,#1                   ; 1 ms
        call    delay_ms                ; delay, AX = milliseconds
        mov     dx,bx
        in      al,dx
        test    al,#1
        je      abs_t4
        or      si,#w_1

abs_t4:
        test    al,#2                   ; IBF = 0: the ABS has made its blind read, too
        je      abs_t5
        or      si,#w_2

abs_t5:
        mov     al,#0xaa                ; send AA, the ABS answers with 55
        mov     dx,cx
        out     dx,al
        mov     ax,#1
        call    delay_ms                ; delay, AX = milliseconds
        mov     dx,bx
        in      al,dx
        test    al,#1
        jne     abs_t6
        or      si,#w_1

abs_t6:
        mov     dx,cx
        in      al,dx
        cmp     al,#0x55
        je      abs_t7
        or      si,#w_10

abs_t7:
        mov     dx,cx
        in      al,dx                   ; reads the data port again, the status port was probably meant: with 55
                                        ; bit 1 is 0, so this check never finds an error
        test    al,#2
        je      abs_t8
        or      si,#w_2

abs_t8:
        mov     dx,cx                   ; send 55: the ABS sets INT and ERR
        mov     al,#0x55
        out     dx,al
        mov     ax,#1
        call    delay_ms                ; delay, AX = milliseconds
        mov     dx,bx
        in      al,dx
        test    al,#4
        jne     abs_t9
        or      si,#w_4

abs_t9:
        test    al,#0x80
        jne     abs_t10
        or      si,#w_8

abs_t10:
        mov     al,#0xff                ; clear INT and ERR
        out     dx,al
        mov     ax,#1
        call    delay_ms                ; delay, AX = milliseconds
        in      al,dx
        test    al,#1
        jne     abs_t11
        or      si,#w_1

abs_t11:
        xor     ax,ax
        mov     dx,cx                   ; error byte of the ABS
        in      al,dx
        or      si,ax
        xor     ax,ax
        mov     dx,bx                   ; clear INT and ERR
        out     dx,al
        or      ax,si
        mov     [act_abs_bits],al
        pop     si
        pop     cx
        pop     bx
        pop     bp
        ret
