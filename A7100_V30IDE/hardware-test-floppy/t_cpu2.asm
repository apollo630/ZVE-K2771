; ---------------------------------------------------------------------------------------------------------------------
; Test 09, second part: every instruction in all its forms. The instructions are written into the program. The CPU has
; fetched up to 6 bytes in advance, so there is a jump, CALL or RET between writing and execution
; Not tested here: IN, OUT (the chips), INT, INTO, IRET, divide error (0C), HLT, WAIT, LOCK, ESC (16)
; ---------------------------------------------------------------------------------------------------------------------
cpu_forms:
        call    cpu_table2
        call    cpu_regforms
        call    cpu_addresses
        call    cpu_control
        call    cpu_stack
        br      cpu_strings2

cpu_table2:                         ; the table cputab2
        mov     si,#cputab2
cputwo1:
        push    si
        push    ds
        pop     es
        cld
        mov     di,#cputwocode
        movsw
        movsw
        movsw
        mov     ax,2[si]
        mov     cpucell,ax
        mov     dx,4[si]
        mov     ax,6[si]
        or      ax,#0xf002
        push    ax
        mov     ax,[si]
        mov     bx,#0x3a96
        mov     cx,#3
        mov     si,#cpucell
        jmp     cputwo2
cputwo2:
        popf
cputwocode:
        .byte   0x90,0x90,0x90,0x90,0x90,0x90
        pushf
        cli
        cld
        pop     cx
        pop     si
        mov     di,si
        mov     bx,6+8[si]
        cmp     ax,bx
        jne     cputwo8
        mov     ax,cpucell
        mov     bx,6+10[si]
        cmp     ax,bx
        jne     cputwo8
        mov     ax,dx
        mov     bx,6+12[si]
        cmp     ax,bx
        jne     cputwo8
        mov     ax,cx
        mov     bx,6+14[si]
        and     ax,6+16[si]
        cmp     ax,bx
        jne     cputwo7
cputwo3:
        add     si,#24
        cmp     si,#cputab29
        jb      cputwo1
        ret
cputwo7:
        mov     cx,ax
        mov     ax,#txt_eflags
        jmp     cputwo9
cputwo8:
        mov     cx,ax
        mov     ax,#txt_ecpu
cputwo9:
        call    cpufail
        j       cputwo3

cpufail:                            ; error: AX = text, BX = expected, CX = read value, SI = the bytes of the instruction
        push    cx
        mov     cx,#4
        call    cpufailop
        pop     cx
        jb      cpufail1
        ret
cpufail1:
        push    ax                  ; fail21 ends with these registers
        push    bx
        push    cx
        br      fail21

cpufailop:                          ; error: AX = text, SI = the bytes of the instruction, CX = number. CF = 1: printed
        call    errhead
        jnb     cpufail9
        push    cx
        push    si
        call    puts
        mov     ax,#txt_opcode
        call    puts
        pop     si
        pop     cx
cpufail2:
        mov     al,#0x20
        call    putc
        lodsb
        call    prbyte
        loop    cpufail2
        stc
cpufail9:
        ret

; Instructions with registers. The registers are loaded from [regsin] in the order of their numbers, the instruction is
; done, and they are stored to [regsout]. The expected contents are in [regsexp]. SP keeps its value
; ---------------------------------------------------------------------------------------------------------------------
cpu_regforms:
        mov     bl,#0xc0            ; MOV and XCHG between two registers, all combinations
regform1:
        mov     al,#0x89
        call    regform2
        mov     al,#0x8b
        call    regform2
        mov     al,#0x87
        call    regform2
        mov     al,#0x88
        call    regform3
        mov     al,#0x8a
        call    regform3
        mov     al,#0x86
        call    regform3
        inc     bl
        jne     regform1
        br      regform5

regform2:                           ; words: not with SP
        mov     ah,bl
        and     ah,#7
        cmp     ah,#4
        je      regform29
        mov     ah,bl
        and     ah,#0x38
        cmp     ah,#0x20
        je      regform29
regform3:                           ; instruction AL, second byte BL
        push    bx
        mov     regcode,al
        mov     regcode+1,bl
        mov     word ptr regcode+2,#0x9090
        call    regsprep
        mov     al,regcode          ; exchange the two registers in [regsexp] ...
        test    al,#1
        jne     regform31
        mov     bh,bl               ; byte registers: AL CL DL BL AH CH DH BH
        call    regbyte
        mov     si,di
        mov     bl,bh
        mov     cl,#3
        shr     bl,cl
        call    regbyte
        mov     al,[si]
        mov     ah,[di]
        cmp     byte ptr regcode,#0x88      ; ... or copy
        je      regform33
        mov     [di],al
        cmp     byte ptr regcode,#0x8a
        je      regform32
regform33:
        mov     [si],ah
        j       regform32
regform31:
        mov     bh,bl
        call    regword
        mov     si,di
        mov     bl,bh
        mov     cl,#3
        shr     bl,cl
        call    regword
        mov     ax,[si]
        mov     dx,[di]
        cmp     byte ptr regcode,#0x89
        je      regform34
        mov     [di],ax
        cmp     byte ptr regcode,#0x8b
        je      regform32
regform34:
        mov     [si],dx
regform32:
        call    regsrun
        pop     bx
regform29:
        ret

regbyte:                            ; DI = place of the byte register BL in [regsexp]
        push    bx
        and     bx,#7
        mov     di,bx
        and     di,#3
        shl     di,#1
        test    bl,#4
        je      regbyte1
        inc     di
regbyte1:
        add     di,#regsexp
        pop     bx
        ret

regword:                            ; the same for a word register
        push    bx
        and     bx,#7
        shl     bx,#1
        lea     di,regsexp[bx]
        pop     bx
        ret

regform5:                           ; 40-4F INC, DEC; 90-97 XCHG AX; 50-5F PUSH and POP
        mov     bl,#0
regform6:
        cmp     bl,#4
        je      regform9
        mov     word ptr regcode+1,#0x9090
        mov     byte ptr regcode+3,#0x90
        mov     al,#0x40
        or      al,bl
        mov     regcode,al
        call    regsprep
        call    regword
        inc     word ptr [di]
        call    regsrun
        mov     al,#0x48
        or      al,bl
        mov     regcode,al
        call    regsprep
        call    regword
        sub     word ptr [di],#1
        call    regsrun
        mov     al,#0x90
        or      al,bl
        mov     regcode,al
        call    regsprep
        call    regword
        mov     ax,[di]
        mov     dx,regsexp
        mov     [di],dx
        mov     regsexp,ax
        call    regsrun
        mov     bh,#0
regform7:
        cmp     bh,#4
        je      regform8
        mov     al,#0x50            ; PUSH the register BL, POP the register BH
        or      al,bl
        mov     regcode,al
        mov     al,#0x58
        or      al,bh
        mov     regcode+1,al
        call    regsprep
        call    regword
        mov     ax,[di]
        xchg    bl,bh
        call    regword
        xchg    bl,bh
        mov     [di],ax
        call    regsrun
regform8:
        inc     bh
        cmp     bh,#8
        jb      regform7
regform9:
        inc     bl
        cmp     bl,#8
        blo     regform6

        mov     bl,#0               ; B0-BF: MOV of a constant
        mov     word ptr regcode+1,#0x5ac3
        mov     byte ptr regcode+3,#0x90
regform10:
        cmp     bl,#4
        je      regform11
        mov     al,#0xb8
        or      al,bl
        mov     regcode,al
        call    regsprep
        call    regword
        mov     word ptr [di],#0x5ac3
        call    regsrun
regform11:
        inc     bl
        cmp     bl,#8
        jb      regform10
        mov     bl,#0
        mov     word ptr regcode+2,#0x9090
regform12:
        mov     al,#0xb0
        or      al,bl
        mov     regcode,al
        call    regsprep
        call    regbyte
        mov     byte ptr [di],#0xc3
        call    regsrun
        inc     bl
        cmp     bl,#8
        jb      regform12
        ret

regsprep:                           ; new contents for [regsin] and [regsexp]
        push    bx
        push    cx
        push    ds
        pop     es
        cld
        mov     ax,regseed
        mov     di,#regsin
        mov     cx,#8
regsprep1:
        mov     bx,ax               ; other numbers every time, all bytes different
        add     ax,#0x3b1d
        stosw
        loop    regsprep1
        add     word ptr regseed,#0x0305
        mov     cx,#8
        mov     si,#regsin
        rep
        movsw
        pop     cx
        pop     bx
        ret

regsrun:                            ; run [regcode], compare [regsout] and [regsexp]
        push    bx
        mov     regsp,sp
        mov     ax,regsin
        mov     cx,regsin+2
        mov     dx,regsin+4
        mov     bx,regsin+6
        mov     bp,regsin+10
        mov     si,regsin+12
        mov     di,regsin+14
        jmp     regcode
regcode:
        .byte   0x90,0x90,0x90,0x90
        mov     regsout,ax
        mov     regsout+2,cx
        mov     regsout+4,dx
        mov     regsout+6,bx
        mov     regsout+10,bp
        mov     regsout+12,si
        mov     regsout+14,di
        mov     ax,regsin+8
        mov     regsout+8,ax
        mov     sp,regsp
        push    ds
        pop     es
        cld
        mov     si,#regsexp
        mov     di,#regsout
        mov     cx,#8
        repe
        cmpsw
        je      regsrun9
        mov     bx,-2[si]
        mov     cx,-2[di]
        mov     si,#regcode
        mov     ax,#txt_eregs
        call    cpufail
regsrun9:
        pop     bx
        ret

; ---------------------------------------------------------------------------------------------------------------------
; All 24 ways to address the memory, without and with a segment prefix. LEA must give the calculated address, MOV the word
; there. DS is one paragraph and ES two paragraphs above SS and CS
; ---------------------------------------------------------------------------------------------------------------------
ADDRDISP    =   0x0357              ; constant of two bytes, and the one of one byte
ADDRDISP1   =   -0x23
ADDRBX      =   0x0132              ; contents of the registers. SI: cpubuf, DI: cpubuf+8
ADDRBP      =   0x0254

cpu_addresses:
        mov     byte ptr addrmode,#0        ; second byte of the instruction
cpuaddr1:
        mov     bl,addrmode         ; calculate the address: [addrwant]
        mov     al,bl
        and     bx,#7
        shl     bx,#1
        mov     dx,addrsum[bx]
        and     al,#0xc0
        jne     cpuaddr2
        cmp     bl,#12
        jne     cpuaddr4
        mov     dx,#ADDRDISP
        j       cpuaddr4
cpuaddr2:
        js      cpuaddr3
        add     dx,#ADDRDISP1
        j       cpuaddr4
cpuaddr3:
        add     dx,#ADDRDISP
cpuaddr4:
        mov     addrwant,dx
        mov     ax,#0x8d90          ; LEA AX,...
        call    addrrun
        mov     bx,addrwant
        cmp     ax,bx
        je      cpuaddr5
        call    addrfail
cpuaddr5:
        mov     si,#prefixes
cpuaddr6:
        push    si
        mov     al,[si]
        mov     dx,cs               ; expected segment
        cmp     al,#0x26
        jne     cpuaddr7
        inc     dx
        inc     dx
cpuaddr7:
        cmp     al,#0x3e
        je      cpuaddr8
        cmp     al,#0x90
        jne     cpuaddr9
        mov     ah,addrmode         ; no prefix: SS with BP, otherwise DS
        cmp     ah,#6
        je      cpuaddr8
        and     ah,#7
        cmp     ah,#6
        je      cpuaddr9
        cmp     ah,#2
        je      cpuaddr9
        cmp     ah,#3
        je      cpuaddr9
cpuaddr8:
        inc     dx
cpuaddr9:
        mov     ah,#0x8b            ; MOV AX,...
        push    dx
        call    addrrun
        pop     es
        mov     bx,addrwant
        seg     es
        mov     bx,[bx]
        push    ds
        pop     es
        cmp     ax,bx
        je      cpuaddr10
        call    addrfail
cpuaddr10:
        pop     si
        inc     si
        cmp     si,#prefixes+5
        jb      cpuaddr6
        mov     al,addrmode         ; the next one: 00 to 07, 40 to 47, 80 to 87
        inc     ax
        test    al,#8
        je      cpuaddr11
        add     al,#0x38
cpuaddr11:
        mov     addrmode,al
        cmp     al,#0xc0
        jnb     cpuaddr12
        br      cpuaddr1
cpuaddr12:
        ret

addrfail:                           ; AX = read, BX = expected
        mov     cx,ax
        mov     si,#addrcode
        mov     ax,#txt_emode
        br      cpufail

addrrun:                            ; run the prefix AL, the instruction AH with [addrmode]. AX = result
        mov     addrcode,ax
        mov     al,addrmode
        mov     addrcode+2,al
        mov     word ptr addrcode+3,#0x9090
        cmp     al,#6
        je      addrrun2
        and     al,#0xc0
        je      addrrun3
        js      addrrun2
        mov     byte ptr addrcode+3,#ADDRDISP1
        j       addrrun3
addrrun2:
        mov     word ptr addrcode+3,#ADDRDISP
addrrun3:
        mov     bx,#ADDRBX
        mov     bp,#ADDRBP
        mov     si,#cpubuf
        mov     di,#cpubuf+8
        mov     ax,cs
        inc     ax
        mov     ds,ax
        inc     ax
        mov     es,ax
        jmp     addrcode
addrcode:
        .byte   0x90,0x90,0x90,0x90,0x90
        push    cs
        pop     ds
        push    cs
        pop     es
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Jumps, calls and returns, near and far, through registers and the memory. AX counts the steps
; ---------------------------------------------------------------------------------------------------------------------
cpu_control:
        mov     regsp,sp
        xor     ax,ax
        jmp     control2            ; forwards, backwards
control1:
        inc     ax
        mov     bx,#control3
        jmp     bx
        mov     al,#0x80
control2:
        inc     ax
        jmp     control1
control3:
        inc     ax
        mov     word ptr cpubuf+2,#control4
        mov     cpubuf+4,cs
        mov     bx,#cpubuf
        jmp     2[bx]
        mov     al,#0x80
control4:
        inc     ax
        mov     word ptr cpubuf+2,#control5
        jmpf    [cpubuf+2]
        mov     al,#0x80
control5:
        inc     ax                  ; 5
        mov     word ptr controlfar+1,#control6     ; EA: far jump with the address in the instruction
        mov     controlfar+3,cs
        jmp     controlfar
controlfar:
        .byte   0xea
        .word   0,0
        mov     al,#0x80
control6:
        inc     ax
        mov     bx,#controlsub
        call    bx
        mov     cpubuf+2,bx
        call    [cpubuf+2]          ; 8
        push    ax                  ; two words for RET 4
        push    ax
        call    controlret
        push    ax
        mov     word ptr controlcall+1,#controlretf ; 9A: far call
        mov     controlcall+3,cs
        jmp     controlcall
controlcall:
        .byte   0x9a
        .word   0,0
        mov     cpubuf+4,cs         ; 10
        mov     word ptr cpubuf+2,#controlretf
        push    ax
        callf   [cpubuf+2]          ; 11
        mov     bx,#11
        cmp     ax,bx
        jne     control9
        mov     cx,sp
        mov     bx,regsp
        cmp     cx,bx
        jne     control8
        ret
control9:
        mov     cx,ax
control8:
        mov     sp,regsp
        mov     ax,#txt_econtrol
        br      fail2

controlsub:
        inc     ax
        ret
controlret:
        inc     ax
        .byte   0xc2,4,0            ; RET 4
controlretf:
        inc     ax
        .byte   0xca,2,0            ; RETF 2

; ---------------------------------------------------------------------------------------------------------------------
; Stack: PUSH and POP with the memory and the segment registers, the flags
; ---------------------------------------------------------------------------------------------------------------------
cpu_stack:
        mov     regsp,sp
        mov     word ptr cpubuf,#0x1234
        mov     bx,#cpubuf
        push    [bx]
        mov     cx,sp
        add     cx,#2
        pop     2[bx]
        mov     ax,#txt_estack
        cmp     cx,regsp
        jne     stack9
        mov     bx,#0x1234
        mov     cx,cpubuf+2
        cmp     bx,cx
        jne     stack9
        cmp     sp,regsp
        jne     stack9
        mov     ax,#0xa5c3
        mov     dx,ds
        mov     ds,ax               ; from DS to ES, from ES to a register
        push    ds
        pop     es
        push    es
        mov     ds,dx
        pop     cx
        mov     bx,ax
        push    cs
        pop     es
        mov     ax,#txt_estack
        cmp     bx,cx
        jne     stack9
        push    ss
        pop     cx
        mov     bx,cs
        cmp     bx,cx
        jne     stack9
        push    ss                  ; no interrupt comes after POP SS, the value is the old one
        pop     ss
        mov     dx,#1               ; every flag except T and I: only this one, all others
stack1:
        test    dx,#0x0cd5
        je      stack3
        mov     bx,dx
        call    stackflags
        mov     bx,dx
        xor     bx,#0x0cd5
        call    stackflags
stack3:
        shl     dx,#1
        cmp     dx,#0x1000
        jne     stack1
        ret
stackflags:
        mov     ax,bx
        or      ax,#0xf002
        push    ax
        popf
        pushf
        cld
        pop     cx
        and     cx,#0x0cd5
        cmp     bx,cx
        jne     stack8
        ret
stack8:
        mov     ax,#txt_eflags
        br      fail2
stack9:
        mov     sp,regsp
        br      fail2

; ---------------------------------------------------------------------------------------------------------------------
; String instructions: five elements with REP, bytes and words, in both directions. SI and DI, CX, the copied data, the
; elements beside it, and the place where CMPS and SCAS stop
; ---------------------------------------------------------------------------------------------------------------------
cpu_strings2:
        mov     bp,#strtab          ; instruction, 1 = it writes, 2 = it compares
string1:
        mov     dh,#0               ; 0 up, 1 down
string2:
        mov     dl,#0               ; element where the comparison ends: 5 (all are equal), 2
string3:
        call    stringrun
        inc     dl
        test    byte ptr 1[bp],#2
        je      string4
        cmp     dl,#2
        jb      string3
string4:
        inc     dh
        cmp     dh,#2
        jb      string2
        add     bp,#2
        cmp     bp,#strtab9
        jb      string1
        ret

stringrun:
        push    ds
        pop     es
        cld
        mov     di,#STRSRC          ; source: 41, 42 ...; destination: the same for CMPS, one value for SCAS, otherwise 0
        mov     al,#0x41
string5:
        stosb
        inc     ax
        cmp     di,#STRSRC+32
        jb      string5
        xor     ax,ax
        mov     bl,[bp]
        and     bl,#0xfe
        cmp     bl,#0xae
        jne     string6
        mov     ax,#0x5a5a
string6:
        mov     cx,#16
        rep
        stosw
        cmp     bl,#0xa6
        jne     string7
        mov     si,#STRSRC
        mov     di,#STRDST
        mov     cx,#16
        rep
        movsw
string7:
        mov     ax,[bp]             ; CX = length of an element, negative for down
        and     ax,#1
        inc     ax
        mov     cx,ax
        or      dh,dh
        je      string8
        neg     cx
string8:
        mov     stringstep,cx
        mov     si,#STRSRC+16
        mov     di,#STRDST+16
        or      dl,dl
        je      string9
        push    di                  ; the element 2 is different
        add     di,cx
        add     di,cx
        not     byte ptr [di]
        pop     di
string9:
        mov     al,[bp]
        mov     stringcode+1,al
        mov     cx,#5
        mov     ax,#0x5a5a
        cld
        or      dh,dh
        je      string10
        std
string10:
        cmp     ax,ax               ; ZF = 1
        jmp     stringcode
stringcode:
        .byte   0xf3,0x90
        pushf
        cld
        push    cx
        push    ax
        mov     ax,#5               ; expected number of elements
        or      dl,dl
        je      string11
        mov     ax,#3
string11:
        mov     cx,ax
        mov     bx,#STRSRC+16
        push    cx
string12:
        add     bx,stringstep
        loop    string12
        pop     cx
        mov     al,[bp]             ; not STOS, SCAS: SI has moved
        and     al,#0xfe
        cmp     al,#0xaa
        je      string13
        cmp     al,#0xae
        je      string13
        cmp     si,bx
        jne     string19
string13:
        cmp     al,#0xac            ; not LODS: DI has moved
        je      string14
        add     bx,#32
        cmp     di,bx
        jne     string19
string14:
        pop     ax                  ; last loaded element
        mov     cpucell,ax
        pop     bx
        add     bx,cx               ; CX: 5 minus the number of elements
        cmp     bx,#5
        jne     string18
        pop     bx                  ; ZF
        mov     al,[bp]
        test    byte ptr 1[bp],#2
        je      string15
        mov     bh,dl
        xor     bh,#1
        mov     cl,#6
        shr     bl,cl
        and     bl,#1
        cmp     bl,bh
        jne     string17
        ret
string15:
        test    byte ptr 1[bp],#1
        jne     string16
        mov     bx,si               ; LODS
        sub     bx,stringstep
        mov     bx,[bx]
        test    al,#1
        jne     string20
        mov     bh,#0x5a            ; AH stays with bytes
string20:
        cmp     bx,cpucell
        jne     string17
        ret
string16:                           ; MOVS, STOS: check the 32 bytes of the destination
        mov     di,#STRDST
string21:
        mov     bx,di               ; number of the element = (DI - start) / step, start is byte 16
        sub     bx,#STRDST+16
        mov     cl,al
        and     cl,#1
        sar     bx,cl
        or      dh,dh
        je      string22
        neg     bx
string22:
        mov     ah,#0               ; expected: 0 if it is outside of 0 to 4
        cmp     bx,#5
        jnb     string23
        mov     ah,#0x5a
        cmp     al,#0xaa
        jnb     string23
        mov     ah,-32[di]
string23:
        cmp     ah,[di]
        jne     string17
        inc     di
        cmp     di,#STRDST+32
        jb      string21
        ret
string19:
        pop     ax
        pop     bx
string18:
        pop     bx
string17:
        mov     ax,#txt_estring
        push    dx
        mov     si,#stringcode
        mov     cx,#2
        call    cpufailop
        pop     dx
        ret

strtab: .byte   0xa4,1, 0xa5,1, 0xaa,1, 0xab,1, 0xac,0, 0xad,0, 0xa6,2, 0xa7,2, 0xae,2, 0xaf,2
strtab9:
prefixes:                           ; none, ES, CS, SS, DS
        .byte   0x90,0x26,0x2e,0x36,0x3e
        .even
addrsum:                            ; sum of the registers for BX+SI, BX+DI, BP+SI, BP+DI, SI, DI, BP, BX
        .word   cpubuf+ADDRBX,cpubuf+8+ADDRBX,cpubuf+ADDRBP,cpubuf+8+ADDRBP,cpubuf,cpubuf+8,ADDRBP,ADDRBX
regseed: .word  0x1b27
addrwant: .word 0
cpucell: .word  0
stringstep: .word 0
regsin: .word   0,0,0,0,0,0,0,0
regsexp: .word  0,0,0,0,0,0,0,0
regsout: .word  0,0,0,0,0,0,0,0
addrmode: .byte 0

include cputab2.asm
