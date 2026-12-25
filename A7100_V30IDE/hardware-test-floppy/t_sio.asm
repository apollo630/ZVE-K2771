; ---------------------------------------------------------------------------------------------------------------------
; 1B: serial interfaces of the ASP: channel A of the SIO is the V.24 interface S2, channel B the current loop IFSS
; POLLING:       256 characters with even parity through each channel
; INTERRUPTS:    receivers and transmitters of both channels ask at the same time, the order must be right
; Only with the test plugs, see README.md:
; PLUG:          POLLING again, through the drivers
; ENABLE:        the lines /CTS and /DCD enable the transmitter and the receiver ("auto enables")
; STATUS LINES:  ten changes of the lines, each one must give one interrupt with the right status
; SYNCHRONOUS:   block 40 to FF with 19.2 kbit/s through S2, both directions with interrupts, checksum and CRC
; ---------------------------------------------------------------------------------------------------------------------
t_aspsio:
        call    aspcheck
        jnb     aspsio1
        ret
aspsio1:
        call    go
        call    newline4
        mov     byte ptr temp,#1    ; internal loop
        mov     ax,#txt_spoll
        call    puts
        call    siopoll
        mov     ax,#txt_sint
        call    sioname
        call    sioorder
        cmp     byte ptr plug,#0
        je      aspsio9
        mov     byte ptr temp,#0
        mov     ax,#txt_splug
        call    sioname
        call    siopoll
        mov     ax,#txt_sauto
        call    sioname
        call    sioauto
        mov     ax,#txt_sline
        call    sioname
        call    siolines
        mov     ax,#txt_ssync
        call    sioname
        call    siosync
aspsio9:
        br      aspoff

sioname:
        call    remark4
        br      puts

siopoll:
        xor     si,si
siop3:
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
siop4:
        mov     al,[bx]
        out     dx,al
        call    pause
        inc     bx
        cmp     bx,#siotab9
        jb      siop4
        mov     ax,#3               ; time for the lines
        call    waitms
        sub     dx,#4               ; data register
        in      al,dx
        in      al,dx
        in      al,dx
        xor     bx,bx
siop5:
        mov     al,bl
        out     dx,al
        add     dx,#4
        mov     ax,#10
        call    setlimit
siop6:
        in      al,dx
        test    al,#1
        jne     siop7
        call    over
        jnb     siop6
        mov     cx,#0xffff          ; nothing has come: the next channel
        mov     ax,#txt_esio
        call    aspfail
        j       siop8
siop7:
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
        jne     siop5
siop8:
        inc     si
        cmp     si,#2
        jnb     siop10
        br      siop3
siop10:
        ret


sioclock:                           ; clock of channel A: counter 1 with AH, channel B: counter 2 with AL, clock / 16
        push    ax
        mov     al,#7
        mov     dx,#CTC1
        out     dx,al
        call    pause
        pop     ax
        push    ax
        xchg    al,ah
        out     dx,al
        call    pause
        mov     al,#7
        mov     dx,#CTC2
        out     dx,al
        call    pause
        pop     ax
        out     dx,al
        ret

sioset:                             ; bytes from BX to CX to the control register DX
        mov     al,[bx]
        out     dx,al
        call    pause
        inc     bx
        cmp     bx,cx
        jb      sioset
        ret

siostat:                            ; AL = status register 1 of the channel DX
        mov     al,#1
        out     dx,al
        call    pause
        in      al,dx
        ret

; Interrupts. The number of the interrupt tells the source: 5C transmitter or status of channel B, 5D receiver B, 5E and 5F
; the same for channel A. The routine writes 0 to 3 to [siolog], [siostate] gets the status register 0. [siomode] = 0:
; order, 1: status lines, 2: block transfer
; ---------------------------------------------------------------------------------------------------------------------
siovec:                             ; set the vectors, start the PIC
        push    ax
        mov     siomode,al
        call    allvec
        mov     al,#0x5c
        mov     bx,#int_sio0
        call    setvec
        mov     al,#0x5d
        mov     bx,#int_sio1
        call    setvec
        mov     al,#0x5e
        mov     bx,#int_sio2
        call    setvec
        mov     al,#0x5f
        mov     bx,#int_sio3
        call    setvec
        call    piccasc
        mov     al,#0xf7
        call    picmask
        mov     word ptr siologn,#0
        mov     word ptr rxcount,#0
        pop     ax
        ret

int_sio0:
        push    ax
        mov     al,#0
        jmp     int_sio
int_sio1:
        push    ax
        mov     al,#1
        jmp     int_sio
int_sio2:
        push    ax
        mov     al,#2
        jmp     int_sio
int_sio3:
        push    ax
        mov     al,#3
int_sio:
        push    bx
        push    dx
        push    ds
        push    cs
        pop     ds
        mov     bx,siologn
        cmp     bx,#32
        jnb     intsio1
        mov     siolog[bx],al
        inc     word ptr siologn
intsio1:
        mov     dx,#SIOAC
        test    al,#2
        jne     intsio2
        mov     dx,#SIOBC
intsio2:
        test    al,#1
        jne     intsio5
        cmp     byte ptr siomode,#1
        jb      intsio3
        ja      intsio4
        call    siostat0            ; status lines
        mov     siostate,al
        mov     al,#0x10            ; look at the lines again
        out     dx,al
        jmp     intsio9
intsio3:
        mov     al,#0x28            ; order: no more characters
        out     dx,al
        jmp     intsio9
intsio4:                            ; block transfer: next character
        mov     al,txnext
        or      al,al
        je      intsio3             ; the last one was FF. The sender adds the CRC and then synchronisation characters
        inc     byte ptr txnext
        sub     dx,#4
        out     dx,al
        jmp     intsio9
intsio5:                            ; receiver
        mov     al,#1
        out     dx,al
        call    pause
        in      al,dx
        and     al,#0x70
        cmp     byte ptr siomode,#2
        jne     intsio6
        and     al,#0x20            ; the bit for the CRC is not used here
intsio6:
        or      siostate,al
        sub     dx,#4
        in      al,dx
        mov     bx,rxcount
        cmp     bx,#255
        jnb     intsio9
        mov     buffer1[bx],al
        inc     word ptr rxcount
intsio9:
        mov     dx,#ASPRETI
        out     dx,al
        mov     al,#0x20
        out     #PIC0,al
        pop     ds
        pop     dx
        pop     bx
        pop     ax
        iret

siostat0:                           ; AL = status register 0
        in      al,dx
        ret

; Order of the interrupts. All four sources wait while the CPU does not accept an interrupt
; ---------------------------------------------------------------------------------------------------------------------
sioorder:
        call    aspoff
        mov     al,temp
        mov     dx,#ASPTEST
        out     dx,al
        mov     ax,#0x0101          ; 153.6 kHz: 9600 baud
        call    sioclock
        mov     al,#0
        call    siovec
        mov     byte ptr siostate,#0
        mov     dx,#SIOBC           ; the vector is in channel B
        mov     bx,#siovtab
        mov     cx,#siovtab9
        call    sioset
        mov     dx,#SIOAC
        mov     bx,#siotab
        mov     cx,#siotab9
        call    sioset
        mov     dx,#SIOBC
        mov     bx,#siotab+1        ; without the reset
        call    sioset
        mov     ax,#3
        call    waitms
        mov     dx,#SIOAD
        in      al,dx
        in      al,dx
        in      al,dx
        mov     dx,#SIOBD
        in      al,dx
        in      al,dx
        in      al,dx
        mov     dx,#SIOAC
        mov     bx,#sioitab
        mov     cx,#sioitab9
        call    sioset
        mov     dx,#SIOBC
        mov     bx,#sioitab
        call    sioset
        mov     dx,#SIOAD
        mov     al,#0x55
        out     dx,al
        mov     dx,#SIOBD
        mov     al,#0xaa
        out     dx,al
        mov     ax,#5
        call    waitms
        mov     dx,#ASPEI
        out     dx,al
        mov     ax,#5
        call    sioint
        xor     bx,bx               ; receiver A, transmitter A, receiver B, transmitter B
        mov     dx,#4
sioorder1:
        mov     al,siolog[bx]
        xor     ah,ah
        cmp     bx,siologn
        jb      sioorder2
        mov     ax,#0xffff          ; none
sioorder2:
        mov     cx,ax
        dec     dx
        inc     bx
        cmp     cx,dx
        je      sioorder3
        push    bx
        push    dx
        mov     bx,dx
        mov     ax,#txt_esioord
        call    fail2
        pop     dx
        pop     bx
sioorder3:
        or      dx,dx
        jne     sioorder1
        mov     cx,siologn
        mov     bx,#4
        cmp     cx,bx
        je      sioorder4
        mov     ax,#txt_esion
        call    fail2
sioorder4:
        mov     cx,buffer1
        mov     bx,#0xaa55
        cmp     cx,bx
        je      sioorder5
        mov     ax,#txt_esiodat2
        call    fail2
sioorder5:
        call    siobad
        ret

sioint:                             ; accept interrupts for AX ms
        call    setlimit
        sti
sioint1:                            ; the same with a limit that has been set
        call    over
        jnb     sioint1
        cli
        ret

siobad:                             ; interrupts with a wrong number, errors of the receivers
        mov     cx,badints
        xor     bx,bx
        cmp     cx,bx
        je      siobad1
        mov     ax,#txt_ebadint
        call    fail2
siobad1:
        cmp     byte ptr siomode,#1
        je      siobad2
        mov     cl,siostate
        xor     ch,ch
        cmp     cx,bx
        je      siobad2
        mov     ax,#txt_esiorr
        call    fail2
siobad2:
        ret

; External enable: /CTS enables the transmitter, /DCD the receiver. Nothing may be sent before
; ---------------------------------------------------------------------------------------------------------------------
sioauto:
        xor     si,si
sioauto1:
        call    aspoff
        mov     ax,#0x0101
        call    sioclock
        mov     dx,si
        add     dx,si
        add     dx,#SIOAC
        mov     bx,#sioatab
        mov     cx,#sioatab9
        call    sioset
        mov     ax,#3
        call    waitms
        sub     dx,#4
        in      al,dx
        in      al,dx
        in      al,dx
        mov     al,#0x55
        or      si,si
        je      sioauto2
        mov     al,#0xaa
sioauto2:
        mov     ah,al
        out     dx,al
        add     dx,#4
        push    ax
        mov     ax,#5
        call    waitms
        call    siostat             ; bit 0 = 1: everything has been sent
        mov     cl,al
        in      al,dx               ; bit 0 = 1: a character has come
        shl     al,#1
        or      cl,al
        and     cx,#3
        xor     bx,bx
        mov     ax,#txt_esioauto
        call    aspcmp
        mov     al,#5               ; RTS and DTR on
        out     dx,al
        call    pause
        mov     al,#0xea
        out     dx,al
        or      si,si
        je      sioauto3
        push    dx                  ; channel B: the signals of the test register
        mov     dx,#ASPTEST
        mov     al,#6
        out     dx,al
        pop     dx
sioauto3:
        mov     ax,#5
        call    waitms
        call    siostat
        and     al,#0x70
        mov     ch,al
        in      al,dx
        and     al,#1
        pop     bx
        mov     bl,bh
        xor     bh,bh
        cmp     al,#1
        mov     ax,#txt_esio
        je      sioauto4
        mov     cx,#0xffff
        call    aspfail
        jmp     sioauto5
sioauto4:
        sub     dx,#4
        in      al,dx
        mov     cl,al
        mov     ax,#txt_esiodata
        call    aspcmp
sioauto5:
        inc     si
        cmp     si,#2
        jnb     sioauto6
        br      sioauto1
sioauto6:
        ret

; Status lines. Table: signals of channel A (DTR 80, RTS 02), test register (140: 02, 141: 04), channel that has to notice
; it, its lines afterwards (CTS 20, DCD 08). The plug may connect 140 and 141 with 107 (CTS of channel B) and 142 (DCD) in
; both ways, so that only the number of active lines counts there
; ---------------------------------------------------------------------------------------------------------------------
siolines:
        call    aspoff
        mov     al,#1
        call    siovec
        mov     dx,#SIOBC
        mov     bx,#siovtab
        mov     cx,#siovtab9
        call    sioset
        mov     bx,#sioltab
        mov     cx,#sioltab9
        call    sioset
        mov     dx,#SIOAC
        mov     bx,#sioltab
        call    sioset
        mov     dx,#ASPEI
        out     dx,al
        mov     ax,#5
        call    sioint
        mov     word ptr badints,#0
        mov     bx,#sioline
siolines1:
        push    bx
        mov     word ptr siologn,#0
        mov     byte ptr siostate,#0xff
        mov     dx,#SIOAC
        mov     al,#5
        out     dx,al
        call    pause
        mov     al,[bx]
        or      al,#0x60
        out     dx,al
        mov     dx,#ASPTEST
        mov     al,1[bx]
        out     dx,al
        mov     ax,#3
        call    sioint
        mov     cl,siostate         ; number of interrupts and status, 0 if there was none
        and     cl,#0x28
        mov     ch,siologn
        mov     bl,2[bx]
        xor     bh,bh
        mov     si,bx
        pop     bx
        push    bx
        mov     ax,3[bx]
        mov     ah,#1               ; expected: one interrupt
        or      si,si
        je      siolines2
        cmp     al,#8               ; channel B: one line is active, 08 or 20
        jne     siolines2
        cmp     cl,#0x20
        jne     siolines2
        mov     al,#0x20
siolines2:
        mov     bx,ax
        cmp     cx,bx
        jne     siolines3
        mov     al,siolog           ; the right channel?
        mov     ah,#2
        or      si,si
        je      siolines4
        mov     ah,#0
siolines4:
        cmp     al,ah
        je      siolines5
siolines3:
        mov     ax,#txt_esioline
        call    aspfail
siolines5:
        pop     bx
        add     bx,#4
        cmp     bx,#sioline9
        jb      siolines1
        br      siobad

; Synchronous transfer: the synchronisation character 16, the block 40 to FF, CRC-16, and again synchronisation characters,
; which the receiver leaves out
; ---------------------------------------------------------------------------------------------------------------------
siosync:
        call    aspoff
        mov     ax,#0x0401          ; 38.4 kHz, the plug gives half of it back
        call    sioclock
        mov     al,#2
        call    siovec
        mov     byte ptr siostate,#0
        mov     byte ptr txnext,#0x41
        mov     dx,#SIOBC
        mov     bx,#siovtab
        mov     cx,#siovtab9
        call    sioset
        mov     dx,#SIOAC
        mov     bx,#siostab
        mov     cx,#siostab9
        call    sioset
        mov     ax,#5               ; a few synchronisation characters
        call    waitms
        mov     bx,#siostab9
        mov     cx,#siostab8
        call    sioset
        mov     ax,#250             ; 194 characters take 81 ms, with the clock switch in the other position 40 ms
        call    setlimit
        mov     dx,#ASPEI
        out     dx,al
        mov     al,#0x40            ; first character. The next one is needed 0.4 ms later
        mov     dx,#SIOAD
        out     dx,al
        mov     dx,#SIOAC
        mov     al,#0xc0            ; the CRC follows when no more characters come
        out     dx,al
        sti
        call    sioint1
        mov     dx,#SIOAC
        mov     al,#0x18
        out     dx,al
        mov     cx,rxcount
        mov     bx,#194
        cmp     cx,bx
        jnb     siosync1
        mov     ax,#txt_esiocnt
        call    fail2
        jmp     siosync9
siosync1:
        mov     si,#buffer1         ; checksum of the data, CRC of the data
        xor     dx,dx
        xor     bx,bx
        mov     cx,#192
siosync2:
        lodsb
        add     dl,al
        adc     dh,#0
        xor     bl,al
        mov     ah,#8
siosync3:
        shr     bx,#1
        jnb     siosync4
        xor     bx,#0xa001
siosync4:
        dec     ah
        jne     siosync3
        loop    siosync2
        push    bx
        mov     cx,dx
        mov     bx,#0x77a0          ; 40 + 41 + ... + FF
        cmp     cx,bx
        je      siosync5
        mov     ax,#txt_esiosum
        call    fail2
siosync5:
        pop     bx
        mov     cx,[si]
        cmp     cx,bx
        je      siosync9
        mov     ax,#txt_esiocrc
        call    fail2
siosync9:
        br      siobad

siotab:                             ; reset, clock / 16, 1 stop bit, even parity, no interrupts, receiver, sender, RTS
        .byte   0x18,4,0x47,1,0,3,0xc1,5,0xea
siotab9:
siovtab:                            ; channel B: reset, vector 70H, its bits 1 to 3 tell the source
        .byte   0x18,2,0x70,1,0x04
siovtab9:
sioitab:                            ; interrupts for every character and the transmitter, vector with the source
        .byte   0x30,0x28,1,0x16
sioitab9:
sioatab:                            ; as siotab, but /CTS and /DCD enable transmitter and receiver, RTS and DTR off
        .byte   0x18,4,0x47,1,0,3,0xe1,5,0x68
sioatab9:
sioltab:                            ; clock / 16, receiver off, sender off, interrupts for the status lines
        .byte   4,0x44,3,0xc0,5,0x60,0x10,0x10,1,0x05
sioltab9:
siostab:                            ; reset, synchronous, one character 16, sender with CRC-16, no RTS; receiver: search the
        .byte   0x18,4,0x00,6,0x16,7,0x16,5,0x6d,3,0xd3     ; character, leave it out later
siostab9:
        .byte   0x80,0x40,0x28,1,0x1a       ; start the CRC, interrupts of the transmitter and for every character
siostab8:
sioline:
        .byte   0x02,0,0,0x20, 0x02,2,1,0x08, 0x02,0,1,0x00, 0x00,0,0,0x00, 0x02,0,0,0x20, 0x82,0,0,0x28
        .byte   0x82,4,1,0x08, 0x02,4,0,0x20, 0x02,0,1,0x00, 0x00,0,0,0x00
sioline9:
siomode: .byte  0
siostate: .byte 0
txnext: .byte   0
        .even
siologn: .word  0
rxcount: .word  0
siolog: .blkb   32

