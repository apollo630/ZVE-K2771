;==============================================================================
; act_gen.s - ACT: GENERAL test (timers, time-out, PPI)
;
; A7100 monitor/ACT ROM V1.1 (ZVE K2771.10), offset 0x4a29 of segment F800
;==============================================================================
        .byte   0xff

ver_act_gen:
        .ascii  "86-09-10 2762-01-56AC106"

;------------------------------------------------------------------------------
; Test GENERAL: timers, time-out logic and parallel port
; 9 checks, each 10 times: timers 0, 1 and 2, time-out of a memory and an I/O
; access, PPI ports A, B (55 and AA) and C.
;------------------------------------------------------------------------------
general_test:
        push    bp
        mov     bp,sp
        les     bx,[bp+4]
        seg     es
        mov     byte ptr [bx],#0xff
        seg     es
        mov     word ptr [bx+1],#msg_go ; "GO"
        seg     es
        mov     [bx+3],ax
        cli
        mov     byte ptr [act_int_flag],#0xff
        mov     cx,#0x0a

gen_timer0:
        push    cx                      ; counter 0 runs during a loop
        mov     cx,#0x2000
        mov     al,#0x30                ; counter 0, mode 0, low and high byte
        out     #PIT_CTL,al
        mov     al,#0
        out     #PIT_CNT0,al
        out     #PIT_CNT0,al
        nop

gen_timer0_loop:
        loop    gen_timer0_loop
        mov     al,#0                   ; latch command
        out     #PIT_CTL,al
        in      al,#PIT_CNT0
        in      al,#PIT_CNT0            ; high byte
        mov     [act_count0],al
        push    ax
        mov     al,#0x30                ; stop the timer
        out     #PIT_CTL,al
        pop     ax
        mov     cl,#0x4e                ; allowed: 4E to 6E, nominal value 5E
        mov     dl,#0x5e
        cmp     al,cl
        nop
        jb      gen_timer0_bad
        mov     cl,#0x6e
        cmp     al,cl
        ja      gen_timer0_bad
        pop     cx
        dec     cx
        cmp     cx,#0
        je      gen_timer0_dot
        jmp     gen_timer0

gen_timer0_bad:
        mov     byte ptr [act_int_flag],#0
        pop     cx

gen_timer0_dot:
        call    gen_dot                 ; print the result of this check
        cli
        mov     byte ptr [act_int_flag],#0xff
        mov     cx,#0x0a

gen_timer1:
        push    cx                      ; counter 1 with a slower clock
        mov     cx,#0x2000
        mov     al,#0x70                ; counter 1, mode 0, low and high byte
        out     #PIT_CTL,al
        mov     al,#0
        out     #PIT_CNT1,al
        out     #PIT_CNT1,al
        nop

gen_timer1_loop:
        loop    gen_timer1_loop
        mov     al,#0x40                ; latch the value of counter 1
        out     #PIT_CTL,al
        in      al,#PIT_CNT1
        in      al,#PIT_CNT1
        mov     [act_count1],al
        push    ax
        mov     al,#0x70                ; counter 1, mode 0, low and high byte
        out     #PIT_CTL,al
        pop     ax
        mov     cl,#0xe8                ; allowed: E8 to EE, nominal value EB
        mov     dl,#0xeb
        cmp     al,cl
        nop
        jb      gen_timer1_bad
        mov     cl,#0xee
        cmp     al,cl
        ja      gen_timer1_bad
        pop     cx
        dec     cx
        cmp     cx,#0
        je      gen_timer1_dot
        jmp     gen_timer1

gen_timer1_bad:
        mov     byte ptr [act_int_flag],#0
        pop     cx

gen_timer1_dot:
        call    gen_dot                 ; print the result of this check
        cli
        mov     byte ptr [act_int_flag],#0xff
        mov     cx,#0x0a

gen_timer2:
        push    cx                      ; counter 2
        mov     cx,#0x2000
        mov     al,#0xb0                ; counter 2, mode 0, low and high byte
        out     #PIT_CTL,al
        mov     al,#0
        out     #PIT_CNT2,al
        out     #PIT_CNT2,al
        nop

gen_timer2_loop:
        loop    gen_timer2_loop
        mov     al,#0x80                ; latch the value of counter 2
        out     #PIT_CTL,al
        in      al,#PIT_CNT2
        in      al,#PIT_CNT2
        mov     [act_count2],al
        push    ax
        mov     al,#0xb0                ; counter 2, mode 0, low and high byte
        out     #PIT_CTL,al
        pop     ax
        mov     cl,#0x4e
        mov     dl,#0x5e
        cmp     al,cl
        nop
        jb      gen_timer2_bad
        mov     cl,#0x6e
        cmp     al,cl
        ja      gen_timer2_bad
        pop     cx
        dec     cx
        cmp     cx,#0
        je      gen_timer2_dot
        jmp     gen_timer2

gen_timer2_bad:
        mov     byte ptr [act_int_flag],#0
        pop     cx

gen_timer2_dot:
        call    gen_dot                 ; print the result of this check
        cli
        mov     byte ptr [act_int_flag],#0xff
        mov     cx,#0x0a

gen_memory:
        push    cx
        mov     ax,[act_ram_end]        ; first address without RAM
        mov     es,ax
        mov     al,#0x30                ; timer 0 measures the length of the access
        out     #PIT_CTL,al
        xor     ax,ax
        out     #PIT_CNT0,al
        out     #PIT_CNT0,al
        xor     bx,bx
        seg     es
        mov     ax,[bx]                 ; no READY: the time-out logic must end the access
        mov     al,#0                   ; latch the value of counter 0
        out     #PIT_CTL,al
        in      al,#PIT_CNT0
        mov     cl,al
        in      al,#PIT_CNT0
        mov     ah,al
        mov     al,cl
        mov     [act_tmo_mem],ax
        push    ax
        mov     al,#0x30                ; counter 0, mode 0, low and high byte
        out     #PIT_CTL,al
        pop     ax
        mov     dx,#0xe000              ; count down from 0: B800 to DFFF is allowed
        cmp     ax,dx
        jnb     gen_memory_bad
        mov     dx,#0xb800
        cmp     ax,dx
        jb      gen_memory_bad
        pop     cx
        dec     cx
        cmp     cx,#0
        je      gen_memory_dot
        jmp     gen_memory

gen_memory_bad:
        mov     byte ptr [act_int_flag],#0
        pop     cx

gen_memory_dot:
        call    gen_dot                 ; print the result of this check
        cli
        mov     byte ptr [act_int_flag],#0xff
        mov     cx,#0x0a

gen_io:
        push    cx
        mov     dx,#0xffff              ; port without a device
        mov     al,#0x30                ; counter 0, mode 0, low and high byte
        out     #PIT_CTL,al
        xor     ax,ax
        out     #PIT_CNT0,al
        out     #PIT_CNT0,al
        in      al,dx
        mov     al,#0                   ; latch the value of counter 0
        out     #PIT_CTL,al
        in      al,#PIT_CNT0
        mov     cl,al
        in      al,#PIT_CNT0
        mov     ah,al
        mov     al,cl
        mov     [act_tmo_io],ax
        push    ax
        mov     al,#0x30                ; counter 0, mode 0, low and high byte
        out     #PIT_CTL,al
        pop     ax
        mov     dx,#0xe000
        cmp     ax,dx
        jnb     gen_io_bad
        mov     dx,#0xb800
        cmp     ax,dx
        jb      gen_io_bad
        pop     cx
        dec     cx
        cmp     cx,#0
        je      gen_io_dot
        jmp     gen_io

gen_io_bad:
        mov     byte ptr [act_int_flag],#0
        pop     cx

gen_io_dot:
        call    gen_dot                 ; print the result of this check
        cli
        mov     byte ptr [act_int_flag],#0xff
        mov     cx,#0x0a

gen_port_a:
        push    cx
        in      al,#PPI_A               ; PA6, PA7 = 1: no parity error in the ZPS
        and     al,#0xc0
        cmp     al,#0xc0
        jne     gen_port_a_bad
        pop     cx
        dec     cx
        cmp     cx,#0
        je      gen_port_a_dot
        jmp     gen_port_a

gen_port_a_bad:
        mov     byte ptr [act_int_flag],#0
        pop     cx

gen_port_a_dot:
        call    gen_dot                 ; print the result of this check
        cli
        mov     byte ptr [act_int_flag],#0xff
        mov     cx,#0x0a

gen_port_b55:
        push    cx
        mov     al,#0x55                ; output register of port B: write and read
        out     #PPI_B,al
        in      al,#PPI_B
        cmp     al,#0x55
        jne     gen_port_b55_bad
        pop     cx
        dec     cx
        cmp     cx,#0
        je      gen_port_b55_dot
        jmp     gen_port_b55

gen_port_b55_bad:
        mov     byte ptr [act_int_flag],#0
        pop     cx

gen_port_b55_dot:
        call    gen_dot                 ; print the result of this check
        cli
        mov     byte ptr [act_int_flag],#0xff
        mov     cx,#0x0a

gen_port_baa:
        push    cx
        mov     al,#0xaa
        out     #PPI_B,al
        in      al,#PPI_B
        cmp     al,#0xaa
        jne     gen_port_baa_bad
        pop     cx
        dec     cx
        cmp     cx,#0
        je      gen_port_baa_dot
        jmp     gen_port_baa

gen_port_baa_bad:
        mov     byte ptr [act_int_flag],#0
        pop     cx

gen_port_baa_dot:
        call    gen_dot                 ; print the result of this check
        cli
        mov     byte ptr [act_int_flag],#0xff
        mov     cx,#0x0a

gen_port_c:
        push    cx
        in      al,#PPI_C               ; all bits of port C must be 0
        cmp     al,#0
        jne     gen_port_c_bad
        pop     cx
        dec     cx
        cmp     cx,#0
        je      gen_port_c_dot
        jmp     gen_port_c

gen_port_c_bad:
        mov     byte ptr [act_int_flag],#0
        pop     cx

gen_port_c_dot:
        call    gen_dot                 ; print the result of this check
        pop     bp
        ret     #4

;------------------------------------------------------------------------------
; One dot if act_int_flag is not 0, else "?" and NOGO
;------------------------------------------------------------------------------
gen_dot:
        cmp     byte ptr [act_int_flag],#0
        je      gen_dot_bad
        lea     ax,[msg_dot_blank]      ; "."
        push    ax
        call    act_print
        jmp     gen_dot_end
        nop                             ; padding: the assembler had reserved a long jump

gen_dot_bad:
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

gen_dot_end:
        ret
