;==============================================================================
; act_ram.s - ACT: RAM configuration and RAM test result
;
; A7100 monitor/ACT ROM V1.1 (ZVE K2771.10), offset 0x4197 of segment F800
;==============================================================================
        .byte   0xff

;------------------------------------------------------------------------------
; Constants of the RAM test
;------------------------------------------------------------------------------
ram_timer_count:
        .word   0xffff                  ; count for timer 0

ram_seg_zps:
        .word   0x1000                  ; segment inside a ZPS card (10000)

ram_seg_ops:
        .word   0x2000                  ; segment inside the first OPS card (20000)

ver_act_ram:
        .ascii  "86-09-10 2760-01-56AC106"

;------------------------------------------------------------------------------
; RAM test, second part: which cards are there?
; A ZPS card (dual port RAM, 128 KByte) is found by its shorter access time
; and always starts at 00000. Up to 3 OPS cards with 256 KByte each follow
; without a gap (with ZPS from 20000, 60000 and A0000, without from 00000,
; 40000 and 80000; 896 KByte at most). The A7100 normally has no ZPS.
; The size found by act_init must fit to this, otherwise "Bad RAM" and abort.
; Then the result of each card is printed.
;------------------------------------------------------------------------------
ram_test:
        push    bp
        mov     bp,sp
        push    word ptr [act_bad_banks]
        push    word ptr [act_ram_end]
        call    ram_speed               ; measure the speed: is there a ZPS?
        mov     word ptr [act_mem_cards],#0
        push    word ptr [act_ram_end]
        and     word ptr [act_ram_end],#0x1fff  ; size must be a multiple of 128 KByte
        cmp     word ptr [act_ram_end],#0
        pop     word ptr [act_ram_end]
        je      ram_config
        jmp     ram_config_bad
        nop                             ; padding: the assembler had reserved a long jump

ram_config:
        mov     cx,#3                   ; number of possible cards
        push    word ptr [act_ram_end]
        cmp     byte ptr [act_zps_found],#0xff
        jne     ram_config_ops          ; no ZPS
        inc     cx                      ; one more turn for the ZPS

ram_config_zps:
        cmp     word ptr [act_ram_end],#0x2000
        je      ram_config_zps_ok       ; 128 KByte + n * 256 KByte
        sub     word ptr [act_ram_end],#0x4000
        loop    ram_config_zps
        pop     word ptr [act_ram_end]
        jmp     ram_config_bad
        nop                             ; padding: the assembler had reserved a long jump

ram_config_ops:
        cmp     word ptr [act_ram_end],#0x4000
        je      ram_config_ok           ; n * 256 KByte
        sub     word ptr [act_ram_end],#0x4000
        loop    ram_config_ops
        pop     word ptr [act_ram_end]

ram_config_bad:
        lea     ax,[msg_bad_ram]        ; "Bad RAM (SIZE,FREQUENCY) or bad CPU (FREQUEN..."
        push    ax
        call    act_print
        pop     word ptr [act_ram_end]
        pop     word ptr [act_bad_banks]
        br      main_abort

ram_config_zps_ok:
        pop     word ptr [act_ram_end]
        inc     word ptr [act_mem_cards]  ; bit 0: ZPS
        sub     word ptr [act_ram_end],#0x2000  ; without ZPS

ram_config_ok:
        cmp     byte ptr [act_zps_found],#0xff  ; in this case the value is still on the stack
        je      ram_count_1
        pop     word ptr [act_ram_end]

ram_count_1:
        cmp     word ptr [act_ram_end],#0x4000  ; size of the OPS cards
        jne     ram_count_2
        add     word ptr [act_mem_cards],#2  ; OPS 1

ram_count_2:
        cmp     word ptr [act_ram_end],#0x8000
        jne     ram_count_3
        add     word ptr [act_mem_cards],#6  ; OPS 1 and 2

ram_count_3:
        cmp     word ptr [act_ram_end],#0xc000
        jne     ram_print
        add     word ptr [act_mem_cards],#0x0e  ; OPS 1, 2 and 3

ram_print:
        push    word ptr [act_mem_cards]
        mov     word ptr [act_ram_end],#0  ; now used as end address of the cards
        rcr     word ptr [act_mem_cards],#1  ; ZPS?
        jb      ram_print_zps
        rcr     word ptr [act_bad_banks],#1  ; skip the bit of the lower 128 KByte
        jmp     ram_print_ops
        nop                             ; padding: the assembler had reserved a long jump

ram_print_zps:
        add     word ptr [act_ram_end],#0x2000
        lea     ax,[msg_zps_le]         ; "ZPS <="
        push    ax
        call    act_print
        mov     ax,[act_ram_end]        ; end of the card in KByte
        mov     cl,#6
        shr     ax,cl
        call    put_dec                 ; print AX decimal
        lea     ax,[msg_k]              ; "K"
        push    ax
        call    act_print
        add     byte ptr [act_column],#3  ; column behind the number
        lea     ax,[msg_col16]
        push    ax
        call    act_print
        push    ds
        lea     ax,[act_result]
        push    ax
        call    zps_result
        call    act_status              ; print GO or NOGO

ram_print_ops:
        rcr     word ptr [act_mem_cards],#1  ; next OPS?
        jnb     ram_test_end
        add     word ptr [act_ram_end],#0x4000  ; 256 KByte more
        lea     ax,[msg_ops_le]         ; "OPS <="
        push    ax
        call    act_print
        mov     ax,[act_ram_end]
        mov     cl,#6
        shr     ax,cl
        call    put_dec                 ; print AX decimal
        lea     ax,[msg_k]              ; "K"
        push    ax
        call    act_print
        add     byte ptr [act_column],#3
        lea     ax,[msg_col16]
        push    ax
        call    act_print
        push    ds
        lea     ax,[act_result]
        push    ax
        call    ops_result
        call    act_status              ; print GO or NOGO
        jmp     ram_print_ops

ram_test_end:
        pop     word ptr [act_mem_cards]  ; size and results back
        pop     word ptr [act_ram_end]
        pop     word ptr [act_bad_banks]
        pop     bp
        ret

;------------------------------------------------------------------------------
; One dot for the ZPS: bit 0 of act_bad_banks
;------------------------------------------------------------------------------
zps_result:
        push    bp
        mov     bp,sp
        les     bx,[bp+4]
        seg     es
        mov     byte ptr [bx],#0xff
        seg     es
        mov     word ptr [bx+1],#msg_go ; "GO"
        seg     es
        mov     [bx+3],ax
        rcr     word ptr [act_bad_banks],#1  ; 128 KByte
        jb      zps_result_bad
        lea     ax,[msg_dot_blank]      ; "."
        push    ax
        call    act_print
        jmp     zps_result_end
        nop                             ; padding: the assembler had reserved a long jump

zps_result_bad:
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

zps_result_end:
        pop     bp
        ret     #4

;------------------------------------------------------------------------------
; Two dots for an OPS: two banks with 128 KByte
;------------------------------------------------------------------------------
ops_result:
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
        call    ops_dot
        rcr     word ptr [act_bad_banks],#1  ; next result bit: 1 = error
        call    ops_dot
        pop     bp
        ret     #4

;------------------------------------------------------------------------------
; One dot, or "?" and NOGO if CF = 1
;------------------------------------------------------------------------------
ops_dot:
        jb      ops_dot_bad
        lea     ax,[msg_dot_blank]      ; "."
        push    ax
        call    act_print
        jmp     ops_dot_end
        nop                             ; padding: the assembler had reserved a long jump

ops_dot_bad:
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

ops_dot_end:
        ret

;------------------------------------------------------------------------------
; Measure the speed of the RAM in both segments during one period of timer 0
; A ZPS on its own connector is faster than an OPS on the system bus:
; difference of more than 15 loops = ZPS found. Without ZPS both segments are
; in OPS 1, so the times are equal.
;------------------------------------------------------------------------------
ram_speed:
        push    bp
        mov     bp,sp
        xor     ax,ax
        mov     es,ax
        mov     bx,#0x80
        lea     ax,[isr_speed]          ; own routine for vector 22H (timer 0)
        seg     es
        mov     [bx+8],ax
        seg     es
        mov     [bx+10],cs
        in      al,#PIC_DATA            ; enable IR2
        and     al,#0xfb
        out     #PIC_DATA,al
        seg     cs                      ; segment 1000
        mov     es,[ram_seg_zps]
        xor     ax,ax
        mov     [act_speed_ref],ax
        mov     [act_timer_flag],al
        call    speed_start             ; start the timer
        nop

speed_loop_1:
        seg     es
        mov     ax,[0]
        seg     es
        cmp     ax,[0]
        inc     word ptr [act_speed_ref]
        mov     al,[act_timer_flag]
        cmp     al,#0xff                ; time over?
        je      speed_part_2
        jmp     speed_loop_1

speed_part_2:
        mov     al,#0x20                ; EOI
        out     #PIC_CMD,al
        seg     cs                      ; segment 2000
        mov     es,[ram_seg_ops]
        xor     ax,ax
        mov     [act_speed],ax
        mov     [act_timer_flag],al
        call    speed_start

speed_loop_2:
        seg     es
        mov     ax,[0]
        seg     es
        cmp     ax,[0]
        inc     word ptr [act_speed]
        mov     al,[act_timer_flag]
        cmp     al,#0xff
        je      speed_compare
        jmp     speed_loop_2

speed_compare:
        mov     al,#0x20                ; end of interrupt
        out     #PIC_CMD,al
        in      al,#PIC_DATA            ; disable IR2
        or      al,#4
        out     #PIC_DATA,al
        mov     ax,[act_speed_ref]
        mov     dx,[act_speed]
        sub     ax,dx
        cmp     ax,#0x0f                ; signed comparison
        jg      speed_zps
        mov     al,#0
        mov     byte ptr [act_zps_found],#0
        jmp     speed_end
        nop                             ; padding: the assembler had reserved a long jump

speed_zps:
        mov     al,#0xff                ; ZPS found
        mov     byte ptr [act_zps_found],#0xff

speed_end:
        pop     bp
        ret

;------------------------------------------------------------------------------
; Start timer 0 with the count ram_timer_count
;------------------------------------------------------------------------------
speed_start:
        push    bp
        mov     bp,sp
        mov     al,#0x30                ; counter 0, mode 0
        out     #PIT_CTL,al
        seg     cs
        mov     ax,[ram_timer_count]
        out     #PIT_CNT0,al
        mov     al,ah
        out     #PIT_CNT0,al
        pop     bp
        ret

;------------------------------------------------------------------------------
; Interrupt of timer 0 during the speed measurement
;------------------------------------------------------------------------------
isr_speed:
        push    ax
        mov     ax,#0xff
        mov     byte ptr [act_timer_flag],#0xff
        pop     ax
        iret
