;==============================================================================
; screen.s - test of the terminal card ABS or KGS/ABG
;
; RESET sets OBF and IBF, then the card runs its own self test. When this is ready, the KGS manual (section 3.2.2)
; describes a dialogue: both sides make a blind read, the CPU sends AA, the card answers 55, the CPU sends 55, the card
; sets INT and ERR, the CPU clears them, and the card sends a byte with the errors that it has found.
;==============================================================================

;------------------------------------------------------------------------------
; Wait until the card is ready: IBF = 0. Without a card this ends with the fatal error 4, after about T_SCREEN
; A missing card looks ready, because an access without an answer reads 00 after its time-out. So the time of an access counts,
; too: it is repeated for T_SCREEN, a card that answers later is accepted.
;------------------------------------------------------------------------------
screen_wait:
        mov     cx,#T_SCREEN/100

screen_wait_next:
        mov     ax,#T_SCREEN
        mov     bl,#ABS_IBF
        call    screen_free
        jb      screen_wait_failed
        call    general_start
        mov     dx,#ABS_STAT
        in      al,dx
        call    general_stop            ; CF = 0: 7 to 15 ms, the ZVE had to end the access
        jb      screen_wait_end
        mov     ax,#100
        call    time_wait
        loop    screen_wait_next

screen_wait_failed:
        mov     al,#1                   ; one series of beeps
        br      fatal_screen

screen_wait_end:
        ret

;------------------------------------------------------------------------------
; Wait until all status bits BL are 0 or 1, at most AX or T_ANSWER milliseconds. Out: AL = status, CF = 1: time is over
;------------------------------------------------------------------------------
screen_ready:
        mov     ax,#T_ANSWER
        mov     bl,#ABS_IBF

screen_free:                            ; wait for 0
        mov     bh,#0
        jmp     screen_bits

screen_set:                             ; wait for 1
        mov     ax,#T_ANSWER
        mov     bh,bl

screen_bits:
        push    dx
        mov     dx,#ABS_STAT
        call    time_set

screen_bits_loop:
        in      al,dx
        push    ax
        and     al,bl
        cmp     al,bh
        pop     ax
        je      screen_bits_end         ; CF = 0
        call    time_over
        jnb     screen_bits_loop

screen_bits_end:
        pop     dx
        ret

;------------------------------------------------------------------------------
; Test ABS or KGS/ABG
; Dots, "?" means: 1 no graphics card ABG, 2 check sum of the EPROMs of the card, 3 self test of the card, 4 wrong
; data, 5 ERR, 6 INT, 7 IBF, 8 OBF. The card checks the same signals from its side.
; If the CPU cannot send or gets wrong data, there is no use in a message on the screen: fatal error 4. But if OBF
; was 0 at the begin, the card had no RESET (the ACT was started by a program). Then it prints the two test bytes as
; characters and works on.
;------------------------------------------------------------------------------
SCR_OBF = 0x01                  ; error bits in CL
SCR_IBF = 0x02
SCR_INT = 0x04
SCR_ERR = 0x08
SCR_DATA = 0x10

test_screen:
        xor     cx,cx                   ; CL = errors, CH = status after RESET
        mov     dx,#ABS_STAT
        in      al,dx
        mov     ch,al
        test    al,#ABS_OBF
        jne     screen_t1
        or      cl,#SCR_OBF

screen_t1:
        test    al,#ABS_INT
        je      screen_t2
        or      cl,#SCR_INT

screen_t2:
        test    al,#ABS_ERR
        je      screen_t3
        or      cl,#SCR_ERR

screen_t3:
        mov     dx,#ABS_DATA            ; blind read clears OBF
        in      al,dx
        mov     bl,#ABS_OBF
        mov     ax,#T_ANSWER
        call    screen_free
        jnb     screen_t4
        or      cl,#SCR_OBF

screen_t4:
        call    screen_ready
        jnb     screen_t5
        or      cl,#SCR_IBF

screen_t5:
        mov     al,#0xaa                ; AA, the answer is 55
        out     dx,al
        mov     bl,#ABS_OBF
        call    screen_set
        jnb     screen_t6
        or      cl,#SCR_OBF

screen_t6:
        in      al,dx
        cmp     al,#0x55
        je      screen_t7
        or      cl,#SCR_DATA

screen_t7:
        call    screen_ready
        jnb     screen_t8
        or      cl,#SCR_IBF

screen_t8:
        mov     al,#0x55                ; 55, the card sets INT and ERR
        out     dx,al
        mov     bl,#ABS_INT+ABS_ERR
        call    screen_set
        test    al,#ABS_INT
        jne     screen_t9
        or      cl,#SCR_INT

screen_t9:
        test    al,#ABS_ERR
        jne     screen_t10
        or      cl,#SCR_ERR

screen_t10:
        mov     al,#0xff                ; clear both, the card sends its errors
        mov     dx,#ABS_STAT
        out     dx,al
        mov     bl,#ABS_OBF
        call    screen_set
        jnb     screen_t11
        or      cl,#SCR_OBF
        jmp     screen_fatal

screen_t11:
        mov     dx,#ABS_DATA
        in      al,dx
        or      cl,al

screen_fatal:
        mov     dx,#ABS_STAT
        out     dx,al
        test    ch,#ABS_OBF
        je      screen_dots
        mov     al,cl
        and     al,#SCR_IBF+SCR_DATA
        je      screen_dots
        shr     al,#1                   ; 1 = IBF, 2 = data, 3 = both
        mov     ah,al
        shr     al,#1
        shr     al,#1
        or      al,ah
        and     al,#3
        br      fatal_screen

screen_dots:
        mov     ch,#8

screen_dots_next:
        shl     cl,#1
        call    act_dot
        dec     ch
        jne     screen_dots_next
        ret

;------------------------------------------------------------------------------
; Set the modes of the screen back: no smooth scrolling, no automatic new line
;------------------------------------------------------------------------------
screen_reset:
        call    act_print
        .byte   0x1b
        .asciz  "[?4;?7l"
        ret
