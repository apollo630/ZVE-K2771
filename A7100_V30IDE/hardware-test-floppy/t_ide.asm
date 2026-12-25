; ---------------------------------------------------------------------------------------------------------------------
; Tests for the parts of the A7100_V30IDE
; ---------------------------------------------------------------------------------------------------------------------

; 31: clock switch. Both clocks are measured, then the switch works 1000 times
t_clock:
        cmp     byte ptr haside,#0
        jne     clock1
        mov     word ptr skip,#txt_noide
        ret
clock1:
        mov     word ptr clk,#0
        call    mhz
        push    ax
        mov     ax,#txt_and
        call    puts
        mov     word ptr clk,#2
        call    mhz
        push    ax
        mov     ax,#txt_mhz
        call    puts
        pop     bx                  ; fast
        pop     cx                  ; slow
        mov     ax,cx
        sub     ax,#361             ; 3.6864 MHz +- 2 %
        cmp     ax,#16
        jb      clock2
        push    bx
        push    cx
        mov     bx,#369
        mov     ax,#txt_eslow
        call    fail2
        pop     cx
        pop     bx
clock2:
        add     cx,cx               ; the fast clock depends on the crystal of the board
        cmp     bx,cx
        ja      clock3
        mov     ax,#txt_efast
        call    error
clock3:
        mov     cx,#1000
clock4:
        push    cx
        call    go
        mov     bx,#0
        call    clock6
        call    slow
        mov     bx,#0x10
        call    clock6
        pop     cx
        loop    clock4
        ret
clock6:                             ; bit 4 of port A shows the clock
        call    pause
        in      al,#PPIA
        and     ax,#0x0010
        mov     cx,ax
        mov     ax,#txt_eswitch
        br      fail2if

; ---------------------------------------------------------------------------------------------------------------------
; 34: IDE devices, only reading: registers, identification and the first 64 sectors, with both clocks
; ---------------------------------------------------------------------------------------------------------------------
t_ide:
        cmp     byte ptr haside,#0
        jne     ide1
        mov     word ptr skip,#txt_noide
        ret
ide1:
        mov     byte ptr found,#0
        mov     byte ptr device,#0xe0
        call    idetest
        mov     byte ptr device,#0xf0
        call    idetest
        cmp     byte ptr found,#0
        jne     ide2
        mov     word ptr skip,#txt_nodevice
ide2:
        mov     al,#0xe0            ; device 0 stays selected
        mov     dx,#IDHEAD
        out     dx,al
        ret

idetest:
        mov     word ptr clk,#0
        call    ideselect
        mov     ax,#5000
        call    idewait
        jb      idetest8            ; BUSY for 5 s or open lines: no device
        and     al,#0xc0
        cmp     al,#0x40            ; not ready: no device, or its status is not visible
        jne     idetest8
        mov     byte ptr found,#1
        call    remark              ; "D0 "
        mov     al,#0x44
        call    putc
        mov     al,device
        mov     cl,#4
        shr     al,cl
        and     al,#1
        add     al,#0x30
        call    putc
        mov     al,#0x20
        call    putc
        call    ideregs
        mov     word ptr clk,#2
        call    ideregs
        mov     word ptr clk,#0
        mov     di,#buffer1
        call    identify
        jb      idetest7
        mov     word ptr clk,#2
        mov     di,#buffer2
        call    identify
        jb      idetest7
        call    idecompare
        br      idesectors
idetest7:
        mov     word ptr clk,#0
        mov     cl,cmdst            ; status and error register
        mov     ch,cmder
        mov     bx,#0x0058
        mov     ax,#txt_eident
        call    idefail
idetest8:
        ret

idefail:                            ; error AX of the device [device]
        push    cx
        push    ax
        mov     al,device
        mov     cl,#4
        shr     al,cl
        and     al,#1
        add     al,#0x30
        mov     txt_dev,al
        pop     ax
        pop     cx
        call    fail2
        push    ax
        mov     ax,#txt_device
        cmp     word ptr errs,#5
        jnb     idefail9
        call    puts
idefail9:
        pop     ax
        ret

ideselect:
        mov     dx,#IDHEAD
        mov     al,device
        out     dx,al
wait400:                            ; at least 400 ns. Keeps all registers
        push    ax
        push    cx
        mov     cl,#50
        shr     ah,cl
        pop     cx
        pop     ax
        ret

idewait:                            ; wait for BSY = 0, at most AX ms. Out: AL = status, CF = 1: still busy
        call    setlimit
idewait1:
        mov     dx,#ICMD
        in      al,dx
        test    al,#0x80            ; CF = 0
        je      idewait9
        call    over
        jnb     idewait1
idewait9:
        ret

ideregs:                            ; write 4 registers and read them again, 2000 times with the clock [clk]
        call    ideselect
        call    go
        mov     cx,#2000
ideregs1:
        push    cx
        mov     bx,cx               ; BL, NOT BL, BL XOR 55, BL XOR AA
        mov     al,bl
        mov     dx,#ISCNT
        out     dx,al
        not     al
        inc     dx
        inc     dx
        out     dx,al
        xor     al,#0xaa
        inc     dx
        inc     dx
        out     dx,al
        not     al
        inc     dx
        inc     dx
        out     dx,al
        mov     dx,#ISCNT
        call    ideregs2
        not     bl
        call    ideregs2
        xor     bl,#0xaa
        call    ideregs2
        not     bl
        call    ideregs2
        pop     cx
        loop    ideregs1
        br      slow
ideregs2:
        in      al,dx
        inc     dx
        inc     dx
        cmp     al,bl
        je      ideregs9
        push    bx
        xor     bh,bh
        xor     ah,ah
        mov     cx,ax
        mov     ax,#txt_eidereg
        call    idefail
        pop     bx
ideregs9:
        ret

identify:                           ; IDENTIFY DEVICE with the clock [clk], data to DI. CF = 1: error
        call    go
        call    ideselect
        mov     al,#0xec
        call    idecommand
        jb      identify9
        call    idedata
identify9:
        br      slow

idecommand:                         ; command AL, wait for data. CF = 1: none
        push    ax
        mov     dx,#IERR            ; features: none
        xor     al,al
        out     dx,al
        pop     ax
        mov     dx,#ICMD
        out     dx,al
        call    wait400
        mov     ax,#5000
        call    idewait
        jb      idecomm9
        mov     ax,#400             ; DRQ can come a little later
        call    setlimit
idecomm1:
        mov     dx,#ICMD
        in      al,dx
        test    al,#0x29            ; DF, DRQ, ERR
        jne     idecomm2
        call    over
        jnb     idecomm1
idecomm2:
        mov     cmdst,al
        mov     dx,#IERR
        in      al,dx
        mov     cmder,al
        mov     al,cmdst
        and     al,#0xa9
        cmp     al,#0x08
        je      idecomm9            ; CF = 0
        stc
idecomm9:
        ret

idedata:                            ; read 256 words to DI. CF = 0
        mov     dx,#IDATA
        mov     cx,#256
        cmp     byte ptr isv30,#0
        je      idedata1
        rep
        .byte   0x6d                ; INSW, an instruction of the V30 that the assembler does not know for the 8086
        clc
        ret
idedata1:
        in      ax,dx
        stosw
        loop    idedata1
        clc
        ret

idecompare:                         ; buffer1 and buffer2: report the first difference
        mov     si,#buffer1
        mov     di,#buffer2
        mov     cx,#256
        repe
        cmpsw
        je      idecomp9
        mov     bx,-2[si]
        mov     cx,-2[di]
        mov     ax,#txt_eidedata
        call    idefail
idecomp9:
        ret

idesectors:                         ; first 64 sectors, each with the slow and with the fast clock
        mov     word ptr sum,#0     ; number of the sector
        mov     byte ptr lba,#0x40
        mov     word ptr count,#64
        test    byte ptr buffer1+99,#2      ; word 49, bit 9: LBA
        jne     idesect1
        mov     byte ptr lba,#0
        mov     al,buffer1+12               ; no LBA: only the first track
        xor     ah,ah
        cmp     ax,#64
        jnb     idesect1
        mov     count,ax
idesect1:
        mov     word ptr clk,#0
        mov     di,#buffer1
        call    idesector
        jb      idesect7
        mov     word ptr clk,#2
        mov     di,#buffer2
        call    idesector
        jb      idesect7
        call    idecompare
idesect2:
        inc     word ptr sum
        mov     ax,sum
        cmp     ax,count
        jb      idesect1
        mov     word ptr clk,#0
        ret
idesect7:
        call    slow
        mov     bx,#0x0058
        mov     cl,cmdst
        mov     ch,cmder
        mov     ax,#txt_esector
        call    idefail
        cmp     word ptr errs,#4    ; not all 64 with their time limits
        jb      idesect2
        mov     word ptr clk,#0
        ret

idesector:                          ; read sector [sum] with [clk] to DI. CF = 1: error
        call    go
        mov     al,device
        and     al,#0xb0
        or      al,lba
        mov     dx,#IDHEAD
        out     dx,al
        call    wait400
        mov     ax,#5000
        call    idewait
        jb      idesector9
        mov     dx,#ISCNT
        mov     al,#1
        out     dx,al
        mov     al,sum
        cmp     byte ptr lba,#0
        jne     idesector1
        inc     ax                  ; without LBA the sectors begin with 1
idesector1:
        mov     dx,#ISECT
        out     dx,al
        xor     al,al
        mov     dx,#ICYLL
        out     dx,al
        mov     dx,#ICYLH
        out     dx,al
        mov     al,#0x20
        call    idecommand
        jb      idesector9
        call    idedata
idesector9:
        br      slow
