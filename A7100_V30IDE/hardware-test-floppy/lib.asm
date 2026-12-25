; ---------------------------------------------------------------------------------------------------------------------
; Routines for all tests
; ---------------------------------------------------------------------------------------------------------------------

; Errors. The first 4 of a test are printed, the others only counted. Keep all registers, can be used with both clocks
; error: AX = text. fail2: also BX = expected and CX = read value. faila: also the address ES:DI
error:
        call    errhead
        jnb     fail9
        push    ax
        call    puts
        pop     ax
fail9:
        ret

fail2:
        call    errhead
        jnb     fail9
        push    ax
        push    bx
        push    cx
        call    puts
fail21:
        push    cx
        push    bx
        mov     ax,#txt_expected
        call    puts
        pop     ax
        call    prhex
        mov     ax,#txt_read
        call    puts
        pop     ax
        call    prhex
        pop     cx
        pop     bx
        pop     ax
        ret

faila:
        call    errhead
        jnb     fail9
        push    ax
        push    bx
        push    cx
        call    puts
        push    cx
        mov     ax,#txt_at
        call    puts
        mov     ax,es
        call    prhex
        mov     al,#0x3a
        call    putc
        mov     ax,di
        call    prhex
        pop     cx
        j       fail21

errhead:                            ; count the error. CF = 1: it has to be printed, the line has begun
        inc     word ptr errs
        jne     errhead1
        dec     word ptr errs
errhead1:
        cmp     word ptr errs,#5
        jnb     errhead9
        push    ax
        call    newline
        mov     ax,#txt_err
        call    puts
        pop     ax
        stc
errhead9:
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Clock switch: bit 4 of port A of the PPI
; The mode word 84H makes port A an output and clears it, this selects the fast clock at once. 94H makes it an input
; again, and a resistor on the V30IDE board keeps the level. Bit 5 has to stay 0 (soft reset).
; go: clock under test. slow: slow clock. Both keep all registers and flags. They clear PC7: no NMI
; ---------------------------------------------------------------------------------------------------------------------
go:
        pushf
        cmp     word ptr clk,#0
        je      go9
        push    ax
        mov     byte ptr isfast,#1
        mov     al,#0x84
        out     #PPICTL,al
        call    pause
        mov     al,#0x94
        out     #PPICTL,al
        call    pause
        mov     al,#9
        out     #PPICTL,al
        pop     ax
go9:
        popf
        ret

slow:
        pushf
        cmp     byte ptr isfast,#0
        je      slow9
        push    ax
        mov     al,#0x84
        out     #PPICTL,al
        call    pause
        mov     al,#0x10
        out     #PPIA,al
        call    pause
        mov     al,#0x94
        out     #PPICTL,al
        call    pause
        mov     al,#9               ; PC4 = 1 as in the monitor; every mode word clears port C
        out     #PPICTL,al
        mov     byte ptr isfast,#0
        pop     ax
slow9:
        popf
pause:                              ; pause between two accesses to a chip: CALL and RET take about 3 us at 15 MHz
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Time
; t0start, t0get: counter 0. AX = time in 1/1.2288 us, at most 53 ms
; tstart, elapsed: counter 1. [since] = time in 1/153.6 ms, "elapsed" has to be called more often than every 426 ms
; setlimit: AX = limit in ms, then tstart. over: CF = 1 if the limit is over. waitms: wait AX ms
; All routines keep all other registers.
; ---------------------------------------------------------------------------------------------------------------------
t0start:
        push    ax
        mov     al,#0x30            ; mode 0, starts with the second byte
        out     #PITCTL,al
        call    pause
        xor     al,al
        out     #CNT0,al
        call    pause
        out     #CNT0,al
        pop     ax
        ret

t0get:
        xor     al,al
        out     #PITCTL,al          ; latch the counter
        call    pause
        in      al,#CNT0
        mov     ah,al
        call    pause
        in      al,#CNT0
        xchg    al,ah
        neg     ax
        ret

tstart:                             ; look if the counter runs, because at 15 MHz the PIT could miss a byte
        push    ax
        push    bx
        push    cx
        call    timeslow
        mov     cx,#5
tstart1:
        mov     al,#0x70
        out     #PITCTL,al
        call    pause
        xor     al,al
        out     #CNT1,al
        call    pause
        out     #CNT1,al
        call    pause
        call    t1get
        mov     lasttime,ax
        push    cx
        mov     cx,#100
tstart2:
        call    t1get
        cmp     ax,lasttime
        jne     tstart3             ; CX is not 0
        loop    tstart2
tstart3:
        mov     bx,cx
        pop     cx
        or      bx,bx
        jne     tstart4
        loop    tstart1
tstart4:
        xor     ax,ax
        mov     since,ax
        mov     since+2,ax
        mov     stuck,ax
        pop     cx
        pop     bx
        pop     ax
        j       timego

timeslow:                           ; the time is measured with the slow clock, so that errors of the PIT at 15 MHz do not
        push    ax                  ; look like errors of another part. [keepfast] = 1: not in this test
        mov     al,isfast
        and     al,keepfast
        xor     al,isfast
        mov     timefast,al
        pop     ax
        je      timego9
        br      slow
timego:
        cmp     byte ptr timefast,#0
        je      timego9
        br      go
timego9:
        ret

t1get:                              ; AX = counter 1, counted from 0 upwards. Two reads have to agree: a wrong one at
        push    bx                  ; 15 MHz would end a time limit much too early
        push    cx
        mov     cx,#10
        call    t1get2
t1get1:
        mov     bx,ax
        call    t1get2
        push    ax
        sub     ax,bx
        cmp     ax,#50              ; at most 0.3 ms between them
        pop     ax
        jb      t1get9
        loop    t1get1
t1get9:
        pop     cx
        pop     bx
        ret
t1get2:
        mov     al,#0x40
        out     #PITCTL,al
        call    pause
        in      al,#CNT1
        mov     ah,al
        call    pause
        in      al,#CNT1
        xchg    al,ah
        neg     ax
        ret

elapsed:
        call    timeslow
        push    ax
        push    bx
        call    t1get
        mov     bx,ax
        inc     word ptr stuck
        sub     ax,lasttime
        je      elapsed1
        mov     word ptr stuck,#0
elapsed1:
        mov     lasttime,bx
        add     since,ax
        adc     word ptr since+2,#0
        pop     bx
        pop     ax
        j       timego

setlimit:
        push    ax
        push    dx
        mov     dx,#154
        mul     dx
        mov     limit,ax
        mov     limit+2,dx
        pop     dx
        pop     ax
        br      tstart

over:
        call    elapsed
        cmp     word ptr stuck,#1000        ; a counter that does not count must not stop the program
        cmc
        jb      over10
        push    ax
        mov     ax,limit+2          ; CF = 1 if limit < since
        cmp     ax,since+2
        jne     over9
        mov     ax,limit
        cmp     ax,since
over9:
        pop     ax
over10:
        ret

waitms:
        call    setlimit
waitms1:
        call    over
        jnb     waitms1
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Interrupts
; setvec: interrupt AL gets the routine BX. Changes AX, DI. vecrestore: all vectors as before the start
; allvec: all vectors lead to int_bad. picsingle, piccasc: initialise the PIC, everything masked. In the second case the
; ASP gives its own interrupt numbers for level 3. Changes AL. picmask: enable the levels AL (0 = enabled)
; Routines: int_count counts [ints], int_bad counts [badints]. Both send the end of the interrupt
; ---------------------------------------------------------------------------------------------------------------------
setvec:
        push    es
        xor     ah,ah
        shl     ax,#1
        shl     ax,#1
        mov     di,ax
        xor     ax,ax
        mov     es,ax
        cld
        mov     ax,bx
        stosw
        mov     ax,cs
        stosw
        pop     es
        ret

allvec:
        push    es
        push    di
        push    cx
        xor     di,di
        mov     es,di
        mov     cx,#256
allvec1:
        mov     ax,#int_bad
        stosw
        mov     ax,cs
        stosw
        loop    allvec1
        pop     cx
        pop     di
        pop     es
        ret

vecrestore:
        push    es
        push    si
        push    di
        push    cx
        xor     di,di
        mov     es,di
        mov     si,#vectors
        mov     cx,#0x200
        cld
        rep
        movsw
        pop     cx
        pop     di
        pop     si
        pop     es
        ret

picsingle:
        cli
        mov     al,#0x17            ; ICW1: single, edge triggered, ICW4 follows
        out     #PIC0,al
        call    pause
        mov     al,#0x20            ; ICW2: interrupts from 20H on
        out     #PIC1,al
        call    pause
piclast:
        mov     al,#0x1d            ; ICW4: 8086, buffered master, end of interrupt by command
        out     #PIC1,al
        call    pause
        mov     al,#0xff
        out     #PIC1,al
        ret

piccasc:
        cli
        mov     al,#0x11
        out     #PIC0,al
        call    pause
        mov     al,#0x20
        out     #PIC1,al
        call    pause
        mov     al,#8               ; ICW3: level 3 is a source with its own numbers
        out     #PIC1,al
        call    pause
        j       piclast

picmask:
        mov     word ptr ints,#0
        mov     word ptr badints,#0
        out     #PIC1,al
        ret

int_count:
        push    ax
        seg     cs
        inc     word ptr ints
int_eoi:
        mov     al,#0x20
        out     #PIC0,al
        pop     ax
        iret

int_bad:
        push    ax
        seg     cs
        inc     word ptr badints
        j       int_eoi

waitint:                            ; wait for the first interrupt, at most AX ms. CF = 1: it did not come
        call    setlimit
        sti
waitint1:
        cmp     word ptr ints,#0    ; CF = 0
        jne     waitint9
        call    over
        jnb     waitint1
waitint9:
        cli
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Keyboard
; getkey: AL = key as a capital letter. CF = 1: none. waitkey: wait for a key. ask: print the question AX, AL = 1 for "Y"
; getline: read a line to [input], its end is 0
; nextchar: AL = next character at SI that is no blank. CF = 1: end of the line. nexthex: AL = next number
; ---------------------------------------------------------------------------------------------------------------------
getkey:
        call    getpending
        jnb     getkey11
        in      al,#USARTS
        test    al,#0x38            ; errors stop nothing, but they have to be cleared
        je      getkey1
        mov     al,#0x17
        out     #USARTS,al
        call    pause
        in      al,#USARTS
getkey1:
        shr     al,#1               ; receiver ready?
        shr     al,#1
        cmc
        jb      getkey9
        in      al,#USARTD
getkey11:
        and     al,#0x7f
        cmp     al,#0x61
        jb      getkey2
        cmp     al,#0x7b
        jnb     getkey2
        and     al,#0x5f
getkey2:
        clc
getkey9:
        ret

getpending:                         ; AL = key that putc has saved. CF = 1: none
        cmp     byte ptr ispending,#1
        jb      getpend9
        mov     byte ptr ispending,#0       ; CF = 0
        mov     al,pending
getpend9:
        ret

waitkey:
        call    getkey
        jb      waitkey
        ret

ask:
        call    puts
        call    waitkey
        cmp     al,#0x59            ; Y
        mov     al,#0x4e            ; print the answer: N or Y
        mov     ah,#0
        jne     ask1
        mov     al,#0x59
        inc     ah
ask1:
        call    putc
        mov     al,ah
        ret

getline:
        mov     di,#input
getline1:
        call    waitkey
        cmp     al,#13
        je      getline9
        cmp     al,#8
        je      getline3
        cmp     al,#0x7f
        je      getline3
        cmp     al,#0x20
        jb      getline1
        cmp     di,#input+60
        jnb     getline1
        stosb
        call    putc
        j       getline1
getline3:
        cmp     di,#input
        je      getline1
        dec     di
        mov     al,#8
        call    putc
        mov     al,#0x20
        call    putc
        mov     al,#8
        call    putc
        sub     byte ptr col,#4
        j       getline1
getline9:
        mov     byte ptr [di],#0
        ret

nextchar:
        lodsb
        cmp     al,#0x20
        je      nextchar
        cmp     al,#0x2c            ; comma
        je      nextchar
        or      al,al
        jne     nextchar9           ; CF = 0
        dec     si
        stc
nextchar9:
        ret

nexthex:                            ; up to two hexadecimal digits. Other characters count as FF, which is no test
        call    nextchar
        jb      nexthex9
        call    hexdigit
        jb      nexthex8
        mov     ah,al
        lodsb
        call    hexdigit
        jb      nexthex5
        push    cx
        mov     cl,#4
        shl     ah,cl
        pop     cx
        or      al,ah
        ret                         ; CF = 0
nexthex5:
        dec     si                  ; only one digit
        mov     al,ah
        clc
        ret
nexthex8:
        mov     al,#0xff
        clc
nexthex9:
        ret

hexdigit:                           ; AL = value of the digit AL. CF = 1: none
        sub     al,#0x30
        jb      hexdigit9
        cmp     al,#10
        cmc
        jnb     hexdigit9
        sub     al,#7
        cmp     al,#10
        jb      hexdigit9
        cmp     al,#16
        cmc
hexdigit9:
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Arithmetic with 32 bits
; div32: DX:AX = DX:AX / BX, remainder in CX. divround: the same, rounded. mul32: DX:AX = DX:AX * BX, changes CX
; ---------------------------------------------------------------------------------------------------------------------
divround:
        mov     cx,bx
        shr     cx,#1
        add     ax,cx
        adc     dx,#0
div32:
        mov     cx,ax
        mov     ax,dx
        xor     dx,dx
        div     bx
        xchg    ax,cx
        div     bx
        xchg    cx,dx
        ret

mul32:
        mov     cx,dx
        mul     bx
        xchg    ax,cx
        push    dx
        mul     bx
        pop     dx
        add     dx,ax
        mov     ax,cx
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Output, can be used with both clocks. putc and tab keep all registers, puts all except for AX, the others also SI, DI, BP
; ---------------------------------------------------------------------------------------------------------------------
putprint:                           ; print AL if it is a printable character
        cmp     al,#0x20
        jb      putc9
        cmp     al,#0x7f
        jnb     putc9
putc:
        call    putkey
        inc     byte ptr col
        push    ax
        cmp     byte ptr isfast,#0
        jne     putc1
        call    #CO_SEG:#CO_OFF     ; takes the character from the stack, keeps all registers
        push    ax                  ; the ROM V1.1 sets PC7: no NMI, please
        mov     al,#0x0e
        out     #PPICTL,al
        pop     ax
        ret
putc1:
        call    slow
        call    #CO_SEG:#CO_OFF
        br      go
putkey:                             ; the output routine of the ROM would take a pressed key and forget it
        push    ax
        in      al,#USARTS
        test    al,#2
        je      putkey9
        in      al,#USARTD
        mov     pending,al
        mov     byte ptr ispending,#1
putkey9:
        pop     ax
        ret
putc9:
        ret

remark:                             ; before another remark: new line if errors have been printed. Keeps all registers
        cmp     word ptr errs,#0
        jne     newlrem
        ret

newlrem:                            ; new line, then the column for remarks
        call    newline
        push    ax
        mov     al,#COLREM
        call    tab
        pop     ax
        ret

remark4:                            ; the same for tests with their own lines
        cmp     word ptr errs,#0
        jne     newline4
        ret
newline4:                           ; new line, column 4. Keeps all registers
        call    newline
        push    ax
        mov     al,#4
        call    tab
        pop     ax
        ret

newline:
        push    ax
        mov     al,#13
        call    putc
        mov     al,#10
        call    putc
        mov     byte ptr col,#0
        pop     ax
        ret

puts:                               ; print the text AX, its end is 0. 10 = new line
        push    si
        mov     si,ax
puts1:
        lodsb
        or      al,al
        je      puts9
        cmp     al,#10
        je      puts2
        call    putc
        j       puts1
puts2:
        call    newline
        j       puts1
puts9:
        pop     si
        ret

tab:                                ; print blanks up to column AL
        push    ax
        mov     ah,al
        mov     al,#0x20
tab1:
        cmp     col,ah
        jnb     tab9
        call    putc
        j       tab1
tab9:
        pop     ax
        ret

prword:                             ; print AX, CX as for prnum
        xor     dx,dx

prnum:                              ; print DX:AX. CH = width, filled with blanks. CL = digits behind the point
        push    si
        push    di
        push    bx
        mov     width,ch
        mov     digits,cl
        mov     di,#numend
        mov     bx,#10
prnum1:
        call    div32
        add     cl,#0x30
        dec     di
        mov     [di],cl
        dec     byte ptr width
        dec     byte ptr digits
        jne     prnum2
        dec     di
        mov     byte ptr [di],#0x2e
        dec     byte ptr width
        j       prnum1              ; a digit has to stand before the point
prnum2:
        jns     prnum1              ; the point comes later
        mov     cx,ax
        or      cx,dx
        jne     prnum1
        j       prnum4
prnum3:
        mov     al,#0x20
        call    putc
        dec     byte ptr width
prnum4:
        cmp     byte ptr width,#0
        jg      prnum3
prnum5:
        mov     al,[di]
        call    putc
        inc     di
        cmp     di,#numend
        jne     prnum5
        pop     bx
        pop     di
        pop     si
        ret

prbyte:                             ; print AL as 2 hexadecimal digits
        push    cx
        push    ax
        mov     ah,al
        mov     cx,#2
        j       prhex1

prhex:                              ; print AX as 4 hexadecimal digits
        push    cx
        push    ax
        mov     cx,#4
prhex1:
        push    cx
        mov     cl,#4
        rol     ax,cl
        push    ax
        and     al,#15
        add     al,#0x30
        cmp     al,#0x3a
        jb      prhex2
        add     al,#7
prhex2:
        call    putc
        pop     ax
        pop     cx
        loop    prhex1
        pop     ax
        pop     cx
        ret

prms:                               ; print DX:AX (in 1/1.2288 us) as ms with 1 digit behind the point: T / 122.88
        mov     bx,#25
        call    mul32
        mov     bx,#3072
        call    divround
        mov     cx,#0x0101
        call    prnum
        mov     ax,#txt_ms
        br      puts
