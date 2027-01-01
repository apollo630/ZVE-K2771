; ---------------------------------------------------------------------------------------------------------------------
; Tests of the chips on the ZVE
; ---------------------------------------------------------------------------------------------------------------------

; 0A: timer 8253. Counters 0 and 2 have the same clock, 1.2288 MHz, counter 1 gets an eighth of it. They run for 39 ms,
; five times. Counter 2 is the clock of the USART, so no key should be pressed during this time
t_timer:
        call    mhz                 ; remark: clock of the CPU, measured with counter 0
        mov     ax,#txt_mhz
        call    puts
        call    go
        mov     byte ptr keepfast,#1        ; the counters themselves are tested here
        mov     cx,#5
timer1:
        push    cx
        mov     al,#0xb0
        out     #PITCTL,al
        call    pause
        xor     al,al
        out     #CNT2,al
        call    tstart
        call    t0start
        out     #CNT2,al
        call    elapsed
        mov     word ptr since,#0
        xor     cx,cx               ; a counter that does not count must not stop the test
timer2:
        call    elapsed
        cmp     word ptr since,#6000
        jnb     timer3
        loop    timer2
timer3:
        call    t0get
        mov     si,ax
        call    t2get
        mov     di,ax
        call    elapsed
        mov     cx,since
        shl     cx,#1
        shl     cx,#1
        shl     cx,#1
        mov     bx,si               ; counter 0 is the reference
        cmp     bx,#1000
        jb      timer6
        cmp     bx,#0xf000
        ja      timer6
        mov     ax,cx
        sub     ax,bx
        add     ax,#300
        cmp     ax,#600
        jb      timer4
        mov     ax,#txt_ecnt1
        call    fail2
timer4:
        mov     cx,di
        mov     ax,cx
        sub     ax,bx
        add     ax,#300
        cmp     ax,#600
        jb      timer5
        mov     ax,#txt_ecnt2
        call    fail2
timer5:
        pop     cx
        loop    timer1
        j       slowbaud
timer6:
        mov     ax,#txt_ecnt0
        call    error
        j       timer5

t2get:
        mov     al,#0x80
        out     #PITCTL,al
        call    pause
        in      al,#CNT2
        mov     ah,al
        call    pause
        in      al,#CNT2
        xchg    al,ah
        neg     ax
        ret

slowbaud:                           ; the same with the slow clock, because at 15 MHz the PIT could miss a byte
        call    slow
        call    baud
        br      go

baud:                               ; clock of the USART: 153.6 kHz, 9600 baud
        mov     al,#0xb6
        out     #PITCTL,al
        call    pause
        mov     al,#8
        out     #CNT2,al
        call    pause
        xor     al,al
        out     #CNT2,al
        ret

; ---------------------------------------------------------------------------------------------------------------------
; 0B: interrupt controller 8259: mask register, then interrupts of counter 0 at the level 2
; ---------------------------------------------------------------------------------------------------------------------
t_pic:
        call    go
        xor     bx,bx
pic1:
        mov     al,bl
        out     #PIC1,al
        call    pause
        in      al,#PIC1
        cmp     al,bl
        je      pic2
        xor     ah,ah
        mov     cx,ax
        mov     ax,#txt_epic
        call    fail2
pic2:
        inc     bl
        jne     pic1
        call    picsingle
        call    allvec
        mov     al,#0x22
        mov     bx,#int_count
        call    setvec
        mov     cx,#20
pic3:
        push    cx
        call    picsingle           ; masked: nothing may come
        call    t0short
        mov     al,#0xff
        call    picmask
        mov     ax,#3
        call    waitint
        mov     cx,ints
        add     cx,badints
        xor     bx,bx
        cmp     cx,bx
        je      pic4
        mov     ax,#txt_emasked
        call    fail2
pic4:
        call    picsingle
        call    t0short
        mov     al,#0xfb
        call    picmask
        mov     ax,#100
        call    waitint
        jnb     pic5
        mov     ax,#txt_ernoint2
        call    error
        pop     cx
        ret
pic5:
        call    intonce
        pop     cx
        loop    pic3
        ret

t0short:                            ; counter 0: interrupt after 1 ms
        mov     al,#0x30
        out     #PITCTL,al
        call    pause
        mov     al,#0xcd
        out     #CNT0,al
        call    pause
        mov     al,#4
        out     #CNT0,al
        ret

intonce:                            ; exactly one interrupt, and no other one, in 2 more ms
        mov     ax,#2
        call    setlimit
        sti
intonce1:
        call    over
        jnb     intonce1
        cli
        mov     cx,ints
        mov     bx,#1
        cmp     bx,cx
        je      intonce2
        mov     ax,#txt_eintnum
        call    fail2
intonce2:
        mov     cx,badints
        xor     bx,bx
        cmp     bx,cx
        je      intonce3
        mov     ax,#txt_ebadint
        call    fail2
intonce3:
        ret

; ---------------------------------------------------------------------------------------------------------------------
; 0D: checksum of the ROM: sums of the bytes at even and at odd addresses, each folded to 8 bits, are its last word
; ---------------------------------------------------------------------------------------------------------------------
t_rom:
        call    go
        mov     dx,#4
rom1:
        push    dx
        push    ds
        mov     ax,#ROMSEG
        mov     ds,ax
        xor     si,si
        xor     bx,bx
        xor     dx,dx
        mov     cx,#0x3fff
rom2:
        lodsw
        add     bl,al
        adc     bh,#0
        add     dl,ah
        adc     dh,#0
        loop    rom2
        lodsw
        pop     ds
        add     bl,bh
        add     dl,dh
        mov     bh,dl
        mov     cx,bx
        mov     bx,ax
        cmp     cx,bx
        je      rom3
        mov     ax,#txt_erom
        call    fail2
rom3:
        pop     dx
        dec     dx
        jne     rom1
        ret

; ---------------------------------------------------------------------------------------------------------------------
; 0E: bus time-out: an access without an answer has to end after 6.7 to 15 ms (nominal value 10 ms)
; ---------------------------------------------------------------------------------------------------------------------
t_timeout:
        call    go
        mov     dx,#0xffff          ; a port that does not exist
        call    t0start
        in      al,dx
        call    t0get
        call    timeout1
        call    t0start
        out     dx,al
        call    t0get
        call    timeout2
        mov     bx,memtop           ; memory that does not exist
        cmp     bx,#ROMSEG
        jnb     timeout9
        mov     es,bx
        call    t0start
        seg     es
        mov     ax,[0]
        call    t0get
        push    ds
        pop     es
        j       timeout2
timeout1:                           ; the first one is the remark of the test
        push    ax
        xor     dx,dx
        call    prms
        pop     ax
        mov     dx,#0xffff
timeout2:
        cmp     ax,#8192
        jb      timeout3
        cmp     ax,#18432
        jb      timeout9
timeout3:
        push    dx
        mov     cx,ax
        mov     bx,#12288
        mov     ax,#txt_etimeout
        call    fail2
        pop     dx
timeout9:
        ret

; ---------------------------------------------------------------------------------------------------------------------
; 0F: PPI 8255: data register of the printer (port B) with all values, handshake signal /OBF (PC1), PC7
; PC5 = 1 would switch off the computer. The printer gets no strobe, so it prints nothing
; ---------------------------------------------------------------------------------------------------------------------
t_ppi:
        call    go
        xor     bx,bx
ppi1:
        mov     al,bl
        out     #PPIB,al
        call    pause
        in      al,#PPIB
        cmp     al,bl
        je      ppi2
        xor     ah,ah
        mov     cx,ax
        mov     ax,#txt_eppib
        call    fail2
ppi2:
        inc     bl
        jne     ppi1
        call    ppimode
        mov     al,#2               ; a parity error that has not been cleared must not stop this test
        mov     bx,#int_nmi
        call    setvec
        mov     bx,#0xb2            ; bits that count: PC7 = 0, PC5 = 0, PC4 = 1, /OBF = 1
        mov     si,#0x12
        call    ppicheck
        mov     al,#0
        out     #PPIB,al
        mov     si,#0x10            ; /OBF = 0 after an output
        call    ppicheck
        mov     al,#0x0f            ; PC7 = 1
        out     #PPICTL,al
        mov     si,#0x90
        call    ppicheck
        mov     al,#0x0e
        out     #PPICTL,al
        mov     si,#0x10
        call    ppicheck

ppimode:                            ; port B in mode 1, port A input. A resistor keeps the clock of the V30IDE
        mov     al,#0x94
        out     #PPICTL,al
        call    pause
        mov     al,#9
        out     #PPICTL,al
        br      pause

ppicheck:                           ; port C: bits BL have to be SI
        call    pause
        in      al,#PPIC
        and     al,bl
        xor     ah,ah
        cmp     ax,si
        je      ppicheck9
        push    bx
        mov     cx,ax
        mov     bx,si
        mov     ax,#txt_eppic
        call    fail2
        pop     bx
ppicheck9:
        ret

; ---------------------------------------------------------------------------------------------------------------------
; 12: USART 8251 in the test loop of the ZVE (command 37H: DTR and RTS on): all 256 characters, then the interrupt
; ---------------------------------------------------------------------------------------------------------------------
t_usart:
        call    go
        call    slowbaud
        mov     al,#0x37
        call    usartinit
        in      al,#USARTD
        call    pause
        in      al,#USARTD
        xor     bx,bx
usart1:
        mov     al,bl
        out     #USARTD,al
        call    usartget
        jb      usart8
        cmp     cx,bx
        je      usart2
        mov     ax,#txt_edata
        call    fail2
usart2:
        inc     bl
        jne     usart1

        call    allvec              ; interrupt level 6
        mov     al,#0x26
        mov     bx,#int_usart
        call    setvec
        call    picsingle
        mov     al,#0xbf
        call    picmask
        mov     byte ptr usartc,#0
        mov     al,#0x5a
        out     #USARTD,al
        mov     ax,#50
        call    setlimit
        sti
usart3:
        cmp     byte ptr usartc,#0x5a       ; the sender may also interrupt, depending on the wiring of the card
        je      usart4
        call    over
        jnb     usart3
        cli
        mov     ax,#txt_ernoint6
        call    error
usart4:
        cli
        mov     cx,badints
        xor     bx,bx
        cmp     bx,cx
        je      usart9
        mov     ax,#txt_ebadint
        call    fail2
        j       usart9
usart8:
        mov     ax,#txt_eusart
        call    error
usart9:
        call    picsingle
        call    slow
        call    baud
        mov     al,#0x17
        call    usartinit
        mov     ax,#1000            ; the loop interrupts the line to the keyboard. A K7637 starts again and reports 11H
        call    setlimit
usart10:
        call    getkey
        jb      usart11
        cmp     al,#0x11
        je      usart12
usart11:
        call    over
        jnb     usart10
usart12:
        ret

int_usart:
        push    ax
        in      al,#USARTS
        test    al,#2
        je      int_usart1
        in      al,#USARTD
        seg     cs
        mov     usartc,al
int_usart1:
        br      int_eoi

usartget:                           ; wait for a character: CX. CF = 1: none, or an error in the status
        mov     ax,#20
        call    setlimit
usartget1:
        in      al,#USARTS
        test    al,#0x38
        jne     usartget8
        test    al,#2
        jne     usartget2
        call    over
        jnb     usartget1
        ret
usartget2:
        in      al,#USARTD
        xor     ah,ah
        mov     cx,ax
        ret
usartget8:
        stc
        ret

usartinit:                          ; reset, 8 bits, no parity, 2 stop bits. AL = command
        push    ax
        mov     cx,#4
        xor     al,al
usartinit1:
        call    usartcmd
        loop    usartinit1
        mov     al,#0x80
        call    usartcmd
        mov     al,#0x40
        call    usartcmd
        mov     al,#0xce
        call    usartcmd
        pop     ax
usartcmd:
        out     #USARTS,al
        call    pause
        br      pause

; ---------------------------------------------------------------------------------------------------------------------
; 13: printer interface with a test plug, which connects data lines with status lines and /STROBE with /ACK
; ---------------------------------------------------------------------------------------------------------------------
t_printer:
        cmp     byte ptr plug,#0
        jne     printer1
        mov     word ptr skip,#txt_needplug
        ret
printer1:
        call    go
        mov     byte ptr keepfast,#1        ; a clock switch would reset port C
        call    ppimode
        mov     bx,#3
        mov     si,#2               ; /OBF = 1, no interrupt request
        call    ppicheck
        mov     si,#printertab
printer2:
        lodsw                       ; AL = data, AH = status lines
        push    ax
        out     #PPIB,al
        call    pause
        pop     bx
        mov     bl,bh
        xor     bh,bh
        in      al,#PPIA
        and     ax,#0x000f
        mov     cx,ax
        cmp     bx,cx
        je      printer3
        mov     ax,#txt_eprint
        call    fail2
printer3:
        cmp     si,#printertab9
        jb      printer2
        mov     bx,#3
        mov     si,#0
        call    ppicheck            ; /OBF = 0
        call    strobe
        mov     si,#2               ; the acknowledge has set it
        call    ppicheck
        mov     al,#5               ; interrupts of the port on: request
        out     #PPICTL,al
        mov     si,#3
        call    ppicheck
        mov     al,#0xff            ; an output ends the request
        out     #PPIB,al
        mov     si,#0
        call    ppicheck
        call    allvec
        mov     al,#0x24
        mov     bx,#int_count
        call    setvec
        call    picsingle
        mov     al,#0xef
        call    picmask
        call    strobe
        mov     ax,#20
        call    waitint
        jnb     printer4
        mov     ax,#txt_ernoint4
        call    error
        j       printer5
printer4:
        call    intonce
printer5:
        call    picsingle
        br      ppimode

strobe:                             ; pulse at PC3
        mov     al,#7
        out     #PPICTL,al
        call    pause
        mov     al,#6
        out     #PPICTL,al
        br      pause

; ---------------------------------------------------------------------------------------------------------------------
; 32: registers of the chips, 20,000 accesses each. Finds rare errors, above all with the fast clock
; ---------------------------------------------------------------------------------------------------------------------
t_chips:
        in      al,#USARTS          ; right value: the status does not change as long as no key is pressed
        and     al,#0xfd
        mov     usart,al
        call    go
        mov     word ptr mixes,#0
        mov     si,#0xffff          ; distance of the last good value, none yet
        mov     cx,#20000           ; PIT: load counter 0, latch it and read it back
chips1:
        mov     ax,#0x9e37          ; another number each time
        mul     cx
        or      ax,#0x0400
        mov     bx,ax
        mov     al,#0x30
        out     #PITCTL,al
        call    pause
        mov     al,bl
        out     #CNT0,al
        call    pause
        mov     al,bh
        out     #CNT0,al
        call    pause
        xor     al,al
        out     #PITCTL,al
        call    pause
        in      al,#CNT0
        mov     ah,al
        call    pause
        in      al,#CNT0
        xchg    al,ah
        mov     dx,bx
        sub     dx,ax               ; it has counted only a few steps
        cmp     dx,#0x0200
        jnb     chips10
        mov     si,dx
        j       chips2
chips10:
        call    mixed
        jb      chips2
        push    cx
        mov     cx,ax
        mov     ax,#txt_epit
        call    fail2
        pop     cx
chips2:
        loop    chips1

        mov     cx,#20000           ; PPI: port B. Written only 80 times, a printer gets no strobe
        mov     bx,#0x0055
        mov     al,bl
        out     #PPIB,al
        call    pause
chips3:
        test    cl,cl
        jne     chips4
        not     bl
        mov     al,bl
        out     #PPIB,al
        call    pause
chips4:
        in      al,#PPIB
        cmp     al,bl
        je      chips5
        mov     di,#txt_eppib
        call    chipsfail
chips5:
        loop    chips3

        mov     cx,#20000           ; PIC: mask register
chips6:
        mov     al,cl
        out     #PIC1,al
        call    pause
        in      al,#PIC1
        mov     bl,cl
        cmp     al,cl
        je      chips7
        mov     di,#txt_epic
        call    chipsfail
chips7:
        call    pause
        loop    chips6

        mov     cx,#20000           ; USART: only read, because the keyboard receives what is written
        mov     bl,usart
chips8:
        in      al,#USARTS
        and     al,#0xfd
        cmp     al,bl
        je      chips9
        mov     di,#txt_eusarts
        call    chipsfail
chips9:
        call    pause
        loop    chips8

        mov     ax,mixes            ; remark: values latched during a count, in this run and since the start
        or      ax,ax
        je      chips12
        call    newline4
        mov     ax,#txt_mixes
        call    puts
        mov     ax,mixes
        mov     cx,#0x0100
        call    prword
        mov     ax,#txt_mixall
        call    puts
        mov     ax,mixall
        mov     cx,#0x0100
        call    prword
        mov     al,#0x29
        call    putc
chips12:
        ret

; The CPU and the PIT have different crystals. If the latch command comes at the moment of a count, the 8253 can latch a
; mixture: some bits of the old value V, the others of the new one V - 1. This is no fault of the card. At DD00 -> DCFF
; the mixture can be DD80, more than the loaded value.
; BX = loaded, AX = read value, SI = distance between both at the last good access. CF = 1: AX is such a mixture, counted.
; V can only be one of the four values around the usual distance. Changes DX
mixed:
        push    bx
        push    cx
        push    di
        cmp     si,#0xffff
        je      mixed8
        mov     dx,bx
        sub     dx,si
        dec     dx
        mov     cx,#4
mixed1:
        mov     di,dx               ; DI = bits that V and V - 1 have in common, they have to be right
        dec     di
        xor     di,dx
        not     di
        mov     bx,ax
        xor     bx,dx
        test    bx,di
        je      mixed2
        inc     dx
        loop    mixed1
mixed8:
        clc
        j       mixed9
mixed2:
        inc     word ptr mixes      ; at most 20000
        inc     word ptr mixall
        jne     mixed3
        dec     word ptr mixall     ; stops at 65535
mixed3:
        stc
mixed9:
        pop     di
        pop     cx
        pop     bx
        ret

chipsfail:                          ; text DI, AL = read value, BL = expected value
        push    cx
        xor     bh,bh
        xor     ah,ah
        mov     cx,ax
        mov     ax,di
        call    fail2
        pop     cx
        ret
