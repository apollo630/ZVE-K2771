; ---------------------------------------------------------------------------------------------------------------------
; Disk controller KES K5170 with its own simple driver
; Control blocks: wake-up block at 01000 (jumpers of the card), then CCB, CIB and IOPB in this program
; ---------------------------------------------------------------------------------------------------------------------
kesblocks:                          ; AL = first byte of the wake-up block, 1 = right
        push    es
        push    ax
        mov     ax,#WAKEUP
        mov     es,ax
        pop     ax
        xor     ah,ah
        seg     es
        mov     [0],ax
        seg     es
        mov     word ptr [2],#ccb
        seg     es
        mov     [4],ds
        push    ds
        pop     es
        mov     si,#ccbinit
        mov     di,#ccb
        mov     cx,#16
        rep
        movsw
        xor     ax,ax
        mov     cx,#15
        rep
        stosw
        mov     byte ptr IMOD,#1
        pop     es
        ret

kesreset:                           ; reset and wake-up. AL = first byte of the wake-up block, CX = limit in ms. CF = 1: no answer
        push    ax
        mov     dx,#KESPORT
        mov     al,#2
        out     dx,al
        mov     ax,#2
        call    waitms
        pop     ax
        push    cx
        call    kesblocks
        mov     dx,#KESPORT
        xor     al,al
        out     dx,al
        mov     al,#1               ; the KES reads the wake-up block and clears BUSY
        out     dx,al
        pop     ax
        call    setlimit
kesreset1:
        cmp     byte ptr ccb+1,#0
        je      kesreset9
        call    kespause
        call    over
        jnb     kesreset1
kesreset9:
        ret

kespause:                           ; do not keep the bus busy
        push    cx
        mov     cl,#100
        shr     cx,cl
        pop     cx
        ret

kesinit:                            ; CF = 1: does not answer, the error is counted
        mov     al,#1
        mov     cx,#3000
        call    kesreset
        jnb     kesinit9
        mov     ax,#txt_ekes
        call    error
        stc
kesinit9:
        ret

; Command in the IOPB. kesstart starts it, keswait waits for the end. Out: AX = 0 or the error word. CF = 1: no end in 8 s
kescmd:
        call    kesstart
keswait:
        mov     ax,#8000
        call    setlimit
keswait1:
        test    byte ptr cib+3,#1
        jne     keswait2
        call    kespause
        call    over
        jnb     keswait1
        ret
keswait2:
        cmp     byte ptr ccb+1,#0
        je      keswait3
        call    over
        jnb     keswait2
        ret
keswait3:
        mov     al,cib+1
        test    al,#1
        jne     keswait4
        mov     byte ptr cib+3,#0   ; another message, such as "disk changed"
        j       keswait1
keswait4:
        test    al,#0xc0
        jne     keswait5
        xor     ax,ax               ; CF = 0
        ret
keswait5:                           ; read the error status. Out: AX = error word, CF = 0
        push    IFUNC
        push    IMOD
        push    IBUFFER
        push    IBUFFER+2
        push    ICOUNT
        push    IDONE
        push    IDONE+2
        mov     byte ptr IFUNC,#1
        mov     byte ptr IMOD,#1
        mov     word ptr IBUFFER,#kerror
        mov     IBUFFER+2,cs
        mov     word ptr ICOUNT,#12
        mov     word ptr kerror,#0
        call    kesstart
        mov     ax,#2000
        call    setlimit
keswait6:
        test    byte ptr cib+3,#1
        je      keswait7
        cmp     byte ptr ccb+1,#0
        je      keswait8
keswait7:
        call    kespause
        call    over
        jnb     keswait6
keswait8:
        pop     IDONE+2
        pop     IDONE
        pop     ICOUNT
        pop     IBUFFER+2
        pop     IBUFFER
        pop     IMOD
        pop     IFUNC
        mov     ax,kerror
        or      ax,ax
        jne     keswait9
        mov     ax,#0xffff          ; an error without a reason
keswait9:
        clc
        ret

kesstart:
        mov     byte ptr cib+3,#0
        mov     byte ptr ccb+1,#0xff
        mov     dx,#KESPORT
        mov     al,#1
        out     dx,al
        ret

kesok:                              ; command, error text BX if it does not end or reports an error. CF = 1: error
        push    bx
        call    kescmd
        pop     bx
kesjudge:
        jnb     kesok2
        mov     ax,#txt_ekes
        call    error
        stc
        ret
kesok2:
        or      ax,ax
        je      kesok9
        mov     cx,ax
        mov     ax,bx
        xor     bx,bx
        call    fail2
        stc
kesok9:
        ret

; ---------------------------------------------------------------------------------------------------------------------
; 1E: the controller itself, no drive is needed
; ---------------------------------------------------------------------------------------------------------------------
t_kes:
        cmp     byte ptr haskes,#0
        jne     kes1
        mov     word ptr skip,#txt_nokes
        ret
kes1:
        call    go
        xor     al,al               ; a wake-up block that begins with 0 must be ignored
        mov     cx,#100
        call    kesreset
        jb      kes2
        mov     ax,#txt_ewub
        call    error
kes2:
        call    kesinit
        jnb     kes3
        ret
kes3:
        call    elapsed             ; remark: time for the reset, T / 153.6 ms
        mov     ax,since
        mov     bx,#8               ; in 1/1.2288 us
        mul     bx
        call    prms

        call    kesversion
        call    kesdiagnosis
        jnb     kes5
        ret
kes5:
        mov     si,#kesbufs         ; buffer of the KES: write from odd and even addresses, over a limit of 64 KByte, read
kes6:
        call    kesbuffer
        jnb     kes61
        ret
kes61:
        add     si,#8
        cmp     si,#kesbufs9
        jb      kes6
        call    keswindow           ; over a limit of 16 KByte
        jb      kes9
        call    kesbad              ; wrong transfers
        jb      kes9
        call    keszprog            ; programs for the UA 880
        jb      kes9
        call    keszport            ; transfer to a port of the KES
        jb      kes9

        call    allvec              ; interrupt at the end of a command: modifier bit 0
        mov     al,#0x25
        mov     bx,#int_kes
        call    setvec
        mov     byte ptr IMOD,#0
        mov     bx,#1
        call    kesint
        mov     byte ptr IMOD,#1
        xor     bx,bx
        call    kesint
        mov     byte ptr IMOD,#0
        call    kesint30
        mov     byte ptr IMOD,#1
        br      kesdma
kes9:
        ret

kesversion:                         ; versions of the programs in the ROMs: function 0, device FF. They come in the transfer counter
        mov     byte ptr IDEVICE,#0xff
        mov     byte ptr IFUNC,#0
        mov     word ptr ICOUNT,#0
        mov     word ptr IDONE,#0xffff
        mov     word ptr IDONE+2,#0xffff
        call    kescmd              ; the KES may report an error for this device
        mov     byte ptr IDEVICE,#0
        call    newline4
        mov     si,#IDONE
        mov     bx,#txt_kesvers
        mov     cx,#4
kesvers1:
        mov     ax,bx
        call    puts
kesvers2:                           ; next text
        inc     bx
        cmp     byte ptr -1[bx],#0
        jne     kesvers2
        lodsb
        cmp     al,#0xff
        jne     kesvers3
        mov     al,#0x2d            ; no such program
        call    putc
        j       kesvers4
kesvers3:
        mov     ah,al
        push    cx
        mov     cl,#4
        shr     al,cl
        pop     cx
        call    kesdigit
        mov     al,#0x2e
        call    putc
        mov     al,ah
        and     al,#0x0f
        call    kesdigit
kesvers4:
        mov     al,#0x20
        call    putc
        loop    kesvers1
        ret

kesdigit:
        add     al,#0x30
        cmp     al,#0x3a
        jb      kesdigit1
        add     al,#7
kesdigit1:
        br      putc

kesdiagnosis:                       ; diagnostic programs of the KES one by one, the RAM ten times, then all together
        mov     si,#kesdiag
kesdiag1:
        lodsb
        or      al,al
        je      kesdiag5
        mov     IMOD+1,al
        mov     byte ptr IFUNC,#0x0f
        lodsb
        mov     cl,al
        xor     ch,ch
        lodsw
        mov     bx,ax
kesdiag2:
        push    cx
        push    si
        call    kescmd
        pop     si
        pop     cx
        jnb     kesdiag3
        mov     ax,#txt_ekes
        call    error
        stc
        ret
kesdiag3:
        or      ax,ax
        jne     kesdiag4
        loop    kesdiag2
        j       kesdiag1
kesdiag4:
        push    si
        mov     cx,ax
        mov     ax,bx
        xor     bx,bx
        call    fail2
        call    kesstatus
        pop     si
        j       kesdiag1
kesdiag5:
        mov     byte ptr IMOD+1,#0
        mov     word ptr IBUFFER,#results   ; after that the error status has to be empty and 12 bytes long
        mov     IBUFFER+2,cs
        mov     di,#results
        mov     ax,#0xffff
        mov     cx,#6
        rep
        stosw
        mov     byte ptr IFUNC,#1
        mov     word ptr ICOUNT,#12
        mov     bx,#txt_ekesstat
        call    kesok
        jb      kesdiag9
        mov     cx,IDONE
        mov     bx,#12
        mov     ax,#txt_ekescount
        call    fail2if
        mov     si,#results
        mov     cx,#6
        xor     bx,bx
kesdiag6:
        lodsw
        or      bx,ax
        loop    kesdiag6
        mov     cx,bx
        xor     bx,bx
        mov     ax,#txt_ekesstat
        call    fail2if
        clc
kesdiag9:
        ret

kesstatus:                          ; print the 12 bytes of the error status, if the error was printed
        cmp     word ptr errs,#5
        jnb     kesstat9
        call    newline4
        mov     ax,#txt_kesstat
        call    puts
        mov     si,#kerror
        mov     cx,#12
kesstat1:
        lodsb
        call    prbyte
        mov     al,#0x20
        call    putc
        loop    kesstat1
kesstat9:
        ret

; The KES sees 16 KByte of the system memory at once. Transfers that begin 1, 2, 3, 39 or 600 bytes before such a limit and
; end 0, 1, 2, 39 or 600 bytes behind it. CF = 1: error of the KES
keswindow:
        mov     si,#kesbefore
kesw1:
        mov     di,#kesafter
kesw2:
        push    si
        push    di
        call    kesw3
        pop     di
        pop     si
        jb      kesw9
        add     di,#2
        cmp     di,#kesafter+10
        jb      kesw2
        add     si,#2
        cmp     si,#kesbefore+10
        jb      kesw1
        clc
kesw9:
        ret

kesw3:
        mov     ax,[si]
        mov     words+90,ax         ; bytes before the limit
        add     ax,[di]
        mov     ICOUNT,ax
        mov     bx,ax               ; random data
        mov     ax,#0x2000
        mov     es,ax
        mov     di,#0x4000
        sub     di,words+90
        mov     cx,ICOUNT
kesw4:
        call    random
        mov     al,bl
        stosb
        loop    kesw4
        mov     ax,#0x2800
        mov     es,ax
        mov     di,#0x3d00
        mov     cx,#0x0300
        mov     ax,#0xa55a
        rep
        stosw
        push    ds
        pop     es
        mov     word ptr ICYL,#0x2100
        mov     byte ptr IFUNC,#0x0e
        mov     byte ptr IHEAD,#0xff
        mov     ax,#0x4000
        sub     ax,words+90
        mov     IBUFFER,ax
        mov     word ptr IBUFFER+2,#0x2000
        call    kesw7
        jb      kesw8
        mov     byte ptr IHEAD,#0
        mov     word ptr IBUFFER+2,#0x2800
        call    kesw7
        jb      kesw8
        mov     ax,#0x2800          ; compare. The byte before and the byte behind must keep their old contents
        mov     es,ax
        mov     di,#0x3fff
        sub     di,words+90
        mov     bx,di
        mov     bl,#0xa5            ; 3D00 is even: odd addresses have A5
        test    di,#1
        jne     kesw5
        mov     bl,#0x5a
kesw5:
        call    kescmpb
        inc     di
        mov     cx,ICOUNT
        mov     bx,cx
kesw6:
        call    random
        call    kescmpb
        inc     di
        loop    kesw6
        mov     bl,#0xa5
        test    di,#1
        jne     kesw61
        mov     bl,#0x5a
kesw61:
        call    kescmpb
        push    ds
        pop     es
        clc
kesw8:
        ret

kesw7:                              ; command and transfer counter
        mov     word ptr IDONE,#0
        mov     bx,#txt_ekesbuf
        call    kesok
        jb      kesw8
        mov     cx,IDONE
        mov     bx,ICOUNT
        mov     ax,#txt_ekescount
        call    fail2if
        clc
        ret

kescmpb:                            ; byte ES:DI has to be BL. Keeps BX, CX
        seg     es
        cmp     bl,[di]
        je      kescmpb9
        push    bx
        push    cx
        xor     bh,bh
        seg     es
        mov     cl,[di]
        xor     ch,ch
        mov     ax,#txt_ekesdma
        call    faila
        pop     cx
        pop     bx
kescmpb9:
        ret

kesbad:                             ; transfers outside the buffer have to end with the error 0800
        mov     word ptr IBUFFER,#0
        mov     word ptr IBUFFER+2,#0x2000
        mov     byte ptr IHEAD,#0
        mov     byte ptr IFUNC,#0x0e
        mov     si,#kesbads
kesbad1:
        lodsw
        mov     ICYL,ax
        lodsw
        mov     ICOUNT,ax
        push    si
        call    kescmd
        pop     si
        jb      kesbad8
        mov     cx,ax
        mov     bx,#0x0800
        mov     ax,#txt_ekesbad
        call    fail2if
        cmp     si,#kesbads9
        jb      kesbad1
        clc
        ret
kesbad8:
        mov     ax,#txt_ekes
        call    error
        stc
        ret

; Programs for the UA 880: a short one in the buffer, HALT, the same in the system memory, the test of all instructions
keszprog:
        mov     word ptr IBUFFER,#kessmall
        mov     IBUFFER+2,cs
        mov     word ptr ICYL,#0x2200
        mov     word ptr ICOUNT,#17
        mov     byte ptr IHEAD,#0xff
        mov     byte ptr IFUNC,#0x0e
        mov     bx,#txt_ekesbuf
        call    kesok
        jnb     keszp1
        ret
keszp1:
        mov     ax,#0x2200
        xor     dx,dx
        call    keszrun
        mov     bx,#txt_ekesz80
        call    kesjudge
        blo     keszp9
        mov     word ptr IBUFFER,#results
        mov     byte ptr IHEAD,#0
        mov     byte ptr IFUNC,#0x0e
        mov     bx,#txt_ekesbuf
        call    kesok
        blo     keszp9
        mov     cx,results+14
        mov     bx,#0xa55a
        mov     ax,#txt_ekesz80
        call    fail2if
        mov     ax,#0x2210
        xor     dx,dx
        call    keshalt
        jb      keszp9
        mov     ax,#0x2000          ; the same in the system memory, at 20000
        mov     es,ax
        seg     es
        mov     word ptr [0],#0x76c9       ; RET, HALT
        push    ds
        pop     es
        xor     ax,ax
        mov     dx,#0x2000
        call    keszrun
        mov     bx,#txt_ekesz80
        call    kesjudge
        jb      keszp9
        mov     ax,#1
        mov     dx,#0x2000
        call    keshalt
        jb      keszp9
        mov     ax,#0x2000
        mov     es,ax
        xor     di,di
        mov     si,#kesz80
        mov     cx,#kesz80end-kesz80
        shr     cx,#1
        inc     cx
        rep
        movsw
        push    ds
        pop     es
        xor     ax,ax
        mov     dx,#0x2000
        call    keszrun
        mov     bx,#txt_ekesz80
        call    kesjudge
        jb      keszp9
        push    ds
        mov     ax,#0x2000
        mov     ds,ax
        mov     al,[3]
        mov     si,[4]              ; the row with the error
        mov     cx,[6]
        pop     ds
        cmp     al,#1               ; clears CF if it is 1
        je      keszp9
        cmp     al,#2
        mov     ax,#txt_ekesz80
        je      keszrow
        call    error
        clc
keszp9:
        ret

keszrow:                            ; error of one instruction: print its bytes and the checksums
        call    errhead
        jnb     keszrow9
        mov     ax,#txt_ekesop
        call    puts
        sub     si,#0xc000
        mov     ax,#0x2000
        mov     es,ax
        seg     es
        mov     dl,[si]
        and     dl,#0x0f
        add     si,#2
keszrow1:
        mov     al,#0x20
        call    putc
        seg     es
        lodsb
        call    prbyte
        dec     dl
        jne     keszrow1
        seg     es
        mov     bx,[si]
        push    ds
        pop     es
        call    keszrow8
keszrow9:
        clc
        ret
keszrow8:
        push    ax                  ; fail21 ends with these registers
        push    bx
        push    cx
        br      fail21

keszrun:                            ; function 0C: start the program at AX, segment DX
        mov     iopb+26,ax
        mov     iopb+28,dx
        mov     byte ptr IFUNC,#0x0c
        call    kescmd
        mov     word ptr iopb+26,#0
        mov     word ptr iopb+28,#0
        ret

keshalt:                            ; the instruction HALT at AX, segment DX: the command must not end. CF = 1: no answer after the reset
        mov     iopb+26,ax
        mov     iopb+28,dx
        mov     byte ptr IFUNC,#0x0c
        call    kesstart
        mov     ax,#100
        call    waitms
        test    byte ptr cib+3,#1
        je      keshalt1
        mov     ax,#txt_ekeshalt
        call    error
keshalt1:
        br      kesinit

; Function 0D, transfer between the system memory and a port of the KES: channel 0 of its CTC. A control byte and a constant,
; which the channel gives back, ten times with one byte per command and ten times with two
keszport:
        mov     cx,#10
        mov     bl,#0x5a
keszport1:
        push    cx
        mov     byte ptr results,#0x4f      ; counter, no interrupt, reset, a constant follows
        mov     results+1,bl
        mov     cx,#1
        mov     ax,#results
        call    keszpwr
        jb      keszport8
        mov     cx,#1
        mov     ax,#results+1
        call    keszpwr
        jb      keszport8
        call    keszprd
        jb      keszport8
        xor     bl,#0x69
        mov     results+1,bl
        mov     cx,#2
        mov     ax,#results
        call    keszpwr
        jb      keszport8
        call    keszprd
        jb      keszport8
        add     bl,#0x35
        pop     cx
        loop    keszport1
        clc
        ret
keszport8:
        pop     cx
        ret

keszpwr:
        mov     byte ptr IHEAD,#0x80
        j       keszp0d
keszprd:                            ; read the counter, it has to be BL
        mov     byte ptr IHEAD,#0
        mov     ax,#results+2
        mov     byte ptr results+2,#0
        mov     cx,#1
        call    keszp0d
        jb      keszprd9
        push    bx
        xor     bh,bh
        mov     cl,results+2
        xor     ch,ch
        mov     ax,#txt_ekesctcp
        call    fail2if
        pop     bx
        clc
keszprd9:
        ret
keszp0d:
        mov     IBUFFER,ax
        mov     IBUFFER+2,cs
        mov     ICOUNT,cx
        mov     word ptr ICYL,#4
        mov     byte ptr IFUNC,#0x0d
        push    bx
        mov     bx,#txt_ekesport
        call    kesok
        pop     bx
        ret

kesint:                             ; the number of interrupts has to be BX
        push    bx
        mov     dx,#KESPORT         ; no old request
        xor     al,al
        out     dx,al
        call    picsingle
        mov     al,#0xdf
        call    picmask
        sti
        call    kescmd
        mov     ax,#5
        call    waitms
        cli
        pop     bx
        mov     cx,ints
        mov     ax,#txt_ekesint
        call    fail2if
        mov     cx,badints
        xor     bx,bx
        mov     ax,#txt_ebadint
        br      fail2if

kesint30:                           ; 30 commands, each with one interrupt
        mov     word ptr ints,#0
        call    picsingle
        mov     al,#0xdf
        call    picmask
        sti
        mov     cx,#30
kesint31:
        push    cx
        call    kescmd
        pop     cx
        jb      kesint32
        push    cx
        mov     ax,#5
        call    waitms
        pop     cx
        loop    kesint31
kesint32:
        cli
        mov     cx,ints
        mov     bx,#30
        mov     ax,#txt_ekesint
        br      fail2if

int_kes:
        push    ax
        push    dx
        mov     dx,#KESPORT
        xor     al,al
        out     dx,al
        pop     dx
        pop     ax
        br      int_count

KESBYTES    =   0x1200              ; the buffer of the KES goes from 2100H to 333FH

kesbuffer:                          ; SI: source (offset, segment), destination. CF = 1: error of the KES
        mov     di,[si]             ; random data
        mov     es,2[si]
        mov     bx,si
        add     bx,#0x1235
        mov     cx,#KESBYTES
kesbuf1:
        call    random
        mov     al,bl
        stosb
        loop    kesbuf1
        les     di,4[si]
        xor     al,al
        mov     cx,#KESBYTES
        rep
        stosb
        push    ds
        pop     es
        mov     word ptr ICYL,#0x2100
        mov     word ptr ICOUNT,#KESBYTES
        mov     byte ptr IFUNC,#0x0e
        mov     byte ptr IHEAD,#0xff
        mov     ax,[si]
        mov     IBUFFER,ax
        mov     ax,2[si]
        mov     IBUFFER+2,ax
        mov     bx,#txt_ekesbuf
        call    kesok
        jb      kesbuf9
        mov     byte ptr IHEAD,#0
        mov     ax,4[si]
        mov     IBUFFER,ax
        mov     ax,6[si]
        mov     IBUFFER+2,ax
        mov     bx,#txt_ekesbuf
        call    kesok
        jb      kesbuf9
        push    si
        mov     bx,si
        add     bx,#0x1235
        les     di,4[si]
        mov     cx,#KESBYTES
kesbuf2:
        call    random
        mov     al,bl
        scasb
        je      kesbuf3
        dec     di
        push    cx
        push    bx
        xor     bh,bh
        seg     es
        mov     cl,[di]
        xor     ch,ch
        mov     ax,#txt_ekesdma
        call    faila
        pop     bx
        pop     cx
        inc     di
kesbuf3:
        loop    kesbuf2
        push    ds
        pop     es
        pop     si
        clc
kesbuf9:
        ret

kesdma:                             ; 30 transfers from the KES while the CPU copies data itself
        mov     byte ptr IFUNC,#0x0e
        mov     byte ptr IHEAD,#0
        mov     word ptr ICOUNT,#KESBYTES
        mov     word ptr ICYL,#0x2100
        mov     word ptr IBUFFER,#0
        mov     word ptr IBUFFER+2,#0x2800
        mov     cx,#30
kesdma1:
        push    cx
        mov     ax,#3000
        call    setlimit
        call    kesstart
kesdma2:
        push    ds
        mov     ax,#0x2000
        mov     ds,ax
        mov     ax,#0x3000
        mov     es,ax
        xor     si,si
        xor     di,di
        mov     cx,#0x0400
        rep
        movsw
        xor     si,si
        xor     di,di
        mov     cx,#0x0400
        repe
        cmpsw
        pop     ds
        je      kesdma3
        mov     ax,#txt_ekescpu
        call    error
kesdma3:
        call    keschips
        test    byte ptr cib+3,#1
        jne     kesdma4
        call    over
        jnb     kesdma2
kesdma4:
        push    ds
        pop     es
        call    keswait
        mov     bx,#txt_ekesbuf
        call    kesjudge
        pop     cx
        jb      kesdma9
        push    ds                  ; every transfer has to give the same data
        push    cx
        mov     ax,#0x2800
        mov     ds,ax
        xor     si,si
        xor     bx,bx
        mov     cx,#KESBYTES/2
kesdma5:
        lodsw
        rol     bx,#1
        add     bx,ax
        loop    kesdma5
        pop     cx
        pop     ds
        cmp     cx,#30
        jne     kesdma6
        mov     sum,bx
kesdma6:
        push    cx
        mov     cx,bx
        mov     bx,sum
        mov     ax,#txt_ekesdma
        call    fail2if
        pop     cx
        loop    kesdma1
kesdma9:
        ret

keschips:                           ; during the transfer: port B of the PPI and the mask of the PIC with all values
        mov     cx,#32
keschips1:
        mov     al,sum+2
        out     #PPIB,al
        mov     ah,al
        call    pause
        in      al,#PPIB
        cmp     al,ah
        je      keschips2
        mov     dx,#txt_eportb
        call    keschips8
keschips2:
        mov     al,sum+2
        out     #PIC1,al
        mov     ah,al
        call    pause
        in      al,#PIC1
        cmp     al,ah
        je      keschips3
        mov     dx,#txt_emask
        call    keschips8
keschips3:
        inc     byte ptr sum+2
        loop    keschips1
        mov     al,#0xff
        out     #PIC1,al
        ret
keschips8:
        push    cx
        mov     cl,al
        xor     ch,ch
        mov     bl,ah
        xor     bh,bh
        mov     ax,dx
        call    fail2
        pop     cx
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Floppy drives. The parameters of the KES for a format: cylinders, 0, 0, heads, sectors, bytes per sector, 1 = MFM
; ---------------------------------------------------------------------------------------------------------------------
fdfind:                             ; which format has the floppy in drive [drive]? Reads the last sector of cylinder 1, head 1.
        mov     byte ptr IDEVICE,#3 ; CF = 1: no drive, no floppy or an unknown format. AX = error word
        mov     al,drive
        add     al,#0x10
        mov     IUNIT,al
        mov     si,#fdformats
fdfind1:
        mov     fdformat,si
        call    fdinit
        jb      fdfind9
        or      ax,ax
        jne     fdfind2
        mov     word ptr ICYL,#1
        mov     byte ptr IHEAD,#1
        mov     si,fdformat
        mov     al,4[si]
        mov     ISECTOR,al
        mov     ax,5[si]
        mov     ICOUNT,ax
        mov     word ptr IBUFFER,#0
        mov     word ptr IBUFFER+2,#0x2000
        mov     byte ptr IFUNC,#4
        call    kescmd
        jb      fdfind9
        or      ax,ax
        je      fdfind9             ; CF = 0
        test    ah,#0x40            ; drive not ready: do not try the other formats
        jne     fdfind2
        mov     si,fdformat
        add     si,#8
        cmp     si,#fdformats9
        jb      fdfind1
fdfind2:
        stc
fdfind9:
        ret

fdinit:                             ; function 0: parameters of the drive
        mov     ax,fdformat
        mov     IBUFFER,ax
        mov     IBUFFER+2,cs
        mov     byte ptr IFUNC,#0
        mov     word ptr ICYL,#0
        mov     word ptr IHEAD,#0x0100
        mov     word ptr ICOUNT,#8
        br      kescmd

fdtrack:                            ; one track of [cylinder], [head]. AL = function 4 (read) or 6 (write), segment BX
        mov     IFUNC,al            ; Three attempts. Out: AX = error word, CF = 1: no answer
        mov     cx,#3
fdtrack1:
        push    cx
        push    bx
        mov     ax,cylinder
        mov     ICYL,ax
        mov     al,head
        mov     IHEAD,al
        mov     byte ptr ISECTOR,#1
        mov     word ptr IBUFFER,#0
        mov     IBUFFER+2,bx
        mov     si,fdformat
        mov     al,4[si]
        xor     ah,ah
        mul     word ptr 5[si]
        mov     ICOUNT,ax
        call    kescmd
        pop     bx
        pop     cx
        jb      fdtrack9
        or      ax,ax
        je      fdtrack9
        inc     word ptr retries
        loop    fdtrack1
        clc
fdtrack9:
        ret

prdrive:                            ; print "F0 "
        mov     al,#0x46
        call    putc
        mov     al,drive
        add     al,#0x30
        call    putc
        mov     al,#0x20
        br      putc

; Error with a floppy: text AX, error word CX. Prints also drive, cylinder and head
fdfail:
        push    cx
        call    errhead
        pop     cx
        jnb     fdfail9
        push    cx
        push    ax
        call    prdrive
        mov     ax,#txt_cyl
        call    puts
        mov     ax,cylinder
        mov     cx,#0x0100
        call    prword
        mov     ax,#txt_head
        call    puts
        mov     al,head
        add     al,#0x30
        call    putc
        mov     al,#0x20
        call    putc
        pop     ax
        call    puts
        mov     al,#0x20
        call    putc
        pop     ax
        call    prhex
fdfail9:
        ret

; ---------------------------------------------------------------------------------------------------------------------
; 14: read floppies in all drives. Every fourth cylinder, all of them if the test is selected by its number
; ---------------------------------------------------------------------------------------------------------------------
t_fdread:
        cmp     byte ptr haskes,#0
        jne     fdread1
        mov     word ptr skip,#txt_nokes
        ret
fdread1:
        call    kesinit
        jnb     fdread2
        ret
fdread2:
        call    afstest
        mov     byte ptr drive,#0
        mov     word ptr retries,#0
        mov     byte ptr found,#0
fdread3:
        call    fdfind
        jb      fdread8
        mov     byte ptr found,#1
        call    remark              ; the drives with a readable floppy
        call    prdrive
        call    fdseeks             ; positions, sector identifications, transfer to the buffer of the KES
        jb      fdread9
        mov     word ptr cylinder,#1
        mov     word ptr errcount,#0
fdread4:
        mov     byte ptr head,#0
fdread5:
        mov     al,#4
        mov     bx,#0x2000
        call    fdtrack
        jb      fdread9
        or      ax,ax
        je      fdread6
        mov     cx,ax
        mov     ax,#txt_eread
        call    fdfail
        inc     word ptr errcount   ; enough of this floppy
        cmp     word ptr errcount,#4
        jnb     fdread8
fdread6:
        inc     byte ptr head
        cmp     byte ptr head,#2
        jb      fdread5
        call    getkey              ; a key ends the test
        jnb     fdread10
        mov     ax,#4
        cmp     byte ptr single,#0
        je      fdread7
        mov     ax,#1
fdread7:
        add     cylinder,ax
        cmp     word ptr cylinder,#80
        jb      fdread4
fdread8:
        inc     byte ptr drive
        cmp     byte ptr drive,#4
        jb      fdread3
        cmp     byte ptr found,#0
        bne     fdretries
        mov     word ptr skip,#txt_nofloppy
        ret
fdread9:
        mov     ax,#txt_ekes
        br      error
fdread10:
        mov     byte ptr stopped,#1
        ret

; Interface AFS: register 2 of the SIO through the port function, then a program for the UA 880 that tests a control line and
; sends characters in a loop
afstest:
        mov     si,#afsreg          ; pointer to register 2, vector, pointer to register 2. The bits are reversed on this SIO
        mov     cx,#3
afstest1:
        mov     word ptr ICYL,#0x93
        mov     byte ptr IFUNC,#0x0d
        mov     byte ptr IHEAD,#0x80
        mov     IBUFFER,si
        mov     IBUFFER+2,cs
        mov     word ptr ICOUNT,#1
        call    afscmd
        blo     afstest9
        inc     si
        loop    afstest1
        mov     byte ptr IHEAD,#0
        mov     word ptr IBUFFER,#results
        call    afscmd
        blo     afstest9
        mov     cl,results
        xor     ch,ch
        mov     bl,afsreg+1
        xor     bh,bh
        mov     ax,#txt_eafsreg
        call    fail2if
        mov     word ptr ICYL,#0x2100       ; the program
        mov     word ptr IBUFFER,#afsz80
        mov     word ptr ICOUNT,#afsz80end-afsz80
        mov     byte ptr IHEAD,#0xff
        mov     byte ptr IFUNC,#0x0e
        call    afscmd
        jb      afstest9
        mov     ax,#0x2100
        xor     dx,dx
        call    keszrun
        mov     bx,#txt_ekesz80
        call    kesjudge
        jb      afstest9
        mov     word ptr ICYL,#0x2300
        mov     word ptr IBUFFER,#results
        mov     word ptr ICOUNT,#3
        mov     byte ptr IHEAD,#0
        mov     byte ptr IFUNC,#0x0e
        call    afscmd
        jb      afstest9
        mov     cl,results
        xor     ch,ch
        xor     bx,bx
        mov     ax,#txt_eafsdtr
        call    fail2if
        mov     ax,#txt_eafsrx
        cmp     byte ptr results+1,#0
        jne     afstest2
        call    error
afstest2:
        mov     cl,results+2
        xor     ch,ch
        mov     ax,#txt_eafscrc
        call    fail2if
afstest9:
        ret

afscmd:
        push    si
        push    cx
        mov     bx,#txt_ekesport
        call    kesok
        pop     cx
        pop     si
        ret

fdseek:                             ; function 08: move to the cylinder AX. Out: AX = error word, CF = 1: no answer
        mov     ICYL,ax
        mov     byte ptr IFUNC,#8
        call    kescmd
        jb      fdseek9
        or      ax,ax
        jne     fdseek9
        mov     ax,#3000
        call    setlimit
fdseek1:
        mov     byte ptr cib+3,#0   ; the KES sends a second message at the end of the movement
fdseek2:
        test    byte ptr cib+3,#1
        jne     fdseek3
        call    kespause
        call    over
        jnb     fdseek2
        ret
fdseek3:
        mov     al,cib+1
        test    al,#2
        je      fdseek1             ; another message
        test    al,#0xc0
        je      fdseek4
        br      keswait5
fdseek4:
        xor     ax,ax
fdseek9:
        ret

; Cylinder 0, the last one, one behind it: that has to be an error. Then the identification of a sector on some cylinders on both
; sides. CF = 1: no answer
fdseeks:
        mov     byte ptr head,#0
        mov     byte ptr IHEAD,#0
        mov     si,#fdcyls
fdseeks1:
        mov     ax,[si]
        mov     cylinder,ax
        push    si
        call    fdseek
        pop     si
        jb      fdseeks9
        mov     cx,ax
        xor     bx,bx
        cmp     word ptr [si],#80
        jne     fdseeks2
        mov     bx,#0x0080          ; end of the floppy
fdseeks2:
        cmp     cx,bx
        je      fdseeks3
        mov     ax,#txt_eseek
        call    fdfail
fdseeks3:
        add     si,#2
        cmp     word ptr [si],#0xffff
        jne     fdseeks1

        mov     si,#fdids
fdseeks4:
        lodsw
        cmp     ax,#0xffff
        je      fdseeks6
        mov     cylinder,ax
        push    si
        call    fdid
        pop     si
        jb      fdseeks9
        xor     byte ptr head,#1
        je      fdseeks4
        sub     si,#2               ; the same cylinder with head 1
        j       fdseeks4
fdseeks6:
        j       fdbuffer
fdseeks9:
        ret

fdid:                               ; read and check the identification of a sector: cylinder (word), head, sector, format
        mov     al,head
        mov     IHEAD,al
        mov     ax,cylinder
        call    fdseek
        jb      fdid9
        mov     cx,ax
        or      ax,ax
        jne     fdid8
        mov     byte ptr IFUNC,#3
        mov     word ptr IBUFFER,#results
        mov     IBUFFER+2,cs
        mov     word ptr ICOUNT,#5
        call    kescmd
        jb      fdid9
        mov     cx,ax
        or      ax,ax
        jne     fdid8
        mov     cx,results
        cmp     cx,cylinder
        jne     fdid7
        mov     cl,results+2
        mov     ch,results+3
        cmp     cl,head
        jne     fdid7
        mov     bx,fdformat         ; sector 1 to the last one of the format
        or      ch,ch
        je      fdid7
        cmp     ch,4[bx]
        ja      fdid7
        clc
        ret
fdid7:
        mov     ax,#txt_eid
        j       fdid71
fdid8:
        mov     ax,#txt_eseek
fdid71:
        call    fdfail
        clc
fdid9:
        ret

fdbuffer:                           ; function 05: 1, 128, 256 and 4608 bytes into the buffer of the KES. They have to be the same as
        mov     word ptr cylinder,#1        ; with function 04. CF = 1: no answer
        mov     byte ptr head,#0
        mov     al,#4
        mov     bx,#0x2000
        call    fdtrack
        blo     fdbuf9
        or      ax,ax
        bne     fdbuf8              ; the reading test reports it
        mov     si,#fdlengths
fdbuf1:
        lodsw
        or      ax,ax
        beq     fdbuf8
        mov     words+90,ax
        cmp     ax,ICOUNT
        bhi     fdbuf8              ; longer than the track
        push    si
        mov     byte ptr IDEVICE,#0 ; clear the buffer
        mov     word ptr IBUFFER,#0
        mov     word ptr IBUFFER+2,#0x2c00
        push    ax
        mov     ax,#0x2c00
        mov     es,ax
        xor     di,di
        mov     cx,#0x0900
        mov     ax,#0xa55a
        rep
        stosw
        push    ds
        pop     es
        pop     ax
        mov     cx,ICOUNT
        push    cx
        mov     ICOUNT,ax
        mov     al,IUNIT
        push    ax
        mov     byte ptr IUNIT,#0
        mov     word ptr ICYL,#0x2100
        mov     byte ptr IHEAD,#0xff
        mov     byte ptr IFUNC,#0x0e
        call    kescmd
        pop     ax
        mov     IUNIT,al
        jb      fdbuf7
        mov     byte ptr IDEVICE,#3
        mov     word ptr ICYL,#1
        mov     word ptr IHEAD,#0x0100
        mov     byte ptr IFUNC,#5
        call    kescmd
        jb      fdbuf7
        or      ax,ax
        jne     fdbuf6
        mov     al,IUNIT            ; buffer to 2C000
        push    ax
        mov     byte ptr IUNIT,#0
        mov     byte ptr IDEVICE,#0
        mov     word ptr ICYL,#0x2100
        mov     byte ptr IHEAD,#0
        mov     byte ptr IFUNC,#0x0e
        call    kescmd
        pop     bx
        mov     IUNIT,bl
        mov     byte ptr IDEVICE,#3
        jb      fdbuf7
        or      ax,ax
        jne     fdbuf6
        push    ds
        mov     cx,ICOUNT
        mov     ax,#0x2000
        mov     ds,ax
        mov     ax,#0x2c00
        mov     es,ax
        xor     si,si
        xor     di,di
        repe
        cmpsb
        pop     ds
        push    ds
        pop     es
        je      fdbuf5
        xor     ax,ax
fdbuf6:
        mov     cx,ax
        mov     ax,#txt_efdbuf
        call    fdfail
fdbuf5:
        pop     ICOUNT
        pop     si
        br      fdbuf1
fdbuf7:
        pop     ICOUNT
        pop     si
        ret
fdbuf8:
        clc
fdbuf9:
        ret

fdcyls:
        .word   0,79,80,0,0xffff
fdids:
        .word   1,60,70,71,72,73,74,75,76,77,78,79,0xffff
fdlengths:
        .word   256,1,128,4608,0
afsreg:
        .byte   0x40,0xfa,0x40
        .even

fdretries:                          ; tell if an access was only good the second time
        cmp     word ptr retries,#0
        je      fdretries9
        cmp     word ptr errs,#0
        jne     fdretries9
        mov     ax,retries
        mov     cx,#0x0100
        call    prword
        mov     ax,#txt_retries
        call    puts
fdretries9:
        ret

; ---------------------------------------------------------------------------------------------------------------------
; 15: write to a floppy, only after a question. Every eighth cylinder is read, written with a pattern, read and compared,
; and gets its old contents again. The answer FORMAT erases and formats the whole floppy before that. Last part: door of the drive
; ---------------------------------------------------------------------------------------------------------------------
t_fdwrite:
        cmp     byte ptr haskes,#0
        jne     fdwrite1
        mov     word ptr skip,#txt_nokes
        ret
fdwrite1:
        cmp     word ptr memtop,#0x3000
        jnb     fdwrite2
        mov     word ptr skip,#txt_nomem
        ret
fdwrite2:
        call    newline
        mov     ax,#txt_wdrive      ; "DRIVE F"
        call    puts
        call    waitkey
        push    ax
        call    putprint
        pop     ax
        sub     al,#0x30
        cmp     al,#4
        jb      fdwrite3
        mov     word ptr skip,#txt_cancel
        ret
fdwrite3:
        mov     drive,al
        call    newline
        mov     ax,#txt_wsure
        call    puts
        call    getline
        call    newlrem
        mov     byte ptr found,#0
        cmp     word ptr input,#0x4f46      ; "FORMAT"
        jne     fdwrite31
        cmp     word ptr input+2,#0x4d52
        jne     fdwrite4
        cmp     word ptr input+4,#0x5441
        jne     fdwrite4
        inc     byte ptr found
        j       fdwrite5
fdwrite31:
        cmp     word ptr input,#0x4559      ; "YES"
        jne     fdwrite4
        cmp     word ptr input+2,#0x0053
        je      fdwrite5
fdwrite4:
        mov     word ptr skip,#txt_cancel
        ret
fdwrite5:
        call    kesinit
        jnb     fdwrite6
        ret
fdwrite6:
        mov     word ptr retries,#0
        cmp     byte ptr found,#0
        je      fdwrite61
        call    fdformatall
        jnb     fdwrite61
        ret
fdwrite61:
        mov     word ptr cylinder,#1
        mov     byte ptr head,#0
        call    fdfind
        jnb     fdwrite7
        mov     cx,ax
        mov     ax,#txt_eread
        br      fdfail
fdwrite7:
        call    prdrive
fdwrite71:
        mov     al,#4               ; old contents to 20000
        mov     bx,#0x2000
        call    fdtrack
        mov     bx,#txt_eread
        call    fdjudge
        blo     fdwrite12
        mov     ax,#0x2400          ; new contents
        mov     es,ax
        xor     di,di
        mov     bx,cylinder
        inc     bx
        mov     cx,#0x1000
fdwrite8:
        call    random
        mov     ax,bx
        stosw
        loop    fdwrite8
        push    ds
        pop     es
        mov     al,#6
        mov     bx,#0x2400
        call    fdtrack
        mov     bx,#txt_ewrite
        call    fdjudge
        jb      fdwrite12
        mov     al,#4
        mov     bx,#0x2800
        call    fdtrack
        mov     bx,#txt_eread
        call    fdjudge
        jb      fdwrite9
        mov     cx,ICOUNT           ; compare
        shr     cx,#1
        push    ds
        mov     ax,#0x2400
        mov     ds,ax
        mov     ax,#0x2800
        mov     es,ax
        xor     si,si
        xor     di,di
        repe
        cmpsw
        pop     ds
        push    ds
        pop     es
        je      fdwrite9
        xor     cx,cx
        mov     ax,#txt_ecompare
        call    fdfail
fdwrite9:
        mov     al,#6               ; old contents again
        mov     bx,#0x2000
        call    fdtrack
        mov     bx,#txt_ewrite
        call    fdjudge
        jb      fdwrite12
        xor     byte ptr head,#1
        jne     fdwrite7x
        add     word ptr cylinder,#8
        cmp     word ptr cylinder,#80
        jnb     fdwrite11
fdwrite7x:
        br      fdwrite71
fdwrite11:
        call    fdretries
        br      fddoor
fdwrite12:
        ret

fdformatall:                        ; 80 cylinders with 16 sectors of 256 bytes, track 0 side 0 with 128 bytes FM. CF = 1: error
        mov     byte ptr IDEVICE,#3
        mov     al,drive
        add     al,#0x10
        mov     IUNIT,al
        mov     word ptr fdformat,#fdformats
        call    fdinit
        mov     bx,#txt_eformat
        call    fdjudge
        jnb     fdform1
        ret
fdform1:
        mov     word ptr cylinder,#0
        mov     byte ptr head,#0
        call    prdrive
        mov     ax,#txt_formatting
        call    puts
fdform2:
        mov     ax,cylinder
        mov     ICYL,ax
        mov     al,head
        mov     IHEAD,al
        mov     byte ptr IFUNC,#2
        mov     word ptr IBUFFER,#fdpattern
        mov     IBUFFER+2,cs
        mov     byte ptr IMOD,#0x81         ; bit 7: format of cylinder 0
        cmp     word ptr cylinder,#0
        je      fdform3
        mov     byte ptr IMOD,#1
fdform3:
        call    kescmd
        mov     byte ptr IMOD,#1
        mov     bx,#txt_eformat
        call    fdjudge
        jb      fdform9
        xor     byte ptr head,#1
        jne     fdform2
        mov     ax,cylinder
        and     ax,#7
        jne     fdform4
        mov     al,#0x2e
        call    putc
fdform4:
        inc     word ptr cylinder
        cmp     word ptr cylinder,#80
        jb      fdform2
        call    newlrem
        mov     word ptr cylinder,#1        ; read everything back
        call    fdfind
        mov     bx,#txt_eread
        call    fdjudge
        jb      fdform9
fdform5:
        mov     al,#4
        mov     bx,#0x2000
        call    fdtrack
        mov     bx,#txt_eread
        call    fdjudge
        jb      fdform9
        mov     ax,#0x2000
        mov     es,ax
        xor     di,di
        mov     cx,#0x0800
        mov     ax,#0xe5e5
        repe
        scasw
        push    ds
        pop     es
        je      fdform6
        xor     cx,cx
        mov     ax,#txt_ecompare
        call    fdfail
fdform6:
        xor     byte ptr head,#1
        jne     fdform5
        inc     word ptr cylinder
        cmp     word ptr cylinder,#80
        jb      fdform5
        clc
fdform9:
        ret
fdpattern:
        .byte   0,0xe5,0xe5,0xe5,0xe5,1     ; type of the track, four bytes of data, interleave
        .even

fddoor:                             ; the KES reports that the floppy may have been changed. A key skips this part
        call    newline4
        mov     ax,#txt_door
        call    puts
fddoor1:
        mov     byte ptr cib+3,#0
fddoor2:
        call    getkey
        jnb     fddoor9
        test    byte ptr cib+3,#1
        je      fddoor2
        mov     al,cib+1
        mov     byte ptr cib+3,#0
        test    al,#4               ; bit 2: floppy changed, bits 4 and 5: drive
        je      fddoor1
        mov     cl,#4
        shr     al,cl
        and     al,#3
        mov     cl,al
        xor     ch,ch
        mov     bl,drive
        xor     bh,bh
        mov     ax,#txt_edoor
        br      fail2if
fddoor9:
        br      newlrem

fdjudge:                            ; result of fdtrack: CF = 1: error, text BX
        jb      fdjudge8
        or      ax,ax
        je      fdjudge9
        mov     cx,ax
        mov     ax,bx
        call    fdfail
        stc
fdjudge9:
        ret
fdjudge8:
        mov     ax,#txt_ekes
        call    error
        stc
        ret

        .even
ccbinit:                            ; CCB, 16 bytes
        .byte   1,0xff              ; always 1, BUSY
        .word   cib+4               ; pointer to the CIB (to its fifth byte)
        .word   PROGSEG
        .word   0
        .byte   1,0
        .word   ccb+14              ; pointer to the control pointer
        .word   PROGSEG
        .word   4                   ; control pointer
        .byte   0,0,0,0             ; CIB, 16 bytes: status at +1, semaphore of the status at +3
        .byte   0,0,0,0
        .word   iopb                ; pointer to the IOPB
        .word   PROGSEG
        .word   0,0

fdformats:
        .byte   80,0,0,2
        .byte   16,0,1,1            ; 16 * 256: SCP, MUTOS
        .byte   80,0,0,2
        .byte   5,0,4,1             ; 5 * 1024
        .byte   80,0,0,2
        .byte   9,0,2,1             ; 9 * 512
        .byte   80,0,0,2
        .byte   8,0,2,1             ; 8 * 512
fdformats9:

kesdiag:                            ; high byte of the modifier for the function 0F, repetitions, error text
        .byte   0x01,1
        .word   txt_ekesrom
        .byte   0x04,10
        .word   txt_ekesram
        .byte   0x08,1
        .word   txt_ekesctc
        .byte   0x10,1
        .word   txt_ekesdmac
        .byte   0x1d,1
        .word   txt_ekesall
        .byte   0
        .even
kesbufs:                            ; source, destination
        .word   0x0000,0x2000,0x0000,0x2800
        .word   0x0001,0x2000,0x0000,0x2800
        .word   0x0000,0x2000,0x0001,0x2800
        .word   0x0001,0x2f80,0x0000,0x2800         ; over 30000
        .word   0x0000,0x2000,0x0007,0x2f80
kesbufs9:
kesbefore:                          ; bytes before and behind the limit of 16 KByte
        .word   1,2,3,39,600
kesafter:
        .word   0,1,2,39,600
kesbads:                            ; wrong transfers: address in the KES, number of bytes
        .word   0x2100,0
        .word   0x20ff,1
        .word   0x3fff,1
        .word   0x3000,0x1000
kesbads9:
kessmall:                           ; program for the UA 880, 17 bytes to 2200H. The two before the last one are its data
        .byte   0x3a,0x0e,0x22      ; LD A,(220EH)
        .byte   0x2f                ; CPL
        .byte   0x32,0x0f,0x22      ; LD (220FH),A
        .byte   0xc9                ; RET
        .byte   0,0,0,0,0,0
        .byte   0x5a,0
        .byte   0x76,0              ; HALT
include kesz80.asm
