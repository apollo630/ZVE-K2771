; ---------------------------------------------------------------------------------------------------------------------
; Which cards are in the computer? An access without an answer takes about 10 ms, everything else less than 1 ms
; ---------------------------------------------------------------------------------------------------------------------
answers:                            ; is there an answer to reading port DX? CF = 1: no
        call    t0start
        in      al,dx
answers1:
        call    t0get
        cmp     ax,#3000            ; 2.4 ms
        cmc
        ret

findide:                            ; the clock switch belongs to the IDE interface
        mov     al,#1
        mov     clocks,al
        mov     dx,#ICMD
        call    answers
        jb      findide9
        in      al,#PPIA            ; which clock is on?
        test    al,#0x10
        jne     findide1
        mov     byte ptr wasfast,#1
findide1:
        mov     byte ptr isfast,#1  ; bring the switch into a known state
        call    slow
        mov     byte ptr haside,#1
        mov     byte ptr clocks,#3
findide9:
        ret

detect:                             ; find everything else and print it
        mov     ax,#txt_cpu
        call    puts
        xor     al,al               ; the MUL of a V30 does not change the zero flag
        mov     byte ptr isv30,#0
        mov     al,#0x40
        mul     al,al
        mov     ax,#txt_8086
        jne     detect1
        mov     byte ptr isv30,#1
        mov     ax,#txt_v30
detect1:
        call    puts
        call    mhz                 ; measured clock
        cmp     byte ptr haside,#0
        je      detect2
        mov     ax,#txt_and
        call    puts
        mov     word ptr clk,#2
        call    mhz
        mov     word ptr clk,#0
detect2:
        mov     ax,#txt_mhz
        call    puts
        call    find8087
        mov     ax,#txt_no87
        jb      detect3
        mov     ax,#txt_87
detect3:
        call    puts

        mov     ax,#txt_memory
        call    puts
        call    findram
        mov     ax,memtop           ; segment / 64 = KByte
        mov     cl,#6
        shr     ax,cl
        mov     cx,#0x0100
        call    prword
        mov     ax,#txt_kbyte
        call    puts
        call    findper
        call    findzps
        cmp     byte ptr haszps,#0
        je      detect4
        mov     ax,#txt_zps
        call    puts
detect4:
        cmp     byte ptr pers,#0
        jne     detect5
        cmp     byte ptr haszps,#0
        jne     detect7
        mov     ax,#txt_noparity
        call    puts
        j       detect7
detect5:
        mov     ax,#txt_ops
        call    puts
        xor     bx,bx
detect6:
        call    perport             ; DX = port BX, CF = 1: does not answer
        jb      detect61
        mov     al,#0x20
        call    putc
        mov     al,dl
        call    prbyte
detect61:
        inc     bx
        cmp     bx,#4
        jb      detect6
detect7:

        mov     ax,#txt_cards
        call    puts
        mov     dx,#TERM
        call    answers
        jb      detect8
        mov     ax,#txt_term
        call    puts
detect8:
        call    t0start             ; reading the port of the KES gives no answer, writing does
        mov     dx,#KESPORT
        xor     al,al
        out     dx,al
        call    answers1
        mov     al,#0
        jb      detect9
        mov     ax,#txt_kes
        call    puts
        mov     al,#1
detect9:
        mov     haskes,al
        mov     dx,#CTC1
        call    answers
        mov     al,#0
        jb      detect10
        mov     ax,#txt_asp
        call    puts
        mov     al,#1
detect10:
        mov     hasasp,al
        cmp     byte ptr haside,#0
        je      detect11
        mov     ax,#txt_ide
        call    puts
detect11:
        br      newline

; ---------------------------------------------------------------------------------------------------------------------
; Clock of the CPU with the clock [clk], printed in MHz. Out: AX = clock in 0.01 MHz
; SHR AX,CL takes 7 + CL clocks on a V30 and 8 + 4 * CL on an 8086. 250 shifts by 255 and 250 by 55 differ by 50,000 or
; 200,000 clocks, everything else is the same. Clock = clocks / (T / 1.2288 MHz) = 61440 or 245760 / T MHz
; ---------------------------------------------------------------------------------------------------------------------
mhz:
        call    cpuclock
        push    ax
        mov     cx,#0x0102
        call    prword
        pop     ax
        ret

cpuclock:
        mov     cl,#255
        call    shifts
        push    ax
        mov     cl,#55
        call    shifts
        pop     bx
        sub     bx,ax
        jbe     cpuclock9           ; the timer does not run
        cmp     bx,#400
        jb      cpuclock9
        mov     dx,#0x005d          ; 6,144,000 for the V30: result in 0.01 MHz
        mov     ax,#0xc000
        cmp     byte ptr isv30,#0
        jne     cpuclock1
        mov     dx,#0x0177          ; 24,576,000 for the 8086
        mov     ax,#0x0000
cpuclock1:
        br      divround
cpuclock9:
        xor     ax,ax
        ret

shifts:
        call    go
        call    t0start
        mov     bx,#25
shifts1:
        shr     ax,cl
        shr     ax,cl
        shr     ax,cl
        shr     ax,cl
        shr     ax,cl
        shr     ax,cl
        shr     ax,cl
        shr     ax,cl
        shr     ax,cl
        shr     ax,cl
        dec     bx
        jne     shifts1
        call    t0get
        br      slow

; ---------------------------------------------------------------------------------------------------------------------
; 8087: FNINIT and FNSTCW write the control word 03FF. Without an 8087 the memory keeps its value. CF = 1: none
; ---------------------------------------------------------------------------------------------------------------------
find8087:
        mov     word ptr temp,#0x5a5a
        .byte   0xdb,0xe3           ; FNINIT
        mov     cx,#100
find87a:
        loop    find87a
        .byte   0xd9,0x3e           ; FNSTCW [temp]
        .word   temp
        mov     cx,#100
find87b:
        loop    find87b
        mov     ax,temp
        and     ax,#0x0f3f
        cmp     ax,#0x033f
        je      find87c
        stc
find87c:
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Memory. [memtop] = segment of its end. It is searched in blocks of 16 KByte. A block exists if one of four places in it
; keeps two different words. The contents do not change
; ---------------------------------------------------------------------------------------------------------------------
findram:
        mov     ax,#FREESEG
findram1:
        mov     es,ax
        xor     di,di
findram2:
        call    probe
        jnb     findram3
        add     di,#0x1554
        cmp     di,#4*0x1554
        jb      findram2
        j       findram4
findram3:
        add     ax,#0x0400
        cmp     ax,#ROMSEG
        jb      findram1
findram4:
        mov     memtop,ax
        push    ds
        pop     es
        ret

probe:
        seg     es
        mov     cx,[di]
        seg     es
        mov     dx,2[di]
        seg     es
        mov     word ptr [di],#0x5aa5
        seg     es
        mov     word ptr 2[di],#0xa55a
        seg     es
        cmp     word ptr [di],#0x5aa5
        jne     probe8
        seg     es
        cmp     word ptr 2[di],#0xa55a
        jne     probe8
        seg     es
        mov     [di],cx
        seg     es
        mov     2[di],dx
        clc
        ret
probe8:
        stc
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Parity error registers (PER) of the OPS cards at the ports 00, 02, 40, 42. [pers] = those that answer, bit 0 = port 00
; A PER reads as 0F if there is no error
; ---------------------------------------------------------------------------------------------------------------------
findper:
        xor     bx,bx
        mov     byte ptr pers,#0
findper1:
        mov     dl,perports[bx]
        xor     dh,dh
        call    answers
        jb      findper2            ; no answer
        mov     al,#1
        out     dx,al
        in      al,dx
        cmp     al,#0x0f
        jne     findper2
        mov     cl,bl
        mov     al,#1
        shl     al,cl
        or      pers,al
findper2:
        inc     bx
        cmp     bx,#4
        jb      findper1
        ret

perport:                            ; DX = port number BX. CF = 1: does not answer. Changes AX, CX
        mov     dl,perports[bx]
        xor     dh,dh
        mov     cl,bl
        inc     cx
        mov     al,pers
        shr     al,cl
        cmc
        ret

; ---------------------------------------------------------------------------------------------------------------------
; ZPS: the byte 00400 is its control byte. Write a word with even parity, read it with odd parity: bits 6 and 7 of port A
; of the PPI must become 0. PC7 = 0 during this time: no NMI. No other memory access happens while the parity is even
; ---------------------------------------------------------------------------------------------------------------------
findzps:
        mov     byte ptr haszps,#0
        mov     al,#0x0e
        out     #PPICTL,al
        push    es
        xor     ax,ax
        mov     es,ax
        mov     bx,#0x0400
        mov     di,#0x0ff0
        seg     es
        push    [bx]
        seg     es
        mov     dx,[di]
        mov     ax,#0x0100          ; AH = 1 (even, no messages), AL = 0 (odd, no messages, clears the errors)
        mov     cl,#6               ; odd, messages to port A
        seg     es
        mov     [bx],ah
        seg     es
        mov     [di],dx
        seg     es
        mov     [bx],al
        seg     es
        mov     [bx],al
        seg     es
        mov     [bx],cl
        seg     es
        mov     [bx],cl
        seg     es
        mov     ax,[di]
        in      al,#PPIA
        mov     cl,al
        mov     al,#0
        seg     es
        mov     [bx],al
        seg     es
        mov     [bx],al
        seg     es
        mov     [di],dx             ; right parity again
        in      al,#PPIA
        not     cl
        and     al,cl
        and     al,#0xc0
        cmp     al,#0xc0
        jne     findzps9
        mov     byte ptr haszps,#1
findzps9:
        pop     ax
        seg     es
        mov     [bx],ax
        seg     es
        mov     [bx],ax
        pop     es
        ret
