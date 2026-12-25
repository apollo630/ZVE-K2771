; ---------------------------------------------------------------------------------------------------------------------
; Tests of the CPU
; ---------------------------------------------------------------------------------------------------------------------

; 09: instructions. The table "cputab" gives operands and results of arithmetic and logic instructions, the rest is
; programmed. Every error is reported with the address of the instruction in this program
t_cpu:
        call    go
        mov     dx,#20              ; repeat it, some faults are rare
cpu1:
        push    dx
        call    cpu_table
        call    cpu_regs
        call    cpu_jumps
        call    cpu_strings
        call    cpu_modes
        call    cpu_forms
        pop     dx
        dec     dx
        jne     cpu1
        ret

cpu_table:
        mov     si,#cputab
cputable1:
        push    si
        mov     ax,2[si]            ; flags
        or      ax,#0xf002
        push    ax
        mov     ax,4[si]
        mov     bx,6[si]
        mov     cl,#4
        mov     dx,#1
        popf
        call    [si]                ; an MOV, CALL or RET does not change the flags
        pushf
        cli
        cld
        pop     cx
        pop     si
        mov     dx,10[si]
        cmp     ax,8[si]
        jne     cputable3
        and     cx,12[si]
        and     dx,12[si]
        cmp     cx,dx
        jne     cputable4
cputable2:
        add     si,#14
        cmp     si,#cputab9
        jb      cputable1
        ret
cputable3:
        mov     cx,ax
        mov     bx,8[si]
        mov     ax,#txt_ecpu
cputable31:
        mov     di,[si]             ; address of the instruction
        push    cs
        pop     es
        call    faila
        j       cputable2
cputable4:
        mov     bx,dx
        mov     ax,#txt_eflags
        j       cputable31

c_add:
        add     ax,bx
        ret
c_adc:
        adc     ax,bx
        ret
c_sub:
        sub     ax,bx
        ret
c_sbb:
        sbb     ax,bx
        ret
c_cmp:
        cmp     ax,bx
        ret
c_addb:
        add     al,bl
        ret
c_inc:
        inc     ax
        ret
c_dec:
        dec     ax
        ret
c_and:
        and     ax,bx
        ret
c_or:
        or      ax,bx
        ret
c_xor:
        xor     ax,bx
        ret
c_test:
        test    ax,bx
        ret
c_not:
        not     ax
        ret
c_neg:
        neg     ax
        ret
c_shl:
        shl     ax,#1
        ret
c_shr:
        shr     ax,#1
        ret
c_sar:
        sar     ax,#1
        ret
c_rol:
        rol     ax,#1
        ret
c_ror:
        ror     ax,#1
        ret
c_rcl:
        rcl     ax,#1
        ret
c_rcr:
        rcr     ax,#1
        ret
c_shlcl:
        shl     ax,cl
        ret
c_sarcl:
        sar     ax,cl
        ret
c_rorcl:
        ror     ax,cl
        ret
c_rclcl:
        rcl     ax,cl
        ret
c_mul:
        mul     bx
        ret
c_mulh:
        mul     bx
        mov     ax,dx
        ret
c_mulb:
        mul     bl
        ret
c_imul:
        imul    bx
        ret
c_imulh:
        imul    bx
        mov     ax,dx
        ret
c_div:
        div     bx
        ret
c_divr:
        div     bx
        mov     ax,dx
        ret
c_idiv:
        cwd
        idiv    bx
        ret
c_idivr:
        cwd
        idiv    bx
        mov     ax,dx
        ret
c_cbw:
        cbw
        ret
c_cwd:
        cwd
        mov     ax,dx
        ret
c_daa:
        daa
        ret
c_das:
        das
        ret
c_aaa:
        aaa
        ret
c_aas:
        aas
        ret
c_aam:
        aam
        ret
c_aad:
        aad
        ret
c_xchg:
        xchg    ax,bx
        ret
c_xlat:
        mov     bx,#xlattab
        xlat
        ret
c_lea:
        lea     ax,0x234[bx]
        ret
c_lahf:
        lahf
        ret
c_sahf:
        sahf
        ret
c_cmc:
        cmc
        ret
c_stc:
        stc
        ret
c_push:                             ; the bytes of the word in the memory of the stack
        push    ax
        mov     bp,sp
        mov     al,1[bp]
        mov     ah,[bp]
        pop     bp
        ret

cpu_regs:                           ; walking 1 and 0 through all registers in turn
        mov     bx,#1
        mov     cx,#16
cpuregs1:
        push    cx
        call    cpuregs2
        not     bx
        call    cpuregs2
        not     bx
        shl     bx,#1
        pop     cx
        loop    cpuregs1
        ret
cpuregs2:
        push    bx
        mov     bp,sp
        mov     regsp,bp
        mov     dx,bx
        mov     cx,dx
        mov     di,cx
        mov     si,di
        mov     bp,si
        mov     sp,bp
        mov     ax,sp
        mov     es,ax
        mov     ds,ax
        mov     ax,ds
        mov     dx,es
        mov     cx,cs               ; the stack pointer has to be right again before anything else
        mov     ds,cx
        mov     es,cx
        mov     sp,regsp
        pop     bx
        cmp     ax,bx
        jne     cpuregs3
        cmp     dx,bx
        jne     cpuregs3
        cmp     bp,bx
        jne     cpuregs3
        cmp     si,bx
        jne     cpuregs3
        cmp     di,bx
        jne     cpuregs3
        ret
cpuregs3:
        mov     cx,ax
        mov     ax,#txt_eregs
        br      fail2

cpu_jumps:                          ; every condition with every flag it depends on. Table: opcode, flags with a jump,
        mov     si,#jumptab         ; flags without one
cpujumps1:
        mov     al,[si]
        mov     jumpcode,al         ; the instruction is written into the program
        j       cpujumps2           ; and must not be in the queue already
cpujumps2:
        mov     al,1[si]
        call    cpujump
        mov     bx,#1
        cmp     cx,bx
        jne     cpujumps5
cpujumps3:
        mov     al,2[si]
        call    cpujump
        mov     bx,#0
        cmp     cx,bx
        jne     cpujumps6
cpujumps4:
        add     si,#3
        cmp     si,#jumptab9
        jb      cpujumps1

        xor     bx,bx               ; LOOP, LOOPE, LOOPNE, JCXZ
        mov     cx,#5
cpuloop1:
        inc     bx
        loop    cpuloop1
        cmp     bx,#5
        jne     cpuloop9
        mov     cx,#5
        xor     ax,ax
cpuloop2:
        inc     bx
        cmp     ax,ax
        loope   cpuloop2
        cmp     bx,#10
        jne     cpuloop9
        mov     cx,#5
cpuloop3:
        inc     bx
        cmp     ax,ax
        loopne  cpuloop3
        cmp     bx,#11
        jne     cpuloop9
        cmp     cx,#4
        jne     cpuloop9
        jcxz    cpuloop9
        xor     cx,cx
        jcxz    cpuloop4
        j       cpuloop9
cpuloop4:
        ret
cpuloop9:
        mov     ax,#txt_eloop
        br      error
cpujumps5:
        call    cpujumps7
        j       cpujumps3
cpujumps6:
        call    cpujumps7
        j       cpujumps4
cpujumps7:
        mov     ax,#txt_ejump
        push    cs
        pop     es
        mov     di,[si]             ; opcode instead of the address
        and     di,#0x00ff
        br      faila

cpujump:                            ; AL = flags of the 8080 plus bit 3 = overflow. CX = 1 if it jumps
        mov     ah,al
        and     ax,#0x08d7          ; bit 3 becomes bit 11
        or      ax,#0xf002
        push    ax
        mov     cx,#1
        popf
jumpcode:
        .byte   0x74,2              ; conditional jump over two bytes
        mov     cl,#0
        ret

cpu_strings:
        push    cs
        pop     es
        mov     di,#cpubuf          ; STOSB up, MOVSW up, CMPSB, SCASB, LODSB down
        mov     cx,#20
        mov     al,#0x41
cpustr1:
        stosb
        inc     ax
        loop    cpustr1
        mov     si,#cpubuf
        mov     di,#cpubuf+20
        mov     cx,#10
        rep
        movsw
        mov     si,#cpubuf
        mov     di,#cpubuf+20
        mov     cx,#20
        repe
        cmpsb
        jne     cpustr9
        or      cx,cx
        jne     cpustr9
        inc     byte ptr cpubuf+27
        mov     si,#cpubuf
        mov     di,#cpubuf+20
        mov     cx,#20
        repe
        cmpsb
        je      cpustr9
        cmp     cx,#12
        jne     cpustr9
        mov     al,#0x46
        mov     di,#cpubuf
        mov     cx,#20
        repne
        scasb
        jne     cpustr9
        cmp     di,#cpubuf+6
        jne     cpustr9
        std
        mov     si,#cpubuf+19
        lodsw
        lodsb
        cld
        cmp     si,#cpubuf+16
        jne     cpustr9
        cmp     al,#0x52
        jne     cpustr9
        std                         ; overlapping move, down
        mov     si,#cpubuf+18
        mov     di,#cpubuf+19
        mov     cx,#19
        rep
        movsb
        cld
        cmp     word ptr cpubuf,#0x4141
        jne     cpustr9
        cmp     word ptr cpubuf+18,#0x5352
        jne     cpustr9
        ret
cpustr9:
        cld
        mov     ax,#txt_estring
        br      error

cpu_modes:                          ; addressing modes, far calls, segment prefixes, LDS, LES
        mov     bx,#cpubuf-0x10
        mov     si,#8
        mov     bp,#cpubuf-0x20
        mov     di,#0x18
        mov     word ptr cpubuf,#0x1111
        mov     word ptr cpubuf+2,#0x2222
        mov     word ptr cpubuf+4,#0x3333
        mov     word ptr cpubuf+6,#0x4444
        mov     ax,8[bx+si]
        cmp     ax,#0x1111
        jne     cpumode9
        add     ax,-8+2[bx+di]
        cmp     ax,#0x3333
        jne     cpumode9
        add     ax,0x18+4[bp+si]
        cmp     ax,#0x6666
        jne     cpumode9
        add     ax,8+6[bp+di]
        cmp     ax,#0xaaaa
        jne     cpumode9
        mov     word ptr cpubuf+8,#cpufar
        mov     cpubuf+10,cs
        callf   [cpubuf+8]
        cmp     ax,#0x5555
        jne     cpumode9
        lds     si,[cpubuf+8]
        cmp     si,#cpufar
        jne     cpumode9
        mov     dx,ds
        push    cs
        pop     ds
        mov     cx,cs
        cmp     cx,dx
        jne     cpumode9
        les     di,[cpubuf+8]
        seg     es
        mov     al,[di]
        cmp     al,cpufar
        jne     cpumode9
        ret
cpumode9:
        push    cs
        pop     ds
        mov     ax,#txt_emode
        br      error
cpufar:
        not     ax
        retf

; ---------------------------------------------------------------------------------------------------------------------
; 0C: all 256 software interrupts, INTO, divide error, single step, saved flags
; ---------------------------------------------------------------------------------------------------------------------
t_softint:
        call    go
        push    es                  ; vector n leads to a CALL in the table [inttab], the return address tells the number
        push    cs
        pop     es
        mov     di,#inttab
        mov     cx,#256
softint1:
        mov     al,#0xe8            ; CALL int_soft
        stosb
        mov     ax,#int_soft-2
        sub     ax,di
        stosw
        loop    softint1
        xor     di,di
        mov     es,di
        mov     bx,#inttab
        mov     cx,#256
softint2:
        mov     ax,bx
        stosw
        mov     ax,cs
        stosw
        add     bx,#3
        loop    softint2
        pop     es

        xor     bx,bx               ; INT 0 to INT FF
softint3:
        mov     intcode+1,bl
        j       softint31
softint31:
        mov     word ptr intno,#0xffff
        stc
intcode:
        .byte   0xcd,0
        jnb     softint5            ; the flags have to come back
        cmp     bx,intno
        jne     softint4
        inc     bl
        jne     softint3
        mov     bx,#3               ; the INT 3 with one byte
        mov     word ptr intno,#0xffff
        int     3
        call    softint9
        mov     bx,#4               ; INTO
        mov     word ptr intno,#0xffff
        mov     al,#0x7f
        add     al,#1
        into
        call    softint9
        mov     bx,#0xffff
        mov     word ptr intno,#0xffff
        xor     al,al
        into
        call    softint9
        mov     word ptr intno,#0xffff      ; single step: the trap comes after the instruction that follows POPF
        pushf
        pop     ax
        or      ah,#1
        push    ax
        popf
        nop
        nop
        pushf
        pop     ax                  ; int_soft has cleared the flag
        mov     bx,#1
        call    softint9
        xor     bx,bx               ; divide error. The 8086 and the V30 save the address of the next instruction
        mov     word ptr intno,#0xffff
        mov     dx,#1
        mov     ax,#0
        mov     cx,#1
        div     cx
softint32:
        call    softint9
        ret
softint4:
        mov     cx,intno
        call    softint91
        inc     bl
        je      softint92
        br      softint3
softint5:
        mov     ax,#txt_eflags2
        br      error

softint9:
        mov     cx,intno
        cmp     bx,cx
        je      softint92
softint91:
        mov     ax,#txt_eint
        call    fail2
softint92:
        ret

int_soft:                           ; stack: return address of the CALL, IP, CS, flags
        push    bp
        mov     bp,sp
        push    ax
        push    bx
        mov     ax,2[bp]
        sub     ax,#inttab+3
        mov     bl,#3
        push    dx
        xor     dx,dx
        xor     bh,bh
        div     bx
        pop     dx
        seg     cs
        mov     intno,ax
        and     byte ptr 9[bp],#0xfe        ; no more single steps
        pop     bx
        pop     ax
        pop     bp
        inc     sp                  ; remove the return address of the CALL
        inc     sp
        iret

; ---------------------------------------------------------------------------------------------------------------------
; 16: arithmetic processor 8087. pi * 2^3, division, square root, 32-bit integers
; ---------------------------------------------------------------------------------------------------------------------
t_8087:
        call    go
        call    find8087
        jnb     t8087a
        mov     word ptr skip,#txt_no87s
        ret
t8087a:                             ; every instruction with WAIT before it
        .byte   0x9b,0xdb,0xe3      ; FINIT
        mov     word ptr temp,#1000
        .byte   0x9b,0xdf,0x06      ; FILD word [temp]
        .word   temp
        .byte   0x9b,0xd8,0xc8      ; FMUL ST,ST(0): 1,000,000
        .byte   0x9b,0xd9,0xc0      ; FLD ST(0)
        .byte   0x9b,0xd9,0xfa      ; FSQRT: 1000
        .byte   0x9b,0xde,0xf9      ; FDIVP: 1000
        .byte   0x9b,0xd9,0xeb      ; FLDPI
        .byte   0x9b,0xde,0xc9      ; FMULP: 3141.59
        .byte   0x9b,0xdf,0x1e      ; FISTP word [result]: 3142
        .word   results
        .byte   0x9b,0xdd,0x3e      ; FSTSW [temp]
        .word   temp
        .byte   0x9b
        nop
        mov     cx,results
        mov     bx,#3142
        cmp     bx,cx
        je      t8087b
        mov     ax,#txt_e8087
        call    fail2
t8087b:
        mov     cx,temp             ; stack empty, no error except for the inexact result
        and     cx,#0x381f
        xor     bx,bx
        cmp     bx,cx
        je      t8087c
        mov     ax,#txt_e8087s
        call    fail2
t8087c:
        ret

; ---------------------------------------------------------------------------------------------------------------------
; 30: instructions that only the V30 has
; ---------------------------------------------------------------------------------------------------------------------
t_v30:
        cmp     byte ptr isv30,#0
        jne     v30a
        mov     word ptr skip,#txt_nov30
        ret
v30a:
        call    go
        mov     dx,#20
v30b:
        push    dx
        call    v30c
        pop     dx
        dec     dx
        jne     v30b
        ret

v30c:
        mov     ax,#0x1111          ; PUSHA, POPA
        mov     bx,#0x2222
        mov     cx,#0x3333
        mov     dx,#0x4444
        mov     si,#0x5555
        mov     di,#0x6666
        mov     bp,#0x7777
        .byte   0x60
        mov     bp,sp
        cmp     word ptr 14[bp],#0x1111     ; AX CX DX BX SP BP SI DI
        jne     v30d
        cmp     word ptr 12[bp],#0x3333
        jne     v30d
        cmp     word ptr [bp],#0x6666
        jne     v30d
        xor     ax,ax
        xor     bx,bx
        xor     cx,cx
        xor     si,si
        .byte   0x61
        cmp     ax,#0x1111
        jne     v30e
        cmp     bx,#0x2222
        jne     v30e
        cmp     cx,#0x3333
        jne     v30e
        cmp     si,#0x5555
        jne     v30e
        cmp     bp,#0x7777
        je      v30f
        j       v30e
v30d:
        add     sp,#16
v30e:
        mov     ax,#txt_epusha
        call    error
v30f:
        push    ds
        pop     es
        mov     ax,#0x1234          ; SHL AX,4  ROL AX,8  SHR AX,1
        .byte   0xc1,0xe0,4
        .byte   0xc1,0xc0,8
        .byte   0xc1,0xe8,1
        mov     cx,ax
        mov     bx,#0x2011          ; 2340 - 4023 - 2011
        mov     di,#v30f
        call    v30check
        mov     bx,#0x1234          ; IMUL CX,BX,100 and IMUL CX,BX,1000
        .byte   0x6b,0xcb,100
        mov     bx,#0x1c50
        mov     di,#v30g
v30g:
        call    v30check
        mov     bx,#0x1234
        .byte   0x69,0xcb
        .word   1000
        mov     bx,#0x1b20
        mov     di,#v30h
v30h:
        call    v30check
        mov     bp,#0x5a5a          ; ENTER 6,0 and LEAVE
        mov     dx,sp
        .byte   0xc8,6,0,0
        mov     cx,dx
        sub     cx,sp               ; 8 bytes
        mov     bx,#8
        .byte   0xc9
        mov     di,#v30i
v30i:
        call    v30check
        mov     cx,bp
        mov     bx,#0x5a5a
        call    v30check
        .byte   0x68                ; PUSH imm
        .word   0xa55a
        pop     cx
        mov     bx,#0xa55a
        call    v30check
        mov     cx,#0x0100          ; SET1 CX,3  CLR1 CX,8  NOT1 CX,15
        .byte   0x0f,0x1d,0xc1,3
        .byte   0x0f,0x1b,0xc1,8
        .byte   0x0f,0x1f,0xc1,15
        mov     bx,#0x8008
        mov     di,#v30j
v30j:
        call    v30check
        .byte   0x0f,0x19,0xc1,3    ; TEST1 CX,3: ZF = 0
        je      v30l
        .byte   0x0f,0x19,0xc1,4    ; TEST1 CX,4: ZF = 1
        jne     v30l
        mov     cx,#0x0056          ; ROL4 CL with AL = 9: CL = 69, AL = 5. ROR4 CL: back again
        mov     al,#0x09
        .byte   0x0f,0x28,0xc1
        mov     bx,#0x0069
        mov     di,#v30k
v30k:
        call    v30check
        .byte   0x0f,0x2a,0xc1
        mov     bx,#0x0056
        j       v30check
v30l:
        mov     ax,#txt_etest1
        br      error

v30check:
        cmp     bx,cx
        je      v30check9
        mov     ax,#txt_ecpu
        call    faila
v30check9:
        ret

xlattab:
        .byte   1,2,4,8,16,32
jumptab:                            ; opcode, flags with a jump, flags without: CF 01, PF 04, ZF 40, SF 80, OF 08
        .byte   0x70,0x08,0xc5
        .byte   0x71,0xc5,0x08
        .byte   0x72,0x01,0xcc
        .byte   0x73,0xcc,0x01
        .byte   0x74,0x40,0x8d
        .byte   0x75,0x8d,0x40
        .byte   0x76,0x01,0x8c
        .byte   0x76,0x40,0x8c
        .byte   0x77,0x8c,0x01
        .byte   0x77,0x8c,0x40
        .byte   0x78,0x80,0x4d
        .byte   0x79,0x4d,0x80
        .byte   0x7a,0x04,0xc9
        .byte   0x7b,0xc9,0x04
        .byte   0x7c,0x80,0x88
        .byte   0x7c,0x08,0x45
        .byte   0x7d,0x88,0x80
        .byte   0x7d,0x45,0x08
        .byte   0x7e,0x40,0x88
        .byte   0x7e,0x80,0x05
        .byte   0x7f,0x88,0xc8
        .byte   0x7f,0x05,0x08
jumptab9:
        .even
cputab:                             ; routine, flags and AX and BX before, AX and flags after, flags that count
        .word   c_add,  0x00,0x7fff,0x0001,0x8000,0x894,0x8d5  ; ADD
        .word   c_add,  0x00,0xffff,0x0001,0x0000,0x055,0x8d5  ; ADD
        .word   c_add,  0x00,0x1234,0x8765,0x9999,0x084,0x8d5  ; ADD
        .word   c_adc,  0x01,0xffff,0x0000,0x0000,0x055,0x8d5  ; ADC with carry
        .word   c_adc,  0x01,0x5a5a,0xa5a5,0x0000,0x055,0x8d5  ; ADC with carry
        .word   c_sub,  0x00,0x0000,0x0001,0xffff,0x095,0x8d5  ; SUB
        .word   c_sub,  0x00,0x8000,0x0001,0x7fff,0x814,0x8d5  ; SUB
        .word   c_sub,  0x00,0x4321,0x4321,0x0000,0x044,0x8d5  ; SUB
        .word   c_sbb,  0x01,0x0000,0xffff,0x0000,0x055,0x8d5  ; SBB with borrow
        .word   c_cmp,  0x00,0x1111,0x2222,0x1111,0x091,0x8d5  ; CMP
        .word   c_addb, 0x00,0x557f,0x0001,0x5580,0x890,0x8d5  ; ADD with 8 bits
        .word   c_inc,  0x01,0x7fff,0x0000,0x8000,0x895,0x8d5  ; INC keeps CF
        .word   c_inc,  0x01,0xffff,0x0000,0x0000,0x055,0x8d5  ; INC keeps CF
        .word   c_dec,  0x00,0x8000,0x0000,0x7fff,0x814,0x8d5  ; DEC keeps CF
        .word   c_and,  0x01,0xf0a5,0x3c5a,0x3000,0x004,0x8c5  ; AND
        .word   c_or,   0x01,0xf0a5,0x3c5a,0xfcff,0x084,0x8c5  ; OR
        .word   c_xor,  0x01,0xf0a5,0x3c5a,0xccff,0x084,0x8c5  ; XOR
        .word   c_test, 0x01,0xaaaa,0x5555,0xaaaa,0x044,0x8c5  ; TEST
        .word   c_not,  0x00,0x5aa5,0x0000,0xa55a,0x000,0x000  ; NOT
        .word   c_neg,  0x00,0x8000,0x0000,0x8000,0x885,0x8d5  ; NEG
        .word   c_neg,  0x00,0x0001,0x0000,0xffff,0x095,0x8d5  ; NEG
        .word   c_shl,  0x00,0xc001,0x0000,0x8002,0x081,0x8c5  ; SHL by 1: OF = 0
        .word   c_shr,  0x00,0x8001,0x0000,0x4000,0x805,0x8c5  ; SHR by 1
        .word   c_sar,  0x00,0x8001,0x0000,0xc000,0x085,0x8c5  ; SAR by 1
        .word   c_rol,  0x00,0x8001,0x0000,0x0003,0x801,0x801  ; ROL by 1
        .word   c_ror,  0x00,0x0001,0x0000,0x8000,0x801,0x801  ; ROR by 1
        .word   c_rcl,  0x00,0x8000,0x0000,0x0000,0x801,0x801  ; RCL by 1
        .word   c_rcr,  0x01,0x0000,0x0000,0x8000,0x800,0x801  ; RCR by 1
        .word   c_shlcl,0x00,0x1234,0x0000,0x2340,0x001,0x001  ; SHL by CL = 4
        .word   c_sarcl,0x00,0x8000,0x0000,0xf800,0x084,0x0c5  ; SAR by CL = 4
        .word   c_rorcl,0x00,0x1234,0x0000,0x4123,0x000,0x001  ; ROR by CL = 4
        .word   c_rclcl,0x01,0x1234,0x0000,0x2348,0x001,0x001  ; RCL by CL = 4
        .word   c_mul,  0x00,0x1234,0x5678,0x0060,0x801,0x801  ; MUL, low word
        .word   c_mulh, 0x00,0x1234,0x5678,0x0626,0x801,0x801  ; MUL, high word
        .word   c_mulb, 0x00,0x000f,0x0011,0x00ff,0x000,0x801  ; MUL with 8 bits
        .word   c_imul, 0x00,0xfffe,0x0003,0xfffa,0x000,0x801  ; IMUL, low word
        .word   c_imulh,0x00,0xfffe,0x0003,0xffff,0x000,0x801  ; IMUL, high word
        .word   c_div,  0x00,0x0005,0x0007,0x2493,0x000,0x000  ; DIV, DX = 1
        .word   c_divr, 0x00,0x0005,0x0007,0x0000,0x000,0x000  ; DIV, remainder
        .word   c_idiv, 0x00,0xff9c,0x0007,0xfff2,0x000,0x000  ; IDIV
        .word   c_idivr,0x00,0xff9c,0x0007,0xfffe,0x000,0x000  ; IDIV, remainder
        .word   c_cbw,  0x00,0x0080,0x0000,0xff80,0x000,0x000  ; CBW
        .word   c_cwd,  0x00,0x8000,0x0000,0xffff,0x000,0x000  ; CWD
        .word   c_daa,  0x00,0x009b,0x0000,0x0001,0x011,0x051  ; DAA: 9BH
        .word   c_das,  0x11,0x00ff,0x0000,0x0099,0x091,0x091  ; DAS after 0 - 1
        .word   c_aaa,  0x00,0x010c,0x0000,0x0202,0x011,0x011  ; AAA
        .word   c_aas,  0x10,0x02ff,0x0000,0x0109,0x011,0x011  ; AAS
        .word   c_aam,  0x00,0x0063,0x0000,0x0909,0x004,0x0c4  ; AAM
        .word   c_aad,  0x00,0x0709,0x0000,0x004f,0x000,0x0c0  ; AAD
        .word   c_xchg, 0x00,0x1122,0x3344,0x3344,0x000,0x000  ; XCHG
        .word   c_xlat, 0x00,0x0003,0x0000,0x0008,0x000,0x000  ; XLAT
        .word   c_lea,  0x00,0x0000,0x1000,0x1234,0x000,0x000  ; LEA
        .word   c_lahf, 0xd5,0x0000,0x0000,0xd700,0x000,0x000  ; LAHF
        .word   c_sahf, 0x00,0x4500,0x0000,0x4500,0x045,0x0d5  ; SAHF
        .word   c_cmc,  0x01,0x0000,0x0000,0x0000,0x000,0x001  ; CMC
        .word   c_stc,  0x00,0x0000,0x0000,0x0000,0x001,0x001  ; STC
        .word   c_push, 0x00,0x55aa,0x0000,0xaa55,0x000,0x000  ; PUSH, POP
cputab9:
