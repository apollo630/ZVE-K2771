; ---------------------------------------------------------------------------------------------------------------------
; Tests of the interface card ASP. Its Z80 chips ask for interrupts at level 3 of the PIC, which must be in cascade mode
; then, because the card gives the number: vector of the chip / 4 + 40H. After every interrupt the card needs "RETI"
; ---------------------------------------------------------------------------------------------------------------------
aspcheck:                           ; CF = 1: no ASP, the test ends
        cmp     byte ptr hasasp,#1
        jnb     aspoff
        mov     word ptr skip,#txt_noasp
        stc
        ret

aspoff:                             ; stop all chips, clear all interrupt requests. Changes AX, DX. CF = 0
        mov     al,#3
        mov     dx,#CTC0
        call    aspout4
        mov     dx,#PIOAC
        out     dx,al
        mov     dx,#PIOBC
        out     dx,al
        mov     al,#0x18
        mov     dx,#SIOAC
        out     dx,al
        mov     dx,#SIOBC
        out     dx,al
        call    pause
        xor     al,al
        mov     dx,#ASPTEST
        out     dx,al
        mov     dx,#ASPRETI
        out     dx,al
        out     dx,al
        out     dx,al
        mov     dx,#ASPEI
        out     dx,al
        clc
        ret

aspout4:                            ; AL to the four counters from DX on
        out     dx,al
        inc     dx
        inc     dx
        out     dx,al
        inc     dx
        inc     dx
        out     dx,al
        inc     dx
        inc     dx
        out     dx,al
        ret

int_asp:
        push    ax
        push    dx
        seg     cs
        inc     word ptr ints
        mov     dx,#ASPRETI
        out     dx,al
        pop     dx
        br      int_eoi

; 1A: the four counters: do they count, do they interrupt 1024 times a second?
t_aspctc:
        call    aspcheck
        jnb     aspctc1
        ret
aspctc1:
        call    go
        call    allvec
        xor     si,si               ; channel
aspctc2:
        call    aspoff
        mov     dx,si
        add     dx,si
        add     dx,#CTC0
        mov     al,#7               ; timer, clock / 16, no interrupt
        out     dx,al
        call    pause
        xor     al,al               ; 256
        out     dx,al
        xor     bx,bx               ; BL = OR of all changes
        in      al,dx
        mov     bh,al
        mov     cx,#2000
aspctc3:
        in      al,dx
        xor     al,bh
        or      bl,al
        loop    aspctc3
        mov     cl,bl
        xor     ch,ch
        mov     bx,#0xff            ; every bit has to change
        mov     ax,#txt_ectc
        call    aspcmp

        call    aspoff
        call    piccasc
        mov     dx,#CTC0
        mov     al,#0x60            ; vector
        out     dx,al
        mov     ax,si               ; channels 0 and 1: INT 58H, 2 and 3: INT 59H
        shr     ax,#1
        add     al,#0x58
        push    ax
        mov     bx,#int_asp
        call    setvec
        mov     al,#0xf7
        call    picmask
        mov     dx,si
        add     dx,si
        add     dx,#CTC0
        mov     al,#0x87            ; timer with interrupts, 2.4576 MHz / 16 / 150 = 1024 Hz
        out     dx,al
        call    pause
        mov     al,#150
        out     dx,al
        mov     ax,#50
        call    setlimit
        sti
aspctc4:
        call    over
        jnb     aspctc4
        cli
        call    aspoff
        mov     cx,ints             ; 51 +- 3
        mov     bx,#51
        mov     ax,cx
        sub     ax,#48
        cmp     ax,#7
        jb      aspctc5
        mov     ax,#txt_ectcint
        call    aspfail
aspctc5:
        mov     cx,badints
        xor     bx,bx
        mov     ax,#txt_ebadint
        call    aspcmp
        pop     ax
        mov     bx,#int_bad
        call    setvec
        inc     si
        cmp     si,#4
        jnb     aspctc6
        br      aspctc2
aspctc6:
        ret

aspcmp:                             ; error AX for channel SI if CX is not BX
        cmp     bx,cx
        je      aspcmp9
aspfail:
        push    ax
        mov     ax,si
        add     al,#0x30
        mov     txt_chann,al        ; "CHANNEL n"
        pop     ax
        call    fail2
        mov     ax,#txt_chan
        cmp     word ptr errs,#5
        jnb     aspcmp9
        call    puts
aspcmp9:
        ret

; ---------------------------------------------------------------------------------------------------------------------
; 1B: serial channels A (V.24) and B (IFSS) with 9600 baud, all 256 characters. First in the internal test loop, then with
; test plugs, if there are some
; ---------------------------------------------------------------------------------------------------------------------
t_aspsio:
        call    aspcheck
        jnb     aspsio1
        ret
aspsio1:
        call    go
        mov     byte ptr temp,#1
        call    aspsio2
        cmp     byte ptr plug,#0
        je      aspsio9
        mov     byte ptr temp,#0
        mov     ax,#txt_withplug    ; remark
        call    puts
        call    aspsio2
aspsio9:
        br      aspoff

aspsio2:
        xor     si,si
aspsio3:
        call    aspoff
        mov     dx,#ASPTEST
        mov     al,temp
        out     dx,al
        mov     dx,si               ; clock: counter 1 for channel A, counter 2 for channel B
        add     dx,si
        add     dx,#CTC1
        mov     al,#7
        out     dx,al
        call    pause
        mov     al,#1               ; 153.6 kHz
        out     dx,al
        mov     dx,si
        add     dx,si
        add     dx,#SIOAC
        mov     bx,#siotab
aspsio4:
        mov     al,[bx]
        out     dx,al
        call    pause
        inc     bx
        cmp     bx,#siotab9
        jb      aspsio4
        mov     ax,#3               ; time for the lines
        call    waitms
        sub     dx,#4               ; data register
        in      al,dx
        in      al,dx
        in      al,dx
        xor     bx,bx
aspsio5:
        mov     al,bl
        out     dx,al
        add     dx,#4
        mov     ax,#10
        call    setlimit
aspsio6:
        in      al,dx
        test    al,#1
        jne     aspsio7
        call    over
        jnb     aspsio6
        mov     cx,#0xffff          ; nothing has come: the next channel
        mov     ax,#txt_esio
        call    aspfail
        j       aspsio8
aspsio7:
        mov     al,#1               ; read register 1: parity, overrun, framing error
        out     dx,al
        call    pause
        in      al,dx
        and     al,#0x70
        mov     ah,al
        sub     dx,#4
        in      al,dx
        mov     cx,ax
        mov     ax,#txt_esiodata
        call    aspcmp
        inc     bl
        jne     aspsio5
aspsio8:
        inc     si
        cmp     si,#2
        jnb     aspsio10
        br      aspsio3
aspsio10:
        ret

; ---------------------------------------------------------------------------------------------------------------------
; 1C: parallel interface IFSP: the parity generator without a plug. With the plug (S0 to S5 and SC to D0 to D7 and DP0,
; see README.md) also the data lines, the signals S1 to S5 and the interrupt of the PIO
; Port A of the PIO: bit 7 output (0 = signal S0 on), bit 6 parity of the data, bits 0 to 4 input. Port B: data D0 to D7
; ---------------------------------------------------------------------------------------------------------------------
t_asppio:
        call    aspcheck
        jnb     asppio1
        ret
asppio1:
        call    go
        xor     si,si
        call    pioinit
        xor     bx,bx
asppio2:
        mov     al,bl
        mov     dx,#PIOBD
        out     dx,al
        call    pause
        mov     dx,#PIOAD
        in      al,dx
        and     al,#0x40
        mov     cl,al
        xor     ch,ch
        or      bl,bl               ; odd parity: DP0 = 1 if the number of ones is even
        mov     al,#0
        jnp     asppio3
        mov     al,#0x40
asppio3:
        push    bx
        mov     dl,bl
        mov     bl,al
        mov     bh,dl               ; the data in the high byte
        mov     ch,dl
        mov     ax,#txt_epar
        call    fail2if
        pop     bx
        inc     bl
        jne     asppio2
        cmp     byte ptr plug,#0
        jne     asppio4
        mov     ax,#txt_noplug
        call    puts
        br      aspoff
asppio4:
        mov     si,#piotab          ; data, signals, expected value
asppio5:
        lodsb
        mov     dx,#PIOBD
        out     dx,al
        mov     bh,al
        lodsb
        mov     dx,#ASPS
        out     dx,al
        or      bh,al
        lodsb
        mov     bl,al
        mov     ax,#1
        call    waitms
        mov     dx,#PIOAD
        in      al,dx
        mov     ch,bh
        mov     cl,al
        mov     ax,#txt_eifsp
        call    fail2if
        cmp     si,#piotab9
        jb      asppio5

        call    allvec              ; interrupt when S0 goes on
        call    piccasc
        mov     al,#0x5a
        mov     bx,#int_asp
        call    setvec
        mov     al,#0xf7
        call    picmask
        mov     dx,#PIOAC
        mov     al,#0x83
        out     dx,al
        mov     ax,#3
        call    waitint
        xor     bx,bx
        mov     cx,ints
        mov     ax,#txt_ebadint
        call    fail2if
        mov     dx,#PIOAD
        xor     al,al
        out     dx,al
        mov     ax,#20
        call    waitint
        jnb     asppio6
        mov     ax,#txt_ernoint3
        call    error
asppio6:
        xor     bx,bx
        mov     cx,badints
        mov     ax,#txt_ebadint
        call    fail2if
        call    pioinit
        br      aspoff

fail2if:                            ; error AX if CX is not BX
        cmp     bx,cx
        je      fail2if9
        call    fail2
fail2if9:
        ret

pioinit:
        call    aspoff
        mov     dx,#PIOAD           ; S0 off
        mov     al,#0x80
        out     dx,al
        mov     dx,#ASPS
        xor     al,al
        out     dx,al
        mov     dx,#PIOBD
        out     dx,al
        mov     dx,#PIOAC
        mov     bx,#pioatab
        mov     cx,#5
        call    pioinit1
        mov     dx,#PIOBC
        mov     cx,#2
pioinit1:
        mov     al,[bx]
        out     dx,al
        call    pause
        inc     bx
        loop    pioinit1
        ret

pioatab:                            ; vector, mode 3 (single bits), bit 7 output, interrupt if bit 0 = 1
        .byte   0x68,0xff,0x7f,0x37,0xfe
        .byte   0x4c,0x0f           ; port B: vector, mode 0 (output)
siotab:                             ; reset, clock / 16, 1 stop bit, no parity, no interrupts, receiver, sender, RTS
        .byte   0x18,4,0x44,1,0,3,0xc1,5,0xea
siotab9:
piotab:
        .byte   0x01,0x00,0x81, 0x02,0x00,0x82, 0x04,0x00,0x84, 0x08,0x00,0x88
        .byte   0x10,0x00,0x81, 0x20,0x00,0x82, 0x40,0x00,0x84, 0x80,0x00,0x88
        .byte   0x00,0x02,0xd2, 0x00,0x04,0xd4, 0x00,0x08,0xd8, 0x00,0x10,0xd0, 0x00,0x20,0xd0
piotab9:
        .even

; ---------------------------------------------------------------------------------------------------------------------
; 1D: terminal card ABS or KGS: identification (ESC [ c) and its interrupt at the level 7
; ---------------------------------------------------------------------------------------------------------------------
t_term:
        call    go
        mov     cx,#10
term1:
        push    cx
        call    termask
        blo     term7
        mov     di,#results         ; read up to "c"
term2:
        mov     ax,#500
        call    setlimit
term3:
        mov     dx,#TERM
        in      al,dx
        test    al,#1
        jne     term4
        call    over
        jnb     term3
        j       term7
term4:
        mov     dx,#TERM+2
        in      al,dx
        stosb
        cmp     di,#results+30
        jnb     term5
        cmp     al,#0x63
        jne     term2
term5:
        cmp     word ptr results,#0x5b1b    ; ESC [
        jne     term8
        pop     cx
        cmp     cx,#10              ; remark: the first answer
        jne     term6
        push    cx
        xor     al,al
        stosb
        mov     si,#results+1
term51:
        lodsb
        or      al,al
        je      term52
        call    putprint
        j       term51
term52:
        pop     cx
term6:
        loop    term1

        call    allvec
        mov     al,#0x27
        mov     bx,#int_count
        call    setvec
        call    picsingle
        call    termclear
        mov     al,#0x7f
        call    picmask
        call    termask
        jb      term71
        mov     ax,#500
        call    waitint
        jnb     term61
        mov     ax,#txt_ernoint7
        call    error
term61:
        mov     cx,badints
        xor     bx,bx
        mov     ax,#txt_ebadint
        call    fail2if
        mov     ax,#100             ; fetch the rest of the answer
        call    setlimit
term62:
        mov     dx,#TERM
        in      al,dx
        test    al,#1
        je      term63
        mov     dx,#TERM+2
        in      al,dx
term63:
        call    over
        jnb     term62
        j       termclear
term7:
        pop     cx
term71:
        mov     ax,#txt_eterm
        call    error
termclear:                          ; writing to the status register clears the interrupt request
        mov     dx,#TERM
        xor     al,al
        out     dx,al
        ret
term8:
        pop     cx
        mov     cx,results
        mov     bx,#0x5b1b
        mov     ax,#txt_etermans
        call    fail2
        j       termclear

termask:                            ; ESC [ c. CF = 1: the card takes no characters
        mov     dx,#TERM+2
        in      al,dx
        mov     si,#txt_da
termask1:
        mov     ax,#1000
        call    setlimit
termask2:
        mov     dx,#TERM
        in      al,dx
        test    al,#2
        je      termask3
        call    over
        jnb     termask2
        ret
termask3:
        lodsb
        or      al,al
        je      termask9
        mov     dx,#TERM+2
        out     dx,al
        j       termask1
termask9:
        ret
