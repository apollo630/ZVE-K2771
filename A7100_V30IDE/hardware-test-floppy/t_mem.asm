; ---------------------------------------------------------------------------------------------------------------------
; Tests of the memory
; ---------------------------------------------------------------------------------------------------------------------

; 00: data bus. A 1 and a 0 on every data line, at the begin of every 128 KByte. The inverted word goes over the bus
; between writing and reading, so an open line cannot keep the right value
t_databus:
        call    go
        mov     dx,#FREESEG
databus1:
        mov     es,dx
        xor     di,di
        mov     bx,#1
        mov     cx,#16
databus2:
        call    databus9
        not     bx
        call    databus9
        not     bx
        shl     bx,#1
        loop    databus2
        add     dx,#0x2000
        jb      databus3
        cmp     dx,memtop
        jb      databus1
databus3:
        ret

databus9:
        push    cx
        seg     es
        mov     [di],bx
        not     bx
        seg     es
        mov     2[di],bx
        not     bx
        seg     es
        mov     cx,[di]
        cmp     bx,cx
        je      databus10
        mov     ax,#txt_edata
        call    faila
databus10:
        pop     cx
        ret

; ---------------------------------------------------------------------------------------------------------------------
; 01: address bus. The word at 20000 and the words at the addresses that differ from it in one address line (A1 to A19)
; get different values. A line without effect or two connected lines make two of them equal
; ---------------------------------------------------------------------------------------------------------------------
t_addrbus:
        mov     byte ptr addrbad,#0
        call    go
        mov     bp,#savebuf         ; save and write
        xor     bx,bx
addrbus1:
        call    addrline
        jb      addrbus2
        seg     es
        mov     ax,[di]
        mov     [bp],ax
addrbus2:
        inc     bp
        inc     bp
        inc     bx
        cmp     bx,#20
        jb      addrbus1
        xor     bx,bx
addrbus3:
        call    addrline
        jb      addrbus4
        call    addrvalue
        seg     es
        mov     [di],ax
addrbus4:
        inc     bx
        cmp     bx,#20
        jb      addrbus3
        xor     bx,bx               ; compare
        mov     bp,#results
addrbus5:
        call    addrline
        jb      addrbus6
        seg     es
        mov     ax,[di]
        mov     [bp],ax
addrbus6:
        inc     bp
        inc     bp
        inc     bx
        cmp     bx,#20
        jb      addrbus5
        mov     bp,#savebuf         ; the old contents. The low addresses belong to the monitor
        xor     bx,bx
addrbus7:
        call    addrline
        jb      addrbus8
        mov     ax,[bp]
        seg     es
        mov     [di],ax
addrbus8:
        inc     bp
        inc     bp
        inc     bx
        cmp     bx,#20
        jb      addrbus7
        mov     bp,#results
        xor     bx,bx
addrbus9:
        call    addrline
        jb      addrbus10
        call    addrvalue
        mov     cx,[bp]
        cmp     ax,cx
        je      addrbus10
        push    bx
        mov     bx,ax
        mov     ax,#txt_eaddr
        call    faila
        pop     bx
        mov     byte ptr addrbad,#1 ; the other tests would write to the memory of the monitor
addrbus10:
        inc     bp
        inc     bp
        inc     bx
        cmp     bx,#20
        jb      addrbus9
        ret

addrvalue:                          ; AX = value for the line BX
        mov     ax,bx
        inc     ax
        mov     ah,al
        not     ah
        ret

addrline:                           ; ES:DI = 20000 with the address line BX (1 to 19) inverted, 0 = none. CF = 1: no memory
        push    cx
        xor     di,di
        mov     ax,#FREESEG
        mov     cx,bx
        jcxz    addrline9
        cmp     cl,#16
        jnb     addrline1
        mov     di,#1
        shl     di,cl
        j       addrline9
addrline1:
        sub     cl,#4
        mov     di,#1
        shl     di,cl
        xor     ax,di
        xor     di,di
addrline9:
        mov     es,ax
        cmp     ax,memtop
        cmc
        pop     cx
        ret

; ---------------------------------------------------------------------------------------------------------------------
; 02: march test of the memory from 20000 to the end. 03: the same below 20000
; Six times through the whole memory: write; up: read, write inverted, two times; down: the same; read. This finds cells
; that cannot change, influence other cells or are found at more than one address
; ---------------------------------------------------------------------------------------------------------------------
t_marchhigh:
        call    addrcheck
        jb      addrcheck9
        mov     ax,#FREESEG
        mov     bx,memtop
        call    go
        call    march
        br      memreport

t_marchlow:
        call    addrcheck
        jb      addrcheck9
        mov     bx,#march
        br      lowtest

addrcheck:                          ; CF = 1: test 01 has found an error, do not run this one
        cmp     byte ptr addrbad,#1
        cmc
        jnb     addrcheck9
        mov     word ptr skip,#txt_addrbad
addrcheck9:
        ret

march:                              ; memory from segment AX to segment BX
        mov     mstart,ax
        mov     mend,bx
        mov     word ptr mcount,#0
        mov     si,#marchtab
march1:
        mov     bp,[si]             ; routine for a block of 16 KByte
        mov     bx,2[si]            ; expected word
        mov     dx,4[si]            ; new word
        push    si
        test    byte ptr 6[si],#1
        jne     march4
        mov     ax,mstart           ; up
march2:
        call    marchblock
        add     ax,#0x0400
        cmp     ax,mend
        jb      march2
        j       march6
march4:
        mov     ax,mend             ; down
march5:
        sub     ax,#0x0400
        call    marchblock
        cmp     ax,mstart
        ja      march5
march6:
        cld
        pop     si
        cmp     byte ptr inlow,#0   ; no output while the variables of the monitor are not there
        jne     march7
        mov     al,#0x2e
        call    putc
march7:
        add     si,#8
        cmp     si,#marchtab9
        jb      march1
        ret

marchblock:                         ; one block at segment AX
        push    ax
        push    ds
        push    es
        mov     ds,ax
        mov     es,ax
        mov     cx,#0x2000
        call    bp
        pop     es
        pop     ds
        pop     ax
        ret

mup_w:                              ; write DX
        xor     di,di
        mov     ax,dx
        rep
        stosw
        ret

mup_rw:                             ; up: read BX, write DX
        xor     si,si
        xor     di,di
mup_rw1:
        lodsw
        cmp     ax,bx
        jne     mup_rw3
mup_rw2:
        mov     ax,dx
        stosw
        loop    mup_rw1
        ret
mup_rw3:
        call    memerror
        j       mup_rw2

mdn_rw:                             ; down: read BX, write DX
        std
        mov     si,#0x3ffe
        mov     di,si
        j       mup_rw1

mup_r:                              ; read BX
        xor     di,di
        mov     ax,bx
mup_r1:
        repe
        scasw
        je      mup_r9
        push    si
        mov     si,di
        mov     ax,-2[si]
        call    memerror
        pop     si
        mov     ax,bx
        or      cx,cx
        jne     mup_r1
mup_r9:
        ret

memerror:                           ; count an error at ES:DI-2 (up) or DI+2 (down). Keeps the first 3 for memreport.
        push    si                  ; AX = read value, BX = expected value
        push    di
        push    dx
        push    ds
        mov     si,cs
        mov     ds,si
        mov     si,mcount
        inc     word ptr mcount
        jne     memerr1
        dec     word ptr mcount
memerr1:
        cmp     si,#3
        jnb     memerr9
        push    ax
        pushf                       ; direction?
        pop     ax
        cmp     bp,#mup_rw          ; there DI is still the address itself
        je      memerr3
        cmp     bp,#mdn_rw
        je      memerr3
        dec     di
        dec     di
memerr3:
        pop     ax
        push    cx
        mov     cl,#3
        shl     si,cl
        pop     cx
        mov     merrors[si],es
        mov     merrors+2[si],di
        mov     merrors+4[si],bx
        mov     merrors+6[si],ax
memerr9:
        pop     ds
        pop     dx
        pop     di
        pop     si
        ret

memreport:                          ; print what memerror has collected
        call    slow
        mov     cx,mcount
        jcxz    memrep9
        mov     si,#merrors
memrep1:
        push    cx
        les     di,[si+0]           ; offset and segment are stored the other way round
        mov     ax,es
        mov     es,di
        mov     di,ax
        mov     bx,4[si]
        mov     cx,6[si]
        mov     ax,#txt_ecell
        call    faila
        pop     cx
        add     si,#8
        cmp     si,#merrors+24
        jnb     memrep3
        loop    memrep1
        j       memrep9
memrep3:
        dec     cx                  ; the others are only counted
        add     errs,cx
        jnb     memrep9
        mov     word ptr errs,#0xffff
memrep9:
        push    ds
        pop     es
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Run the routine BX (AX = first segment, BX = last segment) for the memory from 00000 to 1FFFF
; The program moves to 20000, the lowest 64 KByte are saved at 30000. Nothing may use the ROM or its variables meanwhile
; ---------------------------------------------------------------------------------------------------------------------
lowtest:
        cmp     word ptr memtop,#0x4000
        jnb     lowtest1
        mov     word ptr skip,#txt_nomem
        ret
lowtest1:
        mov     lowrout,bx
        mov     byte ptr inlow,#1
        mov     dx,#KESPORT         ; the KES must not write to the memory
        mov     al,#2
        out     dx,al
        call    pause
        xor     al,al
        out     dx,al
        call    go
        mov     bx,#SAVESEG
        xor     ax,ax
        call    copy64
        mov     bx,#COPYSEG
        mov     ax,cs
        call    copy64
        jmp     #COPYSEG:#lowtest2
lowtest2:
        mov     ax,cs
        mov     ds,ax
        mov     es,ax
        mov     ss,ax
        xor     ax,ax
        mov     bx,#0x2000
        call    [lowrout]
        call    zpsoff              ; the test has written to the control byte of the ZPS
        xor     bx,bx
        mov     ax,#SAVESEG
        call    copy64
        mov     bx,#PROGSEG
        mov     ax,cs
        call    copy64
        jmp     #PROGSEG:#lowtest3
lowtest3:
        mov     ax,cs
        mov     ds,ax
        mov     es,ax
        mov     ss,ax
        call    zpsoff
        mov     byte ptr inlow,#0
        br      memreport

copy64:                             ; copy 64 KByte from segment AX to segment BX
        push    ds
        push    es
        mov     ds,ax
        mov     es,bx
        xor     si,si
        xor     di,di
        mov     cx,#0x8000
        rep
        movsw
        pop     es
        pop     ds
        ret

zpsoff:                             ; ZPS: odd parity, errors cleared, messages as the ROM sets them
        cmp     byte ptr haszps,#0
        je      zpsoff9
        push    es
        xor     ax,ax
        mov     es,ax
        mov     bx,#0x0400
        call    zpsoff1
        mov     al,#0x0e
        call    zpsoff1
        pop     es
zpsoff9:
        ret
zpsoff1:                            ; a new parity needs two writes
        seg     es
        mov     [bx],al
        seg     es
        mov     [bx],al
        ret

; ---------------------------------------------------------------------------------------------------------------------
; 04: does the memory from 20000 on keep its data for 5 seconds? 05: the same below 20000
; Every word gets the value offset XOR segment, after 5 seconds it is compared. Then the same with inverted values
; ---------------------------------------------------------------------------------------------------------------------
t_keephigh:
        call    addrcheck
        jb      keep9
        mov     ax,#FREESEG
        mov     bx,memtop
        call    go
        call    keep
        br      memreport

t_keeplow:
        call    addrcheck
        jb      keep9
        mov     bx,#keep
        br      lowtest
keep9:
        ret

keep:
        mov     mstart,ax
        mov     mend,bx
        mov     word ptr mcount,#0
        xor     dx,dx
        call    keep1
        mov     dx,#0xffff
keep1:
        mov     ax,mstart
        mov     bp,#keepwrite
keep2:
        call    marchblock
        add     ax,#0x0400
        cmp     ax,mend
        jb      keep2
        mov     ax,#5000
        call    waitms
        mov     ax,mstart
        mov     bp,#keepread
keep3:
        call    marchblock
        add     ax,#0x0400
        cmp     ax,mend
        jb      keep3
        ret

keepwrite:
        mov     bx,ax
        xor     bx,dx
        xor     di,di
keepw1:
        mov     ax,di
        xor     ax,bx
        stosw
        loop    keepw1
        ret

keepread:
        mov     si,ax
        xor     si,dx
        xor     di,di
keepr1:
        mov     bx,di
        xor     bx,si
        mov     ax,[di]
        inc     di
        inc     di
        cmp     ax,bx
        jne     keepr3
keepr2:
        loop    keepr1
        ret
keepr3:
        call    memerror
        j       keepr2

; ---------------------------------------------------------------------------------------------------------------------
; 08: byte and word accesses, also at odd addresses, in every 128 KByte
; ---------------------------------------------------------------------------------------------------------------------
t_byteword:
        call    go
        mov     dx,#FREESEG
bw1:
        mov     es,dx
        push    dx
        xor     di,di
        mov     cx,#16              ; AAAA at 0 to 1F
        mov     ax,#0xaaaa
        rep
        stosw
        seg     es
        mov     word ptr [0],#0x1234        ; word at an even address, read as bytes
        seg     es
        mov     cl,[0]
        seg     es
        mov     ch,[1]
        mov     bx,#0x1234
        xor     di,di
        call    bwcheck
        seg     es
        mov     byte ptr [2],#0x78          ; bytes, read as a word
        seg     es
        mov     byte ptr [3],#0x56
        mov     di,#2
        mov     bx,#0x5678
        call    bwword
        seg     es
        mov     word ptr [5],#0x9abc        ; word at an odd address: the neighbours stay
        mov     di,#4
        mov     bx,#0xbcaa
        call    bwword
        mov     di,#6
        mov     bx,#0xaa9a
        call    bwword
        mov     di,#5
        mov     bx,#0x9abc
        call    bwword
        seg     es
        mov     byte ptr [8],#0x11          ; one byte: the other one stays
        mov     di,#8
        mov     bx,#0xaa11
        call    bwword
        seg     es
        mov     byte ptr [11],#0x22
        mov     di,#10
        mov     bx,#0x22aa
        call    bwword
        mov     ax,#0x3344                  ; read and write in one instruction
        seg     es
        xchg    ax,[13]
        mov     cx,ax
        mov     bx,#0xaaaa
        mov     di,#13
        call    bwcheck
        mov     bx,#0x3344
        call    bwword

        mov     di,#0x40                    ; block moves with all combinations of even and odd addresses, bytes and words
        mov     cx,#0x20
        mov     ax,#0x0100
bw2:
        stosw
        add     ax,#0x0202
        loop    bw2
        mov     bp,#bwtab
bw3:
        mov     si,[bp]
        mov     di,2[bp]
        push    ds
        push    es
        pop     ds
        mov     cx,#0x10
        test    byte ptr 4[bp],#1
        jne     bw4
        rep
        movsw
        j       bw5
bw4:
        add     cx,cx
        rep
        movsb
bw5:
        pop     ds
        mov     di,2[bp]
        mov     bx,[bp]
        sub     bl,#0x40                    ; first byte of the source, high byte: the next one
        mov     bh,bl
        inc     bh
        mov     cx,#0x10
bw6:
        push    cx
        call    bwword
        pop     cx
        inc     di
        inc     di
        add     bx,#0x0202
        loop    bw6
        add     bp,#6
        cmp     bp,#bwtab9
        jb      bw3
        pop     dx
        add     dx,#0x2000
        jb      bw9
        cmp     dx,memtop
        jnb     bw9
        br      bw1
bw9:
        ret

bwword:
        seg     es
        mov     cx,[di]
bwcheck:
        cmp     bx,cx
        je      bwcheck9
        mov     ax,#txt_ecell
        call    faila
bwcheck9:
        ret

; ---------------------------------------------------------------------------------------------------------------------
; 33: block moves. 64 KByte of pseudo-random numbers go from block to block up to the end of the memory, then the last
; block is compared with the numbers, which are calculated again. The same with odd addresses. This is the fastest and most
; irregular sequence of memory accesses that the CPU can make
; ---------------------------------------------------------------------------------------------------------------------
t_blocks:
        call    addrcheck
        jb      blocks0
        cmp     word ptr memtop,#0x4000
        jnb     blocks1
        mov     word ptr skip,#txt_nomem
blocks0:
        ret
blocks1:
        call    go
        mov     byte ptr oddmove,#0
        call    blocks2
        mov     byte ptr oddmove,#1
blocks2:
        mov     bx,#0xace1
        add     bl,oddmove
        mov     ax,#FREESEG
        mov     es,ax
        xor     di,di
        mov     cx,#0x8000
blocks3:
        call    random
        mov     ax,bx
        stosw
        loop    blocks3
        mov     dx,#FREESEG
blocks4:
        mov     ax,dx
        add     dx,#0x1000
        jb      blocks6
        mov     bx,dx
        add     bx,#0x0fff
        jb      blocks6
        cmp     bx,memtop
        jnb     blocks6
        push    ds
        mov     es,dx
        mov     bl,oddmove
        xor     bh,bh
        mov     ds,ax
        xor     si,si
        mov     di,bx               ; 0 or 1
        mov     cx,#0x7fff
        rep
        movsw
        or      bx,bx
        je      blocks5
        xor     di,di               ; back to even addresses
        push    es
        pop     ds
        mov     si,bx
        mov     cx,#0x7fff
        rep
        movsw
blocks5:
        pop     ds
        j       blocks4
blocks6:
        sub     dx,#0x1000          ; the last block
        mov     es,dx
        mov     bx,#0xace1
        add     bl,oddmove
        xor     di,di
        mov     cx,#0x7fff
blocks7:
        call    random
        mov     ax,bx
        scasw
        jne     blocks9
blocks8:
        loop    blocks7
        push    ds
        pop     es
        ret
blocks9:
        push    cx
        dec     di
        dec     di
        seg     es
        mov     cx,[di]
        mov     ax,#txt_ecell
        call    faila
        inc     di
        inc     di
        pop     cx
        j       blocks8

random:                             ; next pseudo-random number in BX
        shr     bx,#1
        jnb     random9
        xor     bx,#0xb400
random9:
        ret

; ---------------------------------------------------------------------------------------------------------------------
; 06: parity logic of the OPS cards. Two words of each card, one in each half, get wrong parity in the low, the high or
; both bytes. The parity error register (PER) must show it, and the NMI must come if PC7 = 1. With the right parity nothing
; may happen. While a card writes wrong parity, no other memory access may happen, not even to the stack
; ---------------------------------------------------------------------------------------------------------------------
t_opsparity:
        cmp     byte ptr pers,#0
        jne     ops1
        mov     word ptr skip,#txt_noops
        ret
ops1:
        call    go
        mov     al,#2
        mov     bx,#int_nmi
        call    setvec
        mov     bp,#0x0fff          ; segment of the first test word: 0FFF0
        cmp     byte ptr haszps,#0
        je      ops2
        mov     bp,#0x2fff
ops2:
        mov     byte ptr card,#1
ops3:
        mov     ax,bp               ; does the card exist?
        add     ax,#0x3001
        jb      ops9
        cmp     ax,memtop
        ja      ops9
        call    opscard
        inc     byte ptr card
        add     bp,#0x4000
        jnb     ops3
ops9:
        br      perclear

opscard:                            ; card with the test words at BP:0 and BP+2000:0
        mov     es,bp
        xor     di,di
        seg     es
        mov     si,[di]             ; save the word
        mov     bx,#0x5aa5
        call    opswrong            ; which PER belongs to the card?
        seg     es
        mov     ax,[di]
        xor     bx,bx
        mov     bh,#0xff
opscard1:
        push    bx
        xor     bh,bh
        call    perport
        pop     bx
        jb      opscard2
        in      al,dx
        cmp     al,#0x0f
        je      opscard2
        cmp     bh,#0xff
        jne     opscard8            ; two of them
        mov     bh,bl
opscard2:
        inc     bl
        cmp     bl,#4
        jb      opscard1
        cmp     bh,#0xff
        je      opscard8
        push    bx
        mov     bl,bh
        xor     bh,bh
        call    perport
        pop     bx
        push    dx
        call    prcard              ; print "1:00 "
        mov     al,dl
        call    prbyte
        mov     al,#0x20
        call    putc
        pop     dx
        call    opsword
        seg     es
        mov     [di],si
        mov     ax,bp
        add     ax,#0x2000
        mov     es,ax
        call    opsword
        push    ds
        pop     es
        ret
opscard8:
        call    perclear
        seg     es
        mov     [di],si
        call    prcard              ; none or two of them
        mov     al,#0x3f
        call    putc
        mov     ax,#txt_eper
        br      error

prcard:
        call    remark
        mov     al,card
        add     al,#0x30
        call    putc
        mov     al,#0x3a
        br      putc

opsword:                            ; all tests with the word ES:0, PER = DX
        mov     bx,#0x5aa5
        call    opstests
        mov     bx,#0x4aa4
opstests:
        call    perclear
        seg     es
        mov     [di],bx
        mov     cl,#0x0f            ; no error with the right parity
        call    opsread
        mov     al,#0               ; low byte. From here to the next change of the parity no other write access
        out     dx,al
        seg     es
        mov     [di],bl
        inc     ax
        out     dx,al
        mov     cl,#0x0e
        call    opsread
        call    perclear
        seg     es
        mov     [di],bx
        mov     al,#0               ; high byte
        out     dx,al
        seg     es
        mov     1[di],bh
        inc     ax
        out     dx,al
        mov     cl,#0x0d
        call    opsread
        call    opswrong            ; both
        mov     cl,#0x0c
        call    opsread
        call    perclear            ; NMI: not with PC7 = 0, but with PC7 = 1
        mov     byte ptr nmis,#0
        call    opswrong
        seg     es
        mov     ax,[di]
        mov     al,#0
        call    opsnmi
        call    perclear
        call    opswrong
        mov     al,#0x0f
        out     #PPICTL,al
        seg     es
        mov     ax,[di]
        mov     al,#1
        call    opsnmi
        call    perclear
        seg     es
        mov     [di],bx
        ret

opsnmi:                             ; [nmis] has to be AL
        call    pause
        call    pause
        cmp     al,nmis
        je      opsnmi9
        push    bx
        xor     ah,ah
        mov     bx,ax
        mov     cl,nmis
        xor     ch,ch
        mov     ax,#txt_enmi
        call    fail2
        pop     bx
opsnmi9:
        mov     byte ptr nmis,#0
        mov     al,#0x0e
        out     #PPICTL,al
        ret

opsread:                            ; read the word, compare the PER with CL
        push    cx
        seg     es
        mov     cx,[di]
        cmp     cx,bx
        je      opsread1
        mov     ax,#txt_ecell
        call    faila
opsread1:
        in      al,dx
        pop     cx
        push    bx
        mov     bl,cl
        cmp     cl,#0x0f
        je      opsread2
        mov     cx,es               ; bit 2 = 0: address line A17 is 1
        test    ch,#0x20
        je      opsread2
        and     bl,#0x0b
opsread2:
        call    opscompare
        pop     bx
        ret

opscompare:                         ; PER AL, expected BL
        cmp     al,bl
        je      opscompare9
        push    bx
        push    cx
        xor     bh,bh
        xor     ah,ah
        mov     cx,ax
        mov     ax,#txt_eperval
        call    faila
        pop     cx
        pop     bx
opscompare9:
        ret

opswrong:                           ; write BX to ES:DI with wrong parity, whatever the port of the card is
        mov     al,#0
        out     #0x00,al
        out     #0x02,al
        out     #0x40,al
        out     #0x42,al
        seg     es
        mov     [di],bx
        inc     ax
        out     #0x00,al
        out     #0x02,al
        out     #0x40,al
        out     #0x42,al
        ret

perclear:                           ; right parity, no errors
        push    ax
        push    dx
        push    bx
        push    cx
        xor     bx,bx
perclear1:
        call    perport
        jb      perclear2
        mov     al,#1
        out     dx,al
perclear2:
        inc     bx
        cmp     bx,#4
        jb      perclear1
        pop     cx
        pop     bx
        pop     dx
        pop     ax
        ret

int_nmi:
        seg     cs
        inc     byte ptr nmis
        push    ax                  ; a second error must not call this routine again
        mov     al,#0x0e
        out     #PPICTL,al
        pop     ax
        iret

; ---------------------------------------------------------------------------------------------------------------------
; 07: parity logic of the ZPS, the same with its control byte at 00400. The test word is 0FFF0
; Bits of the control byte: 0 even parity, 1 and 2 messages to port A (PA7 low byte, PA6 high byte), 3 NMI
; ---------------------------------------------------------------------------------------------------------------------
t_zpsparity:
        cmp     byte ptr haszps,#0
        jne     zps1
        mov     word ptr skip,#txt_nozps
        ret
zps1:
        call    go
        mov     al,#2
        mov     bx,#int_nmi
        call    setvec
        mov     al,#0x0e
        out     #PPICTL,al
        xor     ax,ax
        mov     es,ax
        mov     di,#0xfff0
        seg     es
        push    [di]
        mov     bx,#0x5aa5
        call    zpsrow
        mov     bx,#0x4aa4
        call    zpsrow
        mov     bx,#0x0400
        xor     al,al
        call    zpsoff1
        seg     es
        pop     [di]
        push    ds
        pop     es
        br      zpsoff

zpsrow:                             ; SI = number of the case. BX = pattern
        mov     si,#zpstab
zpsrow1:
        mov     cx,[si]             ; CL = which bytes, CH = control byte for reading
        mov     dx,2[si]            ; DL = expected bits of port A, DH = number of NMIs
        mov     byte ptr nmis,#0
        push    si
        mov     si,#0x0400
        mov     al,#0
        call    zpsset
        seg     es
        mov     [di],bx             ; right parity
        mov     al,#0x0f            ; NMI possible
        out     #PPICTL,al
        mov     ax,#0x0001
        test    cl,#3
        je      zpsrow5
        test    cl,#1
        je      zpsrow3
        test    cl,#2
        je      zpsrow2
        seg     es                  ; word. From here to the next label no other memory access
        mov     [si],al
        seg     es
        mov     [di],bx
        seg     es
        mov     [si],ah
        j       zpsrow5
zpsrow2:
        seg     es                  ; low byte
        mov     [si],al
        seg     es
        mov     [di],bl
        seg     es
        mov     [si],ah
        j       zpsrow5
zpsrow3:
        seg     es                  ; high byte
        mov     [si],al
        seg     es
        mov     1[di],bh
        seg     es
        mov     [si],ah
zpsrow5:
        mov     al,#0
        call    zpsset
        mov     al,ch
        call    zpsset
        seg     es
        mov     ax,[di]
        call    pause
        in      al,#PPIA
        mov     cl,al
        and     cl,#0xc0
        push    cx
        mov     al,#0
        call    zpsset
        pop     cx
        in      al,#PPIA            ; cleared again?
        and     al,#0xc0
        cmp     al,#0xc0
        je      zpsrow6
        mov     ch,al
        mov     ax,#txt_ezpsclr
        call    error
zpsrow6:
        mov     al,#0x0e
        out     #PPICTL,al
        push    bx
        mov     ch,nmis
        mov     bx,dx
        cmp     bx,cx
        je      zpsrow7
        mov     ax,#txt_ezps
        call    faila
zpsrow7:
        pop     bx
        pop     si
        add     si,#4
        cmp     si,#zpstab9
        jnb     zpsrow9
        br      zpsrow1
zpsrow9:
        ret

zpsset:                             ; control byte = AL
        seg     es
        mov     [si],al
        seg     es
        mov     [si],al
        ret
