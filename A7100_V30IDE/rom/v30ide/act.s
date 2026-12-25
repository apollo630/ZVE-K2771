;==============================================================================
; act.s - self test ACT, second part: tests with the screen, end of the ACT
;
; start.s jumps here as soon as the screen works.
;==============================================================================

act_main:
        cmp     byte ptr [act_abort],#0
        je      act_main_pic
        mov     byte ptr [act_key],#'A  ; BREAK or wrong CPU: as if the key "A" was pressed

act_main_pic:
        mov     si,#txt_pic
        mov     bx,#test_pic
        call    run_test
        mov     al,[act_key]
        cmp     al,#'?                  ; no key: go on as before
        je      act_main_loop
        cmp     al,#0x20
        mov     al,#0
        jne     act_main_key
        inc     ax

act_main_key:
        mov     [pic_loop],al           ; blank: repeat this test until another key is pressed

act_main_loop:
        cmp     byte ptr [pic_loop],#0
        jne     act_main_pic
        cmp     byte ptr [act_key],#'A
        jne     act_main_tests
        br      act_aborted

act_main_tests:
        mov     si,#txt_rom
        mov     bx,#test_rom
        call    run_test
        mov     si,#txt_general
        mov     bx,#test_general
        call    run_test
        call    storage_main

;------------------------------------------------------------------------------
; End of the ACT
;------------------------------------------------------------------------------
        cmp     byte ptr [act_total],#0
        je      act_nogo
        cmp     byte ptr [act_key],#'C
        je      act_go
        call    act_exit
        br      boot_automatic

act_go:
        call    act_print
        .asciz  "A C T  COMPLETE...GO AND EXIT TO MONITOR"
        jmp     act_monitor

act_nogo:
        call    act_print
        .asciz  "A C T  COMPLETE...NOGO AND EXIT TO MONITOR"
        jmp     act_monitor

act_aborted:
        call    act_print
        .asciz  "A C T  ABORTED...AND EXIT TO MONITOR"

act_monitor:
        call    act_exit
        br      mon_start

;------------------------------------------------------------------------------
; Set all interfaces to the state for the monitor or for a program. Interrupts are disabled then
;------------------------------------------------------------------------------
act_exit:
        cli
        mov     ax,#T_USART
        call    time_set

act_exit_wait:
        in      al,#USART_CTL           ; wait until the USART has sent everything
        test    al,#4
        jne     act_exit_ready
        call    time_over
        jnb     act_exit_wait

act_exit_ready:
        call    screen_reset
        push    ds
        pop     es
        call    init_hw
        call    usart_baud              ; once more, with a check
        call    per_clear

nmi_enable:                             ; PC7 = 1: allow the NMI (parity errors of the OPS)
        push    ax
        mov     al,#0x0f
        out     #PPI_CTL,al
        pop     ax
        ret

txt_pic:
        .asciz  "PIC"

txt_rom:
        .asciz  "ROMCHECKSUM"

txt_general:
        .asciz  "GENERAL"
