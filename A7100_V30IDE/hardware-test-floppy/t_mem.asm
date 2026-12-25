; ---------------------------------------------------------------------------------------------------------------------
; Tests of the memory
; ---------------------------------------------------------------------------------------------------------------------

MERRORS     =   8                   ; so many errors of a memory test are printed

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
; B0: write. R1, R2: upwards, read, write inverted. R3, R4: the same downwards. This finds data bits that cannot change,
; influence other cells or are found at more than one address. A byte and its inverted value have the same parity bit,
; so R5 to R8 do the same for the parity bits (94, 6B: 0; A5, 5A: 1), R6 and R8 with byte accesses. R9: read
; ---------------------------------------------------------------------------------------------------------------------
t_marchhigh:
        call    addrcheck
        jb      addrcheck9
        mov     ax,#FREESEG
        mov     bx,memtop
        call    memrange
        call    go
        call    march
        br      memreport

t_marchlow:
        call    addrcheck
        jb      addrcheck9
        call    lowrange
        mov     bx,#march
        br      lowtest

addrcheck:                          ; CF = 1: test 01 has found an error, do not run this one
        cmp     byte ptr addrbad,#1
        cmc
        jnb     addrcheck9
        mov     word ptr skip,#txt_addrbad
addrcheck9:
        ret

march:                              ; memory from [mstart] to [mend]
        call    meminit
        mov     byte ptr mdots,#4
        mov     byte ptr mphase,#0x30
        mov     si,#marchtab
march1:
        mov     bp,[si]             ; routine for a block
        mov     bx,2[si]            ; expected word
        mov     dx,4[si]            ; new word
        mov     al,6[si]
        mov     mdown,al
        push    si
        call    allblocks
        pop     si
        mov     al,#0x42            ; "B0", "R1" ...
        cmp     byte ptr mphase,#0x30
        je      march2
        mov     al,#0x52
march2:
        mov     ah,mphase
        call    memlabel
        inc     byte ptr mphase
        add     si,#8
        cmp     si,#marchtab9
        jb      march1
        ret

lowrange:                           ; the range of the tests 03 and 05
        xor     ax,ax
        mov     bx,#0x2000

memrange:                           ; set and print the range: segments AX to BX
        mov     mstart,ax
        mov     mend,bx
        sub     bx,ax
        mov     cl,#10
        shr     bx,cl
        mov     mblocks,bx
        mov     al,pers
        or      al,haszps
        mov     hasparity,al
        xor     dx,dx
        mov     ax,mstart
        or      ax,ax
        jne     memrange1
        cmp     byte ptr hasparity,#0
        je      memrange1
        mov     dl,#0x10            ; the first bytes are left out, see marchblock
memrange1:
        call    praddr
        mov     ax,#txt_to
        call    puts
        mov     ax,mend
        dec     ax
        mov     dx,#15
        br      praddr

meminit:                            ; no errors yet, look for parity errors
        xor     ax,ax
        mov     mcount,ax
        mov     mstored,ax
        mov     mbits,ax
        mov     mparity,ax
        mov     parcount,ax
        mov     mhigh,ax
        mov     mhigh+2,ax
        dec     ax
        mov     mlow,ax
        mov     mlow+2,ax
        mov     al,hasparity
        mov     parity,al
        or      al,al
        je      meminit1
        mov     al,#2
        mov     bx,#int_parity
        call    setvec
        call    perclear
        call    zpsoff
        mov     al,inlow
meminit1:
        mov     skiplow,al
        cmp     byte ptr inlow,#0
        jne     meminit9
        call    newline4
meminit9:
        ret

memlabel:                           ; print ">", AL and, if it is not 0, AH
        cmp     byte ptr inlow,#0   ; no output while the variables of the monitor are not there
        jne     memlabel9
        push    ax
        mov     al,#0x3e
        call    putc
        pop     ax
        call    putc
        mov     al,ah
        or      al,al
        je      memlabel9
        call    putc
memlabel9:
        ret

; The routine BP for all blocks of 16 KByte, with [mdots] dots on the screen. BX = expected word, DX = new word
allblocks:
        mov     word ptr mdotsum,#0
        cmp     byte ptr mdown,#0
        jne     allblocks2
        mov     ax,mstart           ; up
allblocks1:
        call    marchblock
        call    memdot
        add     ax,#0x0400
        cmp     ax,mend
        jb      allblocks1
        ret
allblocks2:
        mov     ax,mend             ; down
allblocks3:
        sub     ax,#0x0400
        call    marchblock
        call    memdot
        cmp     ax,mstart
        ja      allblocks3
        ret

memdot:
        push    ax
        mov     al,mdots
        xor     ah,ah
        add     ax,mdotsum
        cmp     ax,mblocks
        jb      memdot2
        sub     ax,mblocks
        cmp     byte ptr inlow,#0
        jne     memdot2
        push    ax
        mov     al,#0x2e
        call    putc
        pop     ax
memdot2:
        mov     mdotsum,ax
        pop     ax
        ret

; One block at segment AX. Routines: SI = begin, CX = number of words, DS = ES = segment. They keep BP and DX and load
; every word or byte with LODS, so SI tells the address of an error. If there is parity, an error causes an NMI.
; Therefore its vector stays (00008) and, with a ZPS, the control byte 00400: 00000 to 0000F and 00400, 00401 are left out
marchblock:
        push    ax
        push    ds
        push    es
        cmp     byte ptr parity,#0
        je      marchbl1
        push    ax
        mov     al,#0x0f            ; PC7 = 1
        out     #PPICTL,al
        pop     ax
marchbl1:
        mov     cl,mdown
        mov     ch,skiplow
        mov     ds,ax
        mov     es,ax
        or      ax,ax
        jne     marchbl2
        or      ch,ch
        jne     marchbl3
marchbl2:
        xor     si,si
        mov     cx,#0x2000
        call    bp
        j       marchbl9
marchbl3:
        or      cl,cl
        jne     marchbl4
        call    marchlow1
        call    marchlow2
        j       marchbl9
marchbl4:
        call    marchlow2
        call    marchlow1
marchbl9:
        cld
        mov     al,#0x0e
        out     #PPICTL,al
        pop     es
        pop     ds
        pop     ax
        ret
marchlow1:
        mov     si,#0x0010
        mov     cx,#0x01f8
        jmp     bp
marchlow2:
        mov     si,#0x0402
        mov     cx,#0x1dff
        jmp     bp

mup_w:                              ; write DX
        cld
        mov     di,si
        mov     ax,dx
        rep
        stosw
        ret

mup_rw:                             ; up: read BX, write DX
        cld
        mov     di,si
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
        add     si,cx
        add     si,cx
        dec     si
        dec     si
        mov     di,si
        j       mup_rw1

mup_brw:                            ; up, bytes: read BL, write DL
        cld
        add     cx,cx
        mov     di,si
mup_brw1:
        lodsb
        cmp     al,bl
        jne     mup_brw3
mup_brw2:
        mov     al,dl
        stosb
        loop    mup_brw1
        ret
mup_brw3:
        call    memerror
        j       mup_brw2

mdn_brw:                            ; down, bytes
        std
        add     cx,cx
        add     si,cx
        dec     si
        mov     di,si
        j       mup_brw1

mup_r:                              ; read BX
        cld
mup_r1:
        lodsw
        cmp     ax,bx
        jne     mup_r3
mup_r2:
        loop    mup_r1
        ret
mup_r3:
        call    memerror
        j       mup_r2

; ---------------------------------------------------------------------------------------------------------------------
; Errors of the tests 02 to 05. AX = read value (AL with the byte routines), BX = expected value, SI = address behind it.
; memerror and int_parity keep all registers. memnote counts and keeps the first 8 errors: DI:SI = address, BX = expected,
; DX = read, AX = 0. For a parity error AH = 80H + 1 (low byte) + 2 (high byte), + 40H: not while reading the tested
; memory, AL = port of the error register, FF = ZPS, FE = no register shows an error
; ---------------------------------------------------------------------------------------------------------------------
memerror:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    ds
        mov     dx,ax
        pushf
        pop     cx
        call    memaddr
        jnb     memerr2
        mov     dx,bx               ; byte: the other half of the word is right
        jne     memerr1
        mov     dl,al
        j       memerr2
memerr1:
        mov     dh,al
memerr2:
        mov     di,ds
        mov     ax,cs
        mov     ds,ax
        xor     ax,ax
        call    memnote
        pop     ds
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

memaddr:                            ; SI = address of the word before SI, CX = flags (direction), BP = routine
        cmp     bp,#mup_brw         ; CF = 1: byte, ZF = 0: the high one
        je      memaddr3
        cmp     bp,#mdn_brw
        je      memaddr3
        dec     si
        dec     si
        test    ch,#4
        je      memaddr1
        add     si,#4
memaddr1:
        clc
        ret
memaddr3:
        dec     si
        test    ch,#4
        je      memaddr4
        inc     si
        inc     si
memaddr4:
        mov     cx,si
        and     si,#0xfffe
        and     cl,#1
        stc
        ret

memnote:
        inc     word ptr mcount
        jne     memnote1
        dec     word ptr mcount
memnote1:
        test    ah,#0x40
        jne     memnote5
        cmp     di,mlow             ; lowest and highest address
        ja      memnote3
        jb      memnote2
        cmp     si,mlow+2
        jnb     memnote3
memnote2:
        mov     mlow,di
        mov     mlow+2,si
memnote3:
        cmp     di,mhigh
        jb      memnote5
        ja      memnote4
        cmp     si,mhigh+2
        jb      memnote5
memnote4:
        mov     mhigh,di
        mov     mhigh+2,si
memnote5:
        or      ah,ah
        jne     memnote6
        push    dx
        xor     dx,bx
        or      mbits,dx
        pop     dx
        j       memnote7
memnote6:
        or      mparity,ah
memnote7:
        cmp     word ptr mstored,#MERRORS*10
        jnb     memnote9
        push    bp
        mov     bp,mstored
        add     bp,#merrors         ; SS = DS
        mov     [bp],di
        mov     2[bp],si
        mov     4[bp],bx
        mov     6[bp],dx
        mov     8[bp],ax
        pop     bp
        add     word ptr mstored,#10
memnote9:
        ret

int_parity:                         ; NMI
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    ds
        mov     di,ds
        mov     ax,cs
        mov     ds,ax
        mov     al,#0x0e
        out     #PPICTL,al
        push    bp
        mov     bp,sp
        mov     cx,20[bp]           ; flags
        pop     bp
        call    memaddr
        push    bx
        call    parfind
        pop     bx
        cmp     bp,#mup_w           ; these do not read
        je      intpar1
        cmp     bp,#keepwrite
        jne     intpar2
intpar1:
        or      ah,#0x40
intpar2:
        call    memnote
        inc     word ptr parcount
        cmp     word ptr parcount,#500      ; an error in the program itself would never end
        jb      intpar3
        mov     byte ptr parity,#0
        j       intpar4
intpar3:
        mov     al,#0x0f
        out     #PPICTL,al
intpar4:
        pop     ds
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        iret

parfind:                            ; AX = what memnote needs. Clears the error. Changes BX, CX, DX
        xor     bx,bx
parfind1:
        call    perport
        jb      parfind2
        in      al,dx
        and     al,#3
        xor     al,#3
        jne     parfind3
parfind2:
        inc     bx
        cmp     bx,#4
        jb      parfind1
        mov     ax,#0x80fe
        cmp     byte ptr haszps,#0
        je      parfind9
        in      al,#PPIA
        and     al,#0xc0
        cmp     al,#0xc0
        mov     dl,al
        mov     al,#0xfe
        je      parfind9
        mov     ax,#0x83ff
        test    dl,#0x80            ; low byte
        je      parfind4
        and     ah,#0xfe
parfind4:
        test    dl,#0x40
        je      parfind5
        and     ah,#0xfd
parfind5:
        push    ax
        call    zpsoff
        pop     ax
        ret
parfind3:
        mov     ah,al
        or      ah,#0x80
        mov     al,dl
        call    perclear
parfind9:
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Table of the errors
; ---------------------------------------------------------------------------------------------------------------------
memreport:
        push    ds
        pop     es
        call    slow
        cmp     word ptr mcount,#0
        jne     memrep1
        ret
memrep1:
        call    newline
        mov     ax,#txt_mhead
        call    puts
        mov     si,#merrors
memrep2:
        call    newline4
        mov     bx,8[si]
        test    bh,#0x40
        jne     memrep3
        mov     ax,[si]
        mov     dx,2[si]
        call    praddr
        mov     al,#13
        call    tab
        mov     ax,4[si]
        call    prhex
memrep3:
        mov     al,#23
        call    tab
        or      bh,bh
        jne     memrep4
        mov     ax,6[si]
        call    prhex
        mov     al,#29
        call    tab
        mov     ax,4[si]
        xor     ax,6[si]
        call    prbits
        j       memrep7
memrep4:
        mov     al,#0x2d
        call    putc
        mov     al,#29
        call    tab
        mov     al,bh
        call    prparity
        mov     ax,#txt_pnone
        cmp     bl,#0xfe
        je      memrep5
        mov     ax,#txt_pzps
        cmp     bl,#0xff
        je      memrep5
        mov     ax,#txt_pport
        call    puts
        mov     al,bl
        call    prbyte
        j       memrep6
memrep5:
        call    puts
memrep6:
        test    bh,#0x40
        je      memrep7
        mov     ax,#txt_pprog
        call    puts
memrep7:
        add     si,#10
        mov     ax,si
        sub     ax,#merrors
        cmp     ax,mstored
        blo     memrep2
        mov     ax,mcount
        add     errs,ax
        jnb     memrep8
        mov     word ptr errs,#0xffff
memrep8:
        cmp     ax,#1               ; all together
        je      memrep12
        cmp     word ptr mlow,#0xffff
        je      memrep12
        call    newline
        mov     ax,#txt_mall
        call    puts
        mov     ax,mlow
        mov     dx,mlow+2
        call    praddr
        mov     ax,#txt_to
        call    puts
        mov     ax,mhigh
        mov     dx,mhigh+2
        call    praddr
        mov     al,#29
        call    tab
        mov     ax,mbits
        or      ax,ax
        je      memrep10
        call    prbits
memrep10:
        mov     al,mparity
        or      al,al
        je      memrep12
        cmp     word ptr mbits,#0
        je      memrep11
        push    ax
        mov     ax,#txt_comma
        call    puts
        pop     ax
memrep11:
        call    prparity
memrep12:
        ret

prparity:                           ; "PARITY LOW BYTE", AL = bits 0 and 1
        push    ax
        mov     ax,#txt_parity
        call    puts
        pop     ax
        and     al,#3
        je      prparity9
        push    ax
        cmp     al,#2
        mov     ax,#txt_low
        jb      prparity1
        mov     ax,#txt_high
        je      prparity1
        mov     ax,#txt_lowhigh
prparity1:
        call    puts
        pop     ax
prparity9:
        ret

prbits:                             ; print AX as 4 x 4 binary digits
        push    bx
        push    cx
        mov     bx,ax
        mov     cx,#16
prbits1:
        mov     al,#0x30
        shl     bx,#1
        adc     al,#0
        call    putc
        dec     cx
        je      prbits9
        test    cl,#3
        jne     prbits1
        mov     al,#0x20
        call    putc
        j       prbits1
prbits9:
        pop     cx
        pop     bx
        ret

praddr:                             ; print the address AX:DX with 5 digits. Changes AX, CX
        push    bx
        mov     cl,#4
        rol     ax,cl
        mov     bl,al
        and     bl,#0x0f
        and     al,#0xf0
        add     ax,dx
        adc     bl,#0
        push    ax
        mov     al,bl
        and     al,#0x0f
        add     al,#0x30
        cmp     al,#0x3a
        jb      praddr1
        add     al,#7
praddr1:
        call    putc
        pop     ax
        call    prhex
        pop     bx
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Run the routine BX for the memory from 00000 to 1FFFF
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
; Every word gets the value offset XOR segment XOR DX, after 5 seconds it is compared. Four times: DX = 0, FFFF (inverted),
; 0101 (inverted parity bits), FEFE (both). B: written, W: waited, R: read
; ---------------------------------------------------------------------------------------------------------------------
t_keephigh:
        call    addrcheck
        jb      keep9
        mov     ax,#FREESEG
        mov     bx,memtop
        call    memrange
        call    go
        call    keep
        br      memreport

t_keeplow:
        call    addrcheck
        jb      keep9
        call    lowrange
        mov     bx,#keep
        br      lowtest
keep9:
        ret

keep:
        call    meminit
        mov     byte ptr mdots,#2
        mov     byte ptr mdown,#0
        xor     dx,dx
        call    keep1
        mov     dx,#0xffff
        call    keep1
        mov     dx,#0x0101
        call    keep1
        mov     dx,#0xfefe
keep1:
        mov     bp,#keepwrite
        call    allblocks
        mov     ax,#0x0042
        call    memlabel
        mov     cx,#5
keep2:
        mov     ax,#1000
        call    waitms
        cmp     byte ptr inlow,#0
        jne     keep3
        mov     al,#0x2e
        call    putc
keep3:
        loop    keep2
        mov     ax,#0x0057
        call    memlabel
        mov     bp,#keepread
        call    allblocks
        mov     ax,#0x0052
        br      memlabel

keepwrite:
        cld
        mov     di,si
        mov     bx,es
        xor     bx,dx
keepw1:
        mov     ax,di
        xor     ax,bx
        stosw
        loop    keepw1
        ret

keepread:
        cld
        mov     di,es
        xor     di,dx
keepr1:
        mov     bx,si
        xor     bx,di
        lodsw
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
; may happen. While a card writes wrong parity, no other memory access may happen, not even to the stack.
; First the PER of each card is searched and printed. The tests run twice: normally with odd parity, then the whole memory
; of the cards is written again with even parity ([opsnorm] = 0), so that odd parity is the wrong one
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
        mov     bx,#opsmap
        call    opscards
        mov     bl,pers             ; as many registers as cards?
        xor     cx,cx
ops2:
        shr     bl,#1
        adc     ch,cl
        or      bl,bl
        jne     ops2
        mov     bl,card
        dec     bx
        xor     bh,bh
        mov     cl,ch
        mov     ch,bh
        cmp     bx,cx
        je      ops3
        mov     ax,#txt_epers
        call    fail2
ops3:
        call    newline4
        mov     ax,#txt_odd
        call    puts
        mov     bx,#opstest
        call    opscards
        call    remark4
        mov     ax,#txt_even
        call    puts
        mov     al,#0
        call    opsturn
        mov     bx,#opstest
        call    opscards
        mov     al,#1

opsturn:                            ; the memory of all cards gets the parity AL: 1 odd, 0 even. PC7 = 0: no NMI
        cli
        cld
        mov     opsnorm,al
        call    perclear
        push    ds
        mov     cx,memtop
        mov     ax,#0x2000
        cmp     byte ptr haszps,#0
        jne     opsturn1
        xor     ax,ax
opsturn1:
        mov     ds,ax               ; blocks of 16 KByte
        mov     es,ax
        push    cx
        xor     si,si
        mov     di,si
        mov     cx,#0x2000
        rep
        movsw
        pop     cx
        add     ax,#0x0400
        cmp     ax,cx
        jb      opsturn1
        pop     ds
        push    ds
        pop     es
        br      perclear

opscards:                           ; call BX for each card with the test words at BP:0 and BP+2000:0
        mov     bp,#0x0fff          ; segment of the first test word: 0FFF0
        cmp     byte ptr haszps,#0
        je      opscards1
        mov     bp,#0x2fff
opscards1:
        mov     byte ptr card,#1
opscards2:
        mov     ax,bp               ; does the card exist?
        sub     ax,#0x0fff
        cmp     ax,memtop
        jnb     opscards9
        push    bx
        push    bp
        call    bx
        pop     bp
        pop     bx
        inc     byte ptr card
        add     bp,#0x4000
        jnb     opscards2
opscards9:
        push    ds
        pop     es
        br      perclear

opsmap:                             ; which PER belongs to the card? [cardport] = its number, FF = none
        call    opscell
        seg     es
        mov     si,[di]             ; save the word
        mov     bx,#0x5aa5
        call    opswrong
        seg     es
        mov     ax,[di]
        xor     bx,bx
        mov     bh,#0xff
opsmap1:
        push    bx
        xor     bh,bh
        call    perport
        pop     bx
        jb      opsmap2
        in      al,dx
        cmp     al,#0x0f
        je      opsmap2
        cmp     bh,#0xff
        mov     bh,bl
        je      opsmap2
        mov     bh,#0xfe            ; two of them
opsmap2:
        inc     bl
        cmp     bl,#4
        jb      opsmap1
        call    perclear
        seg     es
        mov     [di],si
        push    bx
        call    newline4
        mov     ax,#txt_opscard
        call    puts
        mov     al,card
        add     al,#0x30
        call    putc
        mov     al,#0x20
        call    putc
        call    putc
        mov     ax,bp               ; first and last address
        sub     ax,#0x0fff
        mov     bx,ax
        xor     dx,dx
        call    praddr
        mov     ax,#txt_to
        call    puts
        mov     ax,bx
        add     ax,#0x4000
        jb      opsmap3
        cmp     ax,memtop
        jb      opsmap4
opsmap3:
        mov     ax,memtop
opsmap4:
        dec     ax
        mov     dx,#15
        call    praddr
        mov     ax,#txt_opsport
        call    puts
        pop     bx
        mov     cl,bh
        xchg    bh,bl
        xor     bh,bh
        push    bx
        mov     bl,card
        mov     cardport-1[bx],cl
        pop     bx
        cmp     cl,#4
        jnb     opsmap8
        call    perport
        mov     al,dl
        br      prbyte
opsmap8:
        mov     al,#0x3f
        call    putc
        mov     ax,#txt_eper
        br      error

opscell:                            ; ES:DI = first test word
        mov     es,bp
        xor     di,di
        ret

opstest:
        xor     bh,bh
        mov     bl,card
        mov     bl,cardport-1[bx]
        cmp     bl,#4
        jnb     opstest9
        call    perport
        call    opscell
        call    opsword
        mov     ax,bp
        add     ax,#0x2000
        cmp     ax,memtop
        jnb     opstest9
        mov     es,ax
opsword:                            ; all tests with the word ES:0, PER = DX
        seg     es
        push    [di]
        mov     bx,#0x5aa5
        call    opstests
        mov     bx,#0x4aa4
        call    opstests
        seg     es
        pop     [di]
opstest9:
        ret

opstests:
        call    perclear
        seg     es
        mov     [di],bx
        mov     cl,#0x0f            ; no error with the right parity
        call    opsread
        mov     al,opsnorm          ; low byte. From here to the next change of the parity no other write access
        xor     al,#1
        out     dx,al
        seg     es
        mov     [di],bl
        xor     al,#1
        out     dx,al
        mov     cl,#0x0e
        call    opsread
        call    perclear
        seg     es
        mov     [di],bx
        mov     al,opsnorm          ; high byte
        xor     al,#1
        out     dx,al
        seg     es
        mov     1[di],bh
        xor     al,#1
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
        mov     al,opsnorm
        xor     al,#1
        out     #0x00,al
        out     #0x02,al
        out     #0x40,al
        out     #0x42,al
        seg     es
        mov     [di],bx
        xor     al,#1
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
        mov     al,opsnorm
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
; The tests run with two patterns and both parities, for the second one the ZPS is written again with even parity
; ([zpsnorm] = 1)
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
        call    newline4
        mov     ax,#txt_odd
        call    puts
        call    zpsrows
        call    remark4
        mov     ax,#txt_even
        call    puts
        mov     al,#1
        call    zpsturn
        call    zpsrows
        mov     al,#0
        call    zpsturn
        seg     es
        pop     [di]
        push    ds
        pop     es
        br      zpsoff

zpsturn:                            ; the ZPS gets the parity AL: 0 odd, 1 even. No messages, no NMI
        cli
        cld
        mov     zpsnorm,al
        push    ds
        push    di
        push    es
        pop     ds
        mov     si,#0x0400
        mov     [si],al             ; from here to the end of REP nothing reads a parity error, the messages are off
        mov     [si],al
        mov     bx,#0x1000
        call    zpsturn1
        mov     ds,bx
        mov     es,bx
        call    zpsturn1
        xor     ax,ax
        mov     es,ax
        pop     di
        pop     ds
        mov     al,#0
        mov     si,#0x0400
        br      zpsset
zpsturn1:
        xor     si,si
        mov     di,si
        mov     cx,#0x8000
        rep
        movsw
        ret

zpsrows:
        mov     bx,#0x5aa5
        call    zpsrow
        mov     bx,#0x4aa4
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
        mov     ah,zpsnorm
        mov     al,ah
        xor     al,#1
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

zpsset:                             ; control byte = AL, with the present parity. Changes AL
        xor     al,zpsnorm
        seg     es
        mov     [si],al
        seg     es
        mov     [si],al
        ret
