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
keswait5:                           ; read the error status
        push    IFUNC
        push    IMOD
        push    IBUFFER
        push    IBUFFER+2
        push    ICOUNT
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

        mov     si,#kesdiag         ; diagnostic programs of the KES
kes4:
        lodsb
        or      al,al
        je      kes5
        mov     IMOD+1,al
        mov     byte ptr IFUNC,#0x0f
        lodsw
        mov     bx,ax
        call    kesok
        j       kes4
kes5:
        mov     byte ptr IMOD+1,#0

        mov     si,#kesbufs         ; buffer of the KES: write from odd and even addresses, over a limit of 64 KByte, read
kes6:
        call    kesbuffer
        jnb     kes61
        ret
kes61:
        add     si,#8
        cmp     si,#kesbufs9
        jb      kes6

        mov     word ptr IBUFFER,#kesz80    ; load and start a program for the UA 880 on the KES
        mov     IBUFFER+2,cs
        mov     word ptr ICYL,#0x2200
        mov     word ptr ICOUNT,#16
        mov     byte ptr IHEAD,#0xff
        mov     byte ptr IFUNC,#0x0e
        mov     bx,#txt_ekesbuf
        call    kesok
        jb      kes9
        mov     word ptr iopb+26,#0x2200
        mov     word ptr iopb+28,#0
        mov     byte ptr IFUNC,#0x0c
        mov     bx,#txt_ekesz80
        call    kesok
        jb      kes9
        mov     word ptr iopb+26,#0
        mov     word ptr IBUFFER,#results
        mov     byte ptr IHEAD,#0
        mov     byte ptr IFUNC,#0x0e
        mov     bx,#txt_ekesbuf
        call    kesok
        jb      kes9
        mov     cx,results+14
        mov     bx,#0xa55a
        mov     ax,#txt_ekesz80
        call    fail2if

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
        br      kesdma
kes9:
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
        mov     byte ptr drive,#0
        mov     word ptr retries,#0
        mov     byte ptr found,#0
fdread3:
        call    fdfind
        jb      fdread8
        mov     byte ptr found,#1
        call    remark              ; the drives with a readable floppy
        call    prdrive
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
        jne     fdretries
        mov     word ptr skip,#txt_nofloppy
        ret
fdread9:
        mov     ax,#txt_ekes
        br      error
fdread10:
        mov     byte ptr stopped,#1
        ret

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
; and gets its old contents again. The floppy must be formatted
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
        br      fdretries
fdwrite12:
        ret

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

kesdiag:                            ; high byte of the modifier for the function 0F, error text
        .byte   0x01
        .word   txt_ekesrom
        .byte   0x04
        .word   txt_ekesram
        .byte   0x08
        .word   txt_ekesctc
        .byte   0x10
        .word   txt_ekesdmac
        .byte   0
        .even
kesbufs:                            ; source, destination
        .word   0x0000,0x2000,0x0000,0x2800
        .word   0x0001,0x2000,0x0000,0x2800
        .word   0x0000,0x2000,0x0001,0x2800
        .word   0x0001,0x2f80,0x0000,0x2800         ; over 30000
        .word   0x0000,0x2000,0x0007,0x2f80
kesbufs9:
kesz80:                             ; program for the UA 880, 16 bytes to 2200H. The last two are its data
        .byte   0x3a,0x0e,0x22      ; LD A,(220EH)
        .byte   0x2f                ; CPL
        .byte   0x32,0x0f,0x22      ; LD (220FH),A
        .byte   0xc9                ; RET
        .byte   0,0,0,0,0,0
        .byte   0x5a,0
