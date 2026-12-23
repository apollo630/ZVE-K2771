;==============================================================================
; mon_init.s - hardware initialisation
;
; A7100 monitor/ACT ROM V1.1 (ZVE K2771.10), offset 0x1703 of segment F800
;==============================================================================

;------------------------------------------------------------------------------
; Initialise the hardware and find the console
; Coprocessor, PIT, PIC, the vectors 0-4 and 20H-27H, PPI and USART.
; Afterwards the console is searched: first a host computer at the parallel
; port, then a terminal at the serial port. The ACT calls this routine, too.
;------------------------------------------------------------------------------
init_hw:
        fninit
        xor     ax,ax
        mov     [rep_count],ax
        fnstcw  [rep_count]             ; control word of the coprocessor; stays 0 without an 8087
        or      ax,[rep_count]
        mov     al,#0
        je      init_npx_flags
        or      al,#3                   ; bits 0 and 1: coprocessor present

init_npx_flags:
        mov     byte ptr [lp_echo],#0
        mov     [npx_flags],al
        mov     word ptr [npx_size],#0x10
        seg     cs
        cmp     byte ptr [cfg_has_usart],#0
        je      init_pic
        seg     cs
        mov     dx,[cfg_pit_ctl]
        seg     cs
        mov     al,[cfg_pit_mode0]
        out     dx,al                   ; counter 0: mode 0
        seg     cs
        mov     al,[cfg_pit_mode1]
        out     dx,al                   ; counter 1: mode 0

init_pic:
        seg     cs
        cmp     byte ptr [cfg_has_pic],#0
        je      init_vectors
        seg     cs
        mov     dx,[cfg_pic_cmd]
        seg     cs
        mov     al,[cfg_icw1]
        out     dx,al
        seg     cs
        mov     dx,[cfg_pic_data]
        seg     cs
        mov     al,[cfg_icw2]
        out     dx,al                   ; ICW2 (single PIC: no ICW3)
        seg     cs
        mov     al,[cfg_icw4]
        out     dx,al                   ; ICW4
        seg     cs
        mov     al,[cfg_pic_mask]
        out     dx,al                   ; mask: only BREAK
        ; Interrupts 20H to 27H: pic_int
        mov     di,#0x80
        mov     cx,#8

init_pic_vector:
        mov     word ptr [di],#pic_int
        add     di,#2
        mov     [di],cs
        add     di,#2
        loop    init_pic_vector

init_vectors:
        mov     word ptr [0],#int0_divide  ; interrupt 0
        mov     [0x0002],cs
        mov     word ptr [0x0004],#int1_step  ; interrupt 1
        mov     [0x0006],cs
        mov     word ptr [0x0008],#int2_nmi  ; interrupt 2
        mov     [0x000a],cs
        mov     word ptr [0x000c],#int3_break  ; interrupt 3
        mov     [0x000e],cs
        mov     word ptr [0x0010],#int4_overflow  ; interrupt 4
        mov     [0x0012],cs
        mov     cx,#6                   ; 6 words: no routines for U, V, W
        mov     di,#user_vec_u
        seg     cs
        mov     es,[mon_dseg]
        xor     ax,ax
        rep
        stosw
        mov     si,#line_buf
        mov     [line_ptr],si
        mov     byte ptr [si],#0x0d     ; empty command line
        mov     di,#0
        mov     byte ptr [di+bp_type],#0
        mov     byte ptr [step_flags],#0
        mov     byte ptr [loop_level],#0
        seg     cs
        cmp     byte ptr [cfg_has_ppi],#0
        je      init_usart
        seg     cs
        mov     dx,[cfg_ppi_ctl]
        seg     cs
        mov     al,[cfg_ppi_mode]
        out     dx,al                   ; mode word
        seg     cs
        mov     al,[cfg_ppi_init]
        out     dx,al                   ; PC4

init_usart:
        seg     cs
        cmp     byte ptr [cfg_has_usart],#0
        je      init_console
        seg     cs
        mov     dx,[cfg_usart_ctl]
        ; Reset the USART: four zeros, then command 40H, whatever state it was in
        mov     al,#0
        mov     cx,#4

init_usart_zero:
        out     dx,al
        mul     al,al                   ; MUL as delay for the recovery time of the USART
        mul     al,al
        loop    init_usart_zero
        mov     al,#0x80
        out     dx,al
        mul     al,al
        mul     al,al
        mov     al,#0x40
        out     dx,al                   ; internal reset
        mul     al,al
        mul     al,al
        seg     cs
        mov     al,[cfg_usart_mode]
        out     dx,al                   ; mode
        seg     cs
        mov     dx,[cfg_pit_ctl]
        seg     cs
        mov     al,[cfg_pit_mode2]
        out     dx,al                   ; counter 2: baud rate

init_console:
        mov     byte ptr [con_serial],#0
        seg     cs
        cmp     byte ptr [cfg_has_ppi],#0
        je      init_no_host
        seg     cs
        mov     dx,[cfg_ppi_c]
        in      al,dx
        test    al,#0x80                ; PC7 of the PPI set? Printer port idle
        je      init_host_wait
        mov     al,#0xaa                ; AA = request for a host at the parallel port
        seg     cs
        mov     dx,[cfg_ppi_a]
        out     dx,al

init_host_wait:
        mov     ax,#0x0a                ; 10 ms
        call    delay_ms                ; delay, AX = milliseconds
        call    host_ready
        je      init_no_host
        call    get_host
        cmp     al,#0xab                ; answer AB: host at the parallel port
        jne     init_no_host
        mov     byte ptr [mon_flags],#1
        ret

init_no_host:
        seg     cs
        cmp     byte ptr [cfg_has_usart],#0
        je      init_to_retry
        seg     cs
        mov     dx,[cfg_usart_ctl]
        seg     cs
        mov     al,[cfg_usart_cmd]
        out     dx,al                   ; command word
        seg     cs
        cmp     word ptr [cfg_baud],#0  ; fixed baud rate?
        je      init_autobaud
        seg     cs                      ; the A7100 uses this case: 9600 baud
        mov     bx,[cfg_baud_cnt]
        br      init_set_baud

        ; Detect the baud rate from the characters typed
init_autobaud:
        seg     cs
        mov     dx,[cfg_pit_cnt2]
        seg     cs
        mov     bx,[cfg_auto_cnt]
        mov     al,bl
        out     dx,al                   ; low byte
        mov     al,bh
        out     dx,al                   ; high byte
        seg     cs
        mov     dx,[cfg_usart_data]
        seg     cs
        cmp     byte ptr [cfg_has_abs],#0
        je      init_send_aa
        seg     cs
        mov     dx,[cfg_abs_data]
        mov     al,#0x2a                ; "*" on the screen
        jmp     init_send_char

init_send_aa:
        mov     al,#0xaa                ; AAH to the serial line

init_send_char:
        out     dx,al
        mov     cx,#0x01f4              ; 500 ms

init_wait_answer:
        mov     ax,#1
        call    delay_ms                ; delay, AX = milliseconds
        call    usart_ready
        jne     init_answer
        loop    init_wait_answer
        br      init_hw                 ; nothing received: start again

init_answer:
        call    get_usart
        cmp     al,#0xac                ; AC: a host at the serial port
        jne     init_1200
        mov     byte ptr [con_serial],#0xff  ; console = host at the serial port
        mov     byte ptr [mon_flags],#0
        ret

init_to_retry:
        jmp     init_retry
        nop                             ; padding: the assembler had reserved a long jump

init_1200:
        cmp     al,#0x80                ; "U" with 1200 baud looks like 80H
        jne     init_compare
        seg     cs
        mov     bx,[cfg_1200_cnt]
        jmp     init_set_baud

init_compare:
        and     al,#0x7f                ; without parity
        mov     cx,#3
        mov     si,#baud_codes          ; "Ufx"

init_compare_loop:
        seg     cs
        cmp     al,[si]
        je      init_set_baud
        shl     bx,#1                   ; half the baud rate
        inc     si
        loop    init_compare_loop
        shl     bx,#1                   ; none of them: try 1200 baud and below
        mov     al,bl
        seg     cs
        mov     dx,[cfg_pit_cnt2]
        out     dx,al
        mov     al,bh
        out     dx,al
        mov     ax,#0x78                ; 120 ms
        call    delay_ms                ; delay, AX = milliseconds
        seg     cs                      ; discard the character
        mov     dx,[cfg_usart_data]
        in      al,dx
        mov     cx,#0x03e8              ; 1000 ms

init_wait_second:
        mov     ax,#1
        call    delay_ms                ; delay, AX = milliseconds
        call    usart_ready
        jne     init_second
        loop    init_wait_second
        br      init_hw

init_second:
        call    get_usart
        and     al,#0x7f
        mov     si,#baud_codes          ; "Ufx"
        mov     cx,#3

init_second_loop:
        seg     cs
        cmp     al,[si]
        je      init_set_baud
        shl     bx,#1
        inc     si
        loop    init_second_loop
        br      init_hw

        ; Baud rate found, BX = value for counter 2
init_set_baud:
        seg     cs
        mov     dx,[cfg_pit_cnt2]
        mov     al,bl
        out     dx,al
        mov     al,bh
        out     dx,al
        mov     ax,#0xc8                ; 200 ms
        call    delay_ms                ; delay, AX = milliseconds
        seg     cs                      ; discard what was received meanwhile
        mov     dx,[cfg_usart_data]
        in      al,dx
        mov     byte ptr [mon_flags],#0
        ret

init_retry:
        mov     cx,#0x0a
        call    delay_ms                ; delay, AX = milliseconds
        br      init_hw
