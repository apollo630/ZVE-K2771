;==============================================================================
; act_par.s - ACT: parity test
;
; A7100 monitor/ACT ROM V1.1 (ZVE K2771.10), offset 0x4453 of segment F800
;==============================================================================

;------------------------------------------------------------------------------
; Port addresses of the parity error registers (PER) of the OPS cards
;------------------------------------------------------------------------------
per_ports:
        .byte   0x00,0x02,0x40,0x42

ver_act_par:
        .ascii  "86-09-10 2761-01-56AC106"

;------------------------------------------------------------------------------
; Parity test
; Register PER of an OPS card (ports 00, 02, 40 or 42, set on the card): every
; write access clears it. Write 1 = normal odd parity; write 0 = even parity,
; so reading a cell written before causes a parity error. Read: bits 0 and 1 =
; 0: error in the low/high byte, bit 3 is always 1 and shows that a card
; answers.
; ZPS: control byte at 0:0400. Bit 0 = even parity, bits 1, 2 and 3 enable
; /HIGH and /LOW, ZPS-INTR and /ZPS-NMI; 0 in a bit clears the signal. So 0F =
; provoke errors, 0 = clear, 0E = normal. The byte is also stored in the RAM
; cell; it is written twice, as the first access still uses the old parity.
; /HIGH and /LOW are at port A of the PPI, bits 6 and 7 (0 = error in the high
; or low byte).
; The segments 2000, 6000 and A000 are in OPS 1, 2 and 3 with a ZPS (cards from
; 20000, 60000, A0000) and also without (from 00000, 40000, 80000).
; Part 1: were there parity errors during the RAM test? Part 2: provoke an
; error in each card and find its PER. Part 3: the same with NMI enabled.
; During parts 2 and 3 act_bad_banks collects the results: 2 bits per card
; (ZPS, OPS 1-3), first bit = no error latched or no PER found, second bit =
; no NMI.
;------------------------------------------------------------------------------
parity_test:
        push    bp
        mov     bp,sp
        push    word ptr [act_bad_banks]
        push    word ptr [act_ram_end]
        push    word ptr [act_mem_cards]
        nop
        mov     al,#0x3f                ; PER not known yet
        mov     [act_per_ops1],al
        mov     [act_per_ops2],al
        mov     [act_per_ops3],al
        mov     byte ptr [act_per_mask],#0
        mov     byte ptr [act_bits],#0
        cmp     byte ptr [act_zps_found],#0xff  ; ZPS found?
        jne     par_per0
        in      al,#PPI_A               ; /HIGH and /LOW of the ZPS
        not     al
        test    al,#0xc0
        je      par_per0
        or      byte ptr [act_bits],#0x10  ; bit 4: error in the ZPS

par_per0:
        in      al,#OPS_PER0
        test    al,#8                   ; card with this address? (bit 3 is always 1)
        je      par_per1
        or      byte ptr [act_per_mask],#1
        not     al                      ; both latches 1 = no error
        test    al,#3
        je      par_per1
        or      byte ptr [act_bits],#1  ; error found

par_per1:
        in      al,#OPS_PER1
        test    al,#8
        je      par_per2
        or      byte ptr [act_per_mask],#2
        not     al
        test    al,#3
        je      par_per2
        or      byte ptr [act_bits],#2

par_per2:
        in      al,#OPS_PER2
        test    al,#8
        je      par_per3
        or      byte ptr [act_per_mask],#4
        not     al
        test    al,#3
        je      par_per3
        or      byte ptr [act_bits],#4

par_per3:
        in      al,#OPS_PER3
        test    al,#8
        je      par_print
        or      byte ptr [act_per_mask],#8
        not     al
        test    al,#3
        je      par_print
        or      byte ptr [act_bits],#8
        jmp     par_print

;------------------------------------------------------------------------------
; Not reachable: end after a wrong RAM configuration
;------------------------------------------------------------------------------
par_abort:
        nop
        lea     ax,[msg_bad_ram]        ; "Bad RAM (SIZE,FREQUENCY) or bad CPU (FREQUEN..."
        push    ax
        call    act_print
        pop     word ptr [act_mem_cards]
        pop     word ptr [act_ram_end]
        pop     word ptr [act_bad_banks]
        br      main_abort

par_print:
        lea     ax,[msg_parity]         ; print part 1
        push    ax
        call    act_print
        mov     al,[act_bits]
        push    ax
        lea     ax,[msg_col16]
        push    ax
        call    act_print
        push    ds
        lea     ax,[act_result]
        push    ax
        call    par_dots5               ; 5 dots: PER 00, 02, 40, 42 and ZPS
        call    act_status              ; print GO or NOGO
        pop     ax
        mov     [act_bits],al
        cli
        call    parity_reset            ; part 2
        xor     si,si
        mov     [act_bad_banks],si
        push    word ptr [act_mem_cards]
        rcr     word ptr [act_mem_cards],#1  ; bit 0: ZPS
        cmp     byte ptr [act_zps_found],#0xff
        jne     par_ops1
        xor     bx,bx
        mov     es,bx
        mov     bx,#0x0400
        seg     es
        mov     byte ptr [bx],#0x0f     ; provoke errors: even parity
        seg     es
        mov     byte ptr [bx],#0x0f
        mov     ax,#0x1000              ; read a word in the ZPS
        mov     es,ax
        seg     es
        cmp     di,[0]
        in      al,#PPI_A               ; is it latched?
        not     al
        test    al,#0xc0
        jne     par_zps_normal
        or      si,#w_1                 ; no: bad

par_zps_normal:
        xor     bx,bx                   ; back to normal mode
        mov     es,bx
        mov     bx,#0x0400
        seg     es
        mov     byte ptr [bx],#0
        seg     es
        mov     byte ptr [bx],#0x0e
        mov     [act_bad_banks],si

par_ops1:
        rcr     word ptr [act_mem_cards],#1  ; is this card present?
        jb      par_ops1_test
        br      par_nmi

par_ops1_test:
        call    parity_reset            ; clear the parity error latches
        mov     al,#0                   ; provoke errors in all OPS cards
        out     #OPS_PER0,al
        out     #OPS_PER1,al
        out     #OPS_PER2,al
        out     #OPS_PER3,al
        mov     ax,#0x2000              ; read a word in OPS 1
        mov     es,ax
        seg     es
        cmp     di,[0]
        mov     cx,#4                   ; search for the PER that shows the error
        xor     dx,dx
        lea     bx,[per_ports]

par_ops1_loop:
        seg     cs
        mov     dl,[bx]
        in      al,dx
        test    al,#8                   ; card present?
        jne     par_ops1_present
        inc     bx
        loop    par_ops1_loop
        or      si,#w_4                 ; not found
        mov     dl,#0x3f                ; PER unknown
        jmp     par_ops1_done
        nop                             ; padding: the assembler had reserved a long jump

par_ops1_present:
        not     al
        test    al,#3                   ; error latched?
        jne     par_ops1_done
        inc     bx
        loop    par_ops1_loop
        or      si,#w_4
        mov     dl,#0x3f

par_ops1_done:
        mov     al,#1                   ; normal mode
        out     #OPS_PER0,al
        out     #OPS_PER1,al
        out     #OPS_PER2,al
        out     #OPS_PER3,al
        mov     [act_bad_banks],si
        mov     [act_per_ops1],dl
        rcr     word ptr [act_mem_cards],#1  ; next OPS?
        jb      par_ops2_test
        br      par_nmi

par_ops2_test:
        call    parity_reset            ; clear the parity error latches
        mov     al,#0
        out     #OPS_PER0,al
        out     #OPS_PER1,al
        out     #OPS_PER2,al
        out     #OPS_PER3,al
        mov     ax,#0x6000              ; read a word in OPS 2
        mov     es,ax
        seg     es
        cmp     di,[0]
        mov     cx,#4
        xor     dx,dx
        lea     bx,[per_ports]

par_ops2_loop:
        seg     cs
        mov     dl,[bx]
        in      al,dx
        test    al,#8
        jne     par_ops2_present
        inc     bx
        loop    par_ops2_loop
        or      si,#w_10
        mov     dl,#0x3f
        jmp     par_ops2_done
        nop                             ; padding: the assembler had reserved a long jump

par_ops2_present:
        not     al
        test    al,#3
        jne     par_ops2_done
        inc     bx
        loop    par_ops2_loop
        or      si,#w_10
        mov     dl,#0x3f

par_ops2_done:
        mov     al,#1
        out     #OPS_PER0,al
        out     #OPS_PER1,al
        out     #OPS_PER2,al
        out     #OPS_PER3,al
        mov     [act_bad_banks],si
        mov     [act_per_ops2],dl
        rcr     word ptr [act_mem_cards],#1  ; is this card present?
        jb      par_ops3_test
        jmp     par_nmi
        nop                             ; padding: the assembler had reserved a long jump

par_ops3_test:
        call    parity_reset            ; clear the parity error latches
        mov     al,#0
        out     #OPS_PER0,al
        out     #OPS_PER1,al
        out     #OPS_PER2,al
        out     #OPS_PER3,al
        mov     ax,#0xa000              ; read a word in OPS 3
        mov     es,ax
        seg     es
        cmp     di,[0]
        mov     cx,#4
        xor     dx,dx
        lea     bx,[per_ports]

par_ops3_loop:
        seg     cs
        mov     dl,[bx]
        in      al,dx
        test    al,#8
        jne     par_ops3_present
        inc     bx
        loop    par_ops3_loop
        or      si,#w_40
        mov     dl,#0x3f
        jmp     par_ops3_done
        nop                             ; padding: the assembler had reserved a long jump

par_ops3_present:
        not     al
        test    al,#3
        jne     par_ops3_done
        inc     bx
        loop    par_ops3_loop
        or      si,#w_40
        mov     dl,#0x3f

par_ops3_done:
        mov     al,#1
        out     #OPS_PER0,al
        out     #OPS_PER1,al
        out     #OPS_PER2,al
        out     #OPS_PER3,al
        mov     [act_bad_banks],si
        mov     [act_per_ops3],dl

par_nmi:
        xor     ax,ax                   ; part 3: vector 2 (NMI)
        mov     es,ax
        mov     di,#8
        mov     bx,#isr_nmi_test
        nop
        seg     es
        mov     [di],bx
        seg     es
        mov     [di+2],cs
        call    parity_reset            ; clear the parity error latches
        pop     word ptr [act_mem_cards]
        push    word ptr [act_mem_cards]
        rcr     word ptr [act_mem_cards],#1  ; is this card present?
        cmp     byte ptr [act_zps_found],#0xff
        jne     par_nmi_ops1
        in      al,#PPI_A               ; are the latches of the ZPS clear?
        not     al
        test    al,#0xc0
        je      par_nmi_zps
        lea     ax,[msg_zps_reset]      ; no: NMI would come at once
        push    ax
        call    act_print
        mov     byte ptr [act_total],#0

par_nmi_zps:
        xor     dx,dx
        xor     bx,bx
        mov     es,bx
        mov     bx,#0x0400
        seg     es
        mov     byte ptr [bx],#0x0f
        seg     es
        mov     byte ptr [bx],#0x0f
        mov     ax,#0x1000
        mov     es,ax
        call    nmi_enable              ; allow NMI
        seg     es                      ; read: NMI, the interrupt routine sets DL = FF
        cmp     di,[0]
        nop
        nop
        cmp     dl,#0xff
        je      par_nmi_zps_normal
        or      si,#w_2                 ; no NMI

par_nmi_zps_normal:
        xor     bx,bx
        mov     es,bx
        mov     bx,#0x0400
        seg     es
        mov     byte ptr [bx],#0
        seg     es
        mov     byte ptr [bx],#0x0e
        mov     al,#0x0e                ; PC7 = 0: NMI disabled
        out     #PPI_CTL,al
        mov     [act_bad_banks],si
        push    ax                      ; short delay
        push    ax
        push    ax
        pop     ax
        pop     ax
        pop     ax

par_nmi_ops1:
        rcr     word ptr [act_mem_cards],#1  ; is this card present?
        jb      par_nmi_ops1_test
        br      par_results

par_nmi_ops1_test:
        call    parity_reset            ; clear the parity error latches
        lea     bx,[act_per_ops1]
        xor     dx,dx
        mov     dl,[bx]
        in      al,dx                   ; PER of the card after the reset
        cmp     al,#0x0f                ; 0F = no error
        je      par_nmi_ops1_go
        lea     ax,[msg_per_reset]      ; the reset does not work
        push    ax
        call    act_print
        mov     byte ptr [act_total],#0

par_nmi_ops1_go:
        xor     dx,dx
        mov     al,#0                   ; provoke errors
        out     #OPS_PER0,al
        out     #OPS_PER1,al
        out     #OPS_PER2,al
        out     #OPS_PER3,al
        mov     ax,#0x2000
        mov     es,ax
        call    nmi_enable
        seg     es
        cmp     di,[0]
        nop
        nop
        cmp     dl,#0xff
        je      par_nmi_ops1_end
        or      si,#w_8                 ; no NMI

par_nmi_ops1_end:
        mov     al,#1
        out     #OPS_PER0,al
        out     #OPS_PER1,al
        out     #OPS_PER2,al
        out     #OPS_PER3,al
        mov     al,#0x0e                ; clear PC7: NMI disabled
        out     #PPI_CTL,al
        mov     [act_bad_banks],si
        push    ax
        push    ax
        push    ax
        pop     ax
        pop     ax
        pop     ax
        rcr     word ptr [act_mem_cards],#1  ; is this card present?
        jb      par_nmi_ops2_test
        br      par_results

par_nmi_ops2_test:
        call    parity_reset            ; clear the parity error latches
        lea     bx,[act_per_ops2]
        xor     dx,dx
        mov     dl,[bx]
        in      al,dx
        cmp     al,#0x0f
        je      par_nmi_ops2_go
        lea     ax,[msg_per_reset]      ; "Error OPS:  Reset PER impossible"
        push    ax
        call    act_print
        mov     byte ptr [act_total],#0

par_nmi_ops2_go:
        xor     dx,dx
        mov     al,#0
        out     #OPS_PER0,al
        out     #OPS_PER1,al
        out     #OPS_PER2,al
        out     #OPS_PER3,al
        mov     ax,#0x6000
        mov     es,ax
        call    nmi_enable
        seg     es
        cmp     di,[0]
        nop
        nop
        cmp     dl,#0xff
        je      par_nmi_ops2_end
        or      si,#w_20

par_nmi_ops2_end:
        mov     al,#1
        out     #OPS_PER0,al
        out     #OPS_PER1,al
        out     #OPS_PER2,al
        out     #OPS_PER3,al
        mov     al,#0x0e                ; clear PC7: NMI disabled
        out     #PPI_CTL,al
        mov     [act_bad_banks],si
        push    ax
        push    ax
        push    ax
        pop     ax
        pop     ax
        pop     ax
        rcr     word ptr [act_mem_cards],#1  ; is this card present?
        jb      par_nmi_ops3_test
        jmp     par_results
        nop                             ; padding: the assembler had reserved a long jump

par_nmi_ops3_test:
        call    parity_reset            ; clear the parity error latches
        lea     bx,[act_per_ops3]
        xor     dx,dx
        mov     dl,[bx]
        in      al,dx
        cmp     al,#0x0f
        je      par_nmi_ops3_go
        lea     ax,[msg_per_reset]      ; "Error OPS:  Reset PER impossible"
        push    ax
        call    act_print
        mov     byte ptr [act_total],#0

par_nmi_ops3_go:
        xor     dx,dx
        mov     al,#0
        out     #OPS_PER0,al
        out     #OPS_PER1,al
        out     #OPS_PER2,al
        out     #OPS_PER3,al
        mov     ax,#0xa000
        mov     es,ax
        call    nmi_enable
        seg     es
        cmp     di,[0]
        nop
        nop
        cmp     dl,#0xff
        je      par_nmi_ops3_end
        or      si,#0x80

par_nmi_ops3_end:
        mov     al,#1
        out     #OPS_PER0,al
        out     #OPS_PER1,al
        out     #OPS_PER2,al
        out     #OPS_PER3,al
        mov     al,#0x0e                ; clear PC7: NMI disabled
        out     #PPI_CTL,al
        mov     [act_bad_banks],si
        push    ax
        push    ax
        push    ax
        pop     ax
        pop     ax
        pop     ax

par_results:
        pop     word ptr [act_mem_cards]  ; print parts 2 and 3
        push    word ptr [act_mem_cards]
        rcr     word ptr [act_mem_cards],#1  ; is this card present?
        jb      par_result_zps
        rcr     word ptr [act_bad_banks],#1  ; skip the bits of the ZPS
        rcr     word ptr [act_bad_banks],#1  ; next result bit: 1 = error
        jmp     par_result_ops
        nop                             ; padding: the assembler had reserved a long jump

par_result_zps:
        lea     ax,[msg_zps]            ; "ZPS"
        push    ax
        call    act_print
        lea     ax,[msg_col16]
        push    ax
        call    act_print
        push    ds
        lea     ax,[act_result]
        push    ax
        call    par_dots_zps
        call    act_status              ; print GO or NOGO

par_result_ops:
        xor     dx,dx
        lea     bx,[act_per_ops1]
        push    bx

par_result_loop:
        rcr     word ptr [act_mem_cards],#1  ; is this card present?
        jnb     par_result_end
        lea     ax,[msg_ops_per]        ; "OPS PER"
        push    ax
        call    act_print
        pop     bx
        mov     al,[bx]                 ; address of the PER
        inc     bx
        push    bx
        cmp     al,#0x3f
        je      par_per_unknown
        call    put_hex8                ; print AL hexadecimal
        jmp     par_result_dots
        nop                             ; padding: the assembler had reserved a long jump

par_per_unknown:
        lea     di,[msg_unknown]        ; "??"
        call    put_text

par_result_dots:
        add     byte ptr [act_column],#2
        lea     ax,[msg_col16]
        push    ax
        call    act_print
        push    ds
        lea     ax,[act_result]
        push    ax
        call    par_dots_ops
        call    act_status              ; print GO or NOGO
        jmp     par_result_loop

par_result_end:
        pop     bx
        pop     word ptr [act_mem_cards]
        pop     word ptr [act_mem_cards]
        call    par_same_address        ; two cards with the same address?
        pop     word ptr [act_ram_end]
        pop     word ptr [act_bad_banks]
        pop     bp
        ret

;------------------------------------------------------------------------------
; Print 5 dots for part 1
;------------------------------------------------------------------------------
par_dots5:
        push    bp
        mov     bp,sp
        les     bx,[bp+4]
        seg     es
        mov     byte ptr [bx],#0xff
        seg     es
        mov     word ptr [bx+1],#msg_go ; "GO"
        seg     es
        mov     [bx+3],ax
        rcr     byte ptr [act_bits],#1  ; next result bit: 1 = error
        call    par_dot5
        rcr     byte ptr [act_bits],#1  ; next result bit: 1 = error
        call    par_dot5
        rcr     byte ptr [act_bits],#1  ; next result bit: 1 = error
        call    par_dot5
        rcr     byte ptr [act_bits],#1  ; next result bit: 1 = error
        call    par_dot5
        rcr     byte ptr [act_bits],#1  ; next result bit: 1 = error
        call    par_dot5
        pop     bp
        ret     #4

;------------------------------------------------------------------------------
; One dot, or "?" and NOGO if CF = 1
;------------------------------------------------------------------------------
par_dot5:
        jb      par_dot5_bad
        lea     ax,[msg_dot_blank]      ; "."
        push    ax
        call    act_print
        jmp     par_dot5_end
        nop                             ; padding: the assembler had reserved a long jump

par_dot5_bad:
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

par_dot5_end:
        ret

;------------------------------------------------------------------------------
; Print two dots for the ZPS
;------------------------------------------------------------------------------
par_dots_zps:
        push    bp
        mov     bp,sp
        les     bx,[bp+4]
        seg     es
        mov     byte ptr [bx],#0xff
        seg     es
        mov     word ptr [bx+1],#msg_go ; "GO"
        seg     es
        mov     [bx+3],ax
        rcr     word ptr [act_bad_banks],#1  ; next result bit: 1 = error
        call    par_dot_zps
        rcr     word ptr [act_bad_banks],#1  ; next result bit: 1 = error
        call    par_dot_zps
        pop     bp
        ret     #4

;------------------------------------------------------------------------------
; One dot, or "?" and NOGO if CF = 1
;------------------------------------------------------------------------------
par_dot_zps:
        jb      par_dot_zps_bad
        lea     ax,[msg_dot_blank]      ; "."
        push    ax
        call    act_print
        jmp     par_dot_zps_end
        nop                             ; padding: the assembler had reserved a long jump

par_dot_zps_bad:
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

par_dot_zps_end:
        ret

;------------------------------------------------------------------------------
; Print two dots for an OPS
;------------------------------------------------------------------------------
par_dots_ops:
        push    bp
        mov     bp,sp
        les     bx,[bp+4]
        seg     es
        mov     byte ptr [bx],#0xff
        seg     es
        mov     word ptr [bx+1],#msg_go ; "GO"
        seg     es
        mov     [bx+3],ax
        rcr     word ptr [act_bad_banks],#1  ; next result bit: 1 = error
        call    par_dot_ops
        rcr     word ptr [act_bad_banks],#1  ; next result bit: 1 = error
        call    par_dot_ops
        pop     bp
        ret     #4

;------------------------------------------------------------------------------
; One dot, or "?" and NOGO if CF = 1
;------------------------------------------------------------------------------
par_dot_ops:
        jb      par_dot_ops_bad
        lea     ax,[msg_dot_blank]      ; "."
        push    ax
        call    act_print
        jmp     par_dot_ops_end
        nop                             ; padding: the assembler had reserved a long jump

par_dot_ops_bad:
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

par_dot_ops_end:
        ret

;------------------------------------------------------------------------------
; NMI routine during the parity test: only a mark in DL
;------------------------------------------------------------------------------
isr_nmi_test:
        mov     dl,#0xff
        iret

;------------------------------------------------------------------------------
; Have two OPS cards got the same PER address?
; If the PER of OPS 1 and OPS 2 are both unknown (3F), this message appears,
; too.
;------------------------------------------------------------------------------
par_same_address:
        push    word ptr [act_mem_cards]
        and     word ptr [act_mem_cards],#0xfe  ; without ZPS
        test    word ptr [act_mem_cards],#0x0e  ; no OPS
        je      par_same_end
        mov     al,[act_per_ops1]
        cmp     al,[act_per_ops2]
        je      par_same_found
        cmp     word ptr [act_mem_cards],#0x0e  ; third OPS?
        jne     par_same_end
        cmp     al,[act_per_ops3]
        je      par_same_found
        mov     cl,[act_per_ops2]
        cmp     cl,[act_per_ops3]
        je      par_same_found
        jmp     par_same_end
        nop                             ; padding: the assembler had reserved a long jump

par_same_found:
        lea     ax,[msg_per_same]       ; "Error OPS:  PER with same address detected"
        push    ax
        call    act_print
        mov     byte ptr [act_total],#0

par_same_end:
        pop     word ptr [act_mem_cards]
        ret
