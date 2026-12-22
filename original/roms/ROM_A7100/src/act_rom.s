;==============================================================================
; act_rom.s - ACT: EPROM checksum
;
; A7100 monitor/ACT ROM V1.1 (ZVE K2771.10), offset 0x3fd1 of segment F800
;==============================================================================

;------------------------------------------------------------------------------
; Test of the EPROMs
; First a CRC-CCITT (polynomial 1021H, start value FFFF) is calculated for
; each EPROM and stored together with the number of the EPROM. The CRCs are
; only for the user (display with the monitor), they are not compared.
; Then the sum of all even and all odd bytes up to 7FFD is folded to one byte
; each and compared with the word at 7FFE.
;------------------------------------------------------------------------------
rom_test:
        push    bp
        mov     bp,sp
        les     bx,[bp+4]
        seg     es
        mov     byte ptr [bx],#0xff
        seg     es
        mov     word ptr [bx+1],#msg_go ; "GO"
        seg     es
        mov     [bx+3],ax
        mov     word ptr [act_crc0_id],#0xa7  ; EPROM A7: even addresses F8000 to FBFFE
        mov     ax,#0xf800
        mov     es,ax
        xor     ax,ax
        mov     bx,#0
        mov     dx,#0xffff
        mov     cx,#0x2000

rom_crc0:
        seg     es
        mov     al,[bx]
        xor     al,dh                   ; CRC-CCITT without table
        mov     dh,al                   ; CRC = CRC xor (data * 256), high byte
        ror     al,#1                   ; AL = upper 4 bits
        ror     al,#1
        ror     al,#1
        ror     al,#1
        and     al,#0x0f
        xor     al,dh                   ; x = high byte xor (high byte / 16)
        mov     dh,al
        ror     al,#1                   ; rotate 3 to the right
        ror     al,#1
        ror     al,#1
        push    ax
        and     al,#0x1f                ; x / 8 = high part of x * 32
        xor     al,dl                   ; xor old low byte
        mov     dl,al
        pop     ax
        push    ax
        ror     al,#1                   ; rotate 4 to the right = 4 to the left
        and     al,#0xf0                ; x * 16
        xor     al,dl
        mov     dl,al
        pop     ax
        and     al,#0xe0                ; x * 32, low part
        xor     al,dh                   ; xor x
        mov     dh,dl                   ; new high byte
        mov     dl,al                   ; new low byte
        inc     bx                      ; the EPROMs contain only even or only odd bytes
        inc     bx
        loop    rom_crc0
        nop
        mov     [act_crc0],dx
        mov     word ptr [act_crc1_id],#0xa5  ; EPROM A5: odd addresses F8001 to FBFFF
        mov     ax,#0xf800
        mov     es,ax
        xor     ax,ax
        mov     bx,#1
        mov     dx,#0xffff
        mov     cx,#0x2000

rom_crc1:
        seg     es
        mov     al,[bx]
        xor     al,dh
        mov     dh,al
        ror     al,#1
        ror     al,#1
        ror     al,#1
        ror     al,#1
        and     al,#0x0f
        xor     al,dh
        mov     dh,al
        ror     al,#1
        ror     al,#1
        ror     al,#1
        push    ax
        and     al,#0x1f
        xor     al,dl
        mov     dl,al
        pop     ax
        push    ax
        ror     al,#1
        and     al,#0xf0
        xor     al,dl
        mov     dl,al
        pop     ax
        and     al,#0xe0
        xor     al,dh
        mov     dh,dl
        mov     dl,al
        inc     bx
        inc     bx
        loop    rom_crc1
        nop
        mov     [act_crc1],dx
        mov     word ptr [act_crc2_id],#0xa6  ; EPROM A6: even addresses FC000 to FFFFE
        mov     ax,#0xfc00
        mov     es,ax
        xor     ax,ax
        mov     bx,#0
        mov     dx,#0xffff
        mov     cx,#0x2000

rom_crc2:
        seg     es
        mov     al,[bx]
        xor     al,dh
        mov     dh,al
        ror     al,#1
        ror     al,#1
        ror     al,#1
        ror     al,#1
        and     al,#0x0f
        xor     al,dh
        mov     dh,al
        ror     al,#1
        ror     al,#1
        ror     al,#1
        push    ax
        and     al,#0x1f
        xor     al,dl
        mov     dl,al
        pop     ax
        push    ax
        ror     al,#1
        and     al,#0xf0
        xor     al,dl
        mov     dl,al
        pop     ax
        and     al,#0xe0
        xor     al,dh
        mov     dh,dl
        mov     dl,al
        inc     bx
        inc     bx
        loop    rom_crc2
        nop
        mov     [act_crc2],dx
        mov     word ptr [act_crc3_id],#0xa4  ; EPROM A4: odd addresses FC001 to FFFFF
        mov     ax,#0xfc00
        mov     es,ax
        xor     ax,ax
        mov     bx,#1
        mov     dx,#0xffff
        mov     cx,#0x2000

rom_crc3:
        seg     es
        mov     al,[bx]
        xor     al,dh
        mov     dh,al
        ror     al,#1
        ror     al,#1
        ror     al,#1
        ror     al,#1
        and     al,#0x0f
        xor     al,dh
        mov     dh,al
        ror     al,#1
        ror     al,#1
        ror     al,#1
        push    ax
        and     al,#0x1f
        xor     al,dl
        mov     dl,al
        pop     ax
        push    ax
        ror     al,#1
        and     al,#0xf0
        xor     al,dl
        mov     dl,al
        pop     ax
        and     al,#0xe0
        xor     al,dh
        mov     dh,dl
        mov     dl,al
        inc     bx
        inc     bx
        loop    rom_crc3
        nop
        mov     [act_crc3],dx
        push    bp
        mov     bp,#0                   ; byte sums
        mov     ax,#0xf800
        mov     es,ax
        xor     ax,ax
        mov     bx,ax
        mov     dx,ax
        mov     cx,#0x3fff              ; without the last word

rom_sum_loop:
        seg     es
        mov     dl,[bp+0]
        add     ax,dx                   ; even bytes
        inc     bp
        seg     es
        mov     dl,[bp+0]
        add     bx,dx                   ; odd bytes
        inc     bp
        loop    rom_sum_loop
        add     ah,al                   ; fold to 8 bits
        add     bh,bl
        mov     bl,ah
        mov     [act_rom_sum],bx
        seg     es
        cmp     bl,[bp+0]               ; compare with the word at 7FFE
        jne     rom_sum_bad
        seg     es
        cmp     bh,[bp+1]
        jne     rom_sum_bad
        pop     bp
        lea     ax,[msg_dot_blank]      ; "."
        push    ax
        call    act_print
        jmp     rom_test_end
        nop                             ; padding: the assembler had reserved a long jump

rom_sum_bad:
        pop     bp
        lea     ax,[msg_quest_blank]    ; "?"
        push    ax
        call    act_print
        les     bx,[bp+4]
        seg     es
        mov     byte ptr [bx],#0
        seg     es
        mov     word ptr [bx+1],#msg_nogo  ; "NOGO <--------"
        seg     es
        mov     [bx+3],ax

rom_test_end:
        pop     bp
        ret     #4
