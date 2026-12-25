;==============================================================================
; general.s - tests ROMCHECKSUM and GENERAL
;==============================================================================

;------------------------------------------------------------------------------
; Do the EPROMs fit to the check word at F800:7FFE? CF = 1: no
; The check is the same as in the original ROM: sums of all bytes at even and at odd addresses, folded to 8 bits.
; Out: [rom_fast] = sums of the four EPROMs
;------------------------------------------------------------------------------
rom_check:
        push    ds
        pop     es
        call    rom_sums
        mov     ax,[rom_fast]           ; even addresses
        add     ax,[rom_fast+4]
        add     al,ah
        mov     bx,[rom_fast+2]         ; odd addresses
        add     bx,[rom_fast+6]
        add     bl,bh
        mov     ah,bl
        seg     cs
        cmp     ax,[rom_sum]
        je      rom_check_end           ; CF = 0
        stc

rom_check_end:
        ret

;------------------------------------------------------------------------------
; Test ROMCHECKSUM. One dot. In an error it names the EPROMs whose own sum is wrong: "make" gives every EPROM a sum
; with the low byte 0 (without the check word)
;------------------------------------------------------------------------------
test_rom:
        call    rom_check
        jnb     test_rom_good
        call    act_dot
        call    to_info
        call    act_print
        .asciz  "EPROM"
        mov     si,#rom_fast
        mov     bx,#262                 ; names of the EPROMs as in the original
        call    test_rom_name
        mov     bx,#260
        call    test_rom_name
        mov     bx,#261
        call    test_rom_name
        mov     bx,#259

test_rom_name:
        lodsw
        or      al,al
        je      test_rom_end
        mov     al,#0x20
        call    act_putc
        mov     ax,bx
        br      act_dec

test_rom_good:
        call    act_dot

test_rom_end:
        ret

;------------------------------------------------------------------------------
; Test GENERAL
; Dots: 1 to 3 timers 0 to 2 (1 also: clock of the CPU), 4 time-out of a memory access ("-" with 992 KByte of RAM,
; because there is no address without an answer), 5 time-out of an I/O access, 6 port A, 7 and 8 port B with 55 and AA,
; 9 port C
; The checks 1 to 5 are repeated after an error, see TIMER_REPEAT
;------------------------------------------------------------------------------
test_general:
        cli
        mov     byte ptr [tmr_again],#0
        call    clock_measure
        call    usart_baud              ; clock_measure has used timer 2
        mov     bl,[clk_bad]
        mov     bh,#0
        call    clock_window            ; CF = 1: wrong clock
        adc     bh,#0
        or      bl,bh
        mov     cx,#3

general_timer:
        shr     bl,#1
        call    act_dot
        loop    general_timer

        ; Time-out: the ZVE has to end an access without an answer after about 10 ms
        cmp     word ptr [act_ram_end],#RAM_TOP
        jb      general_memory
        call    act_skip
        jmp     general_io

general_memory:
        mov     cx,#TIMER_REPEAT+1

general_memory_next:
        call    general_start
        mov     es,[act_ram_end]
        seg     es
        mov     al,[0]
        call    general_stop
        jnb     general_memory_dot
        inc     byte ptr [tmr_again]    ; keeps CF
        loop    general_memory_next     ; keeps CF, too
        dec     byte ptr [tmr_again]    ; the last one was no repetition

general_memory_dot:
        call    act_dot

general_io:
        mov     cx,#TIMER_REPEAT+1

general_io_next:
        call    general_start
        mov     dx,#0xffff
        in      al,dx
        call    general_stop
        jnb     general_io_dot
        inc     byte ptr [tmr_again]
        loop    general_io_next
        dec     byte ptr [tmr_again]

general_io_dot:
        call    act_dot

        ; PPI
        in      al,#PPI_A               ; bits 6 and 7: signals of the ZPS, not used here, so they are 1
        and     al,#0xc0
        cmp     al,#0xc0                ; CF = 1: less
        call    act_dot
        mov     al,#0x55
        call    general_port_b
        mov     al,#0xaa
        call    general_port_b
        mov     al,#0x94                ; the mode word clears port C, then PC4 = 1. PC5 would switch the computer
        out     #PPI_CTL,al             ; off, PC6 is the tone, PC7 enables the NMI
        pause
        in      al,#PPI_C
        mov     ah,al
        mov     al,#9
        out     #PPI_CTL,al
        pause
        in      al,#PPI_C
        and     ax,#0xf0f0
        sub     ax,#0x0010
        cmp     ax,#1
        cmc
        call    act_dot
        sti
        call    act_line_end
        call    clock_report
        cmp     byte ptr [tmr_again],#0
        je      general_end
        call    act_print
        .asciz  "  TIME-OUT TEST,"
        mov     al,[tmr_again]
        call    act_repetitions

general_end:
        ret

general_port_b:                         ; write AL to port B and read it
        mov     ah,al
        out     #PPI_B,al
        pause
        in      al,#PPI_B
        cmp     al,ah
        je      general_port_b_dot
        stc

general_port_b_dot:
        br      act_dot

general_start:                          ; start timer 0
        mov     al,#0x30
        out     #PIT_CTL,al
        pause
        xor     al,al
        out     #PIT_CNT0,al
        pause
        out     #PIT_CNT0,al
        ret

general_stop:                           ; CF = 1: time since general_start is not between 6.7 and 15 ms
        xor     al,al
        out     #PIT_CTL,al
        pause
        in      al,#PIT_CNT0
        mov     ah,al
        pause
        in      al,#PIT_CNT0
        xchg    al,ah
        neg     ax
        cmp     ax,#8192
        jb      general_stop_end
        cmp     ax,#18432+1
        cmc

general_stop_end:
        ret
