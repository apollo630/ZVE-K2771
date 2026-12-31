;==============================================================================
; macros.s
;==============================================================================

;------------------------------------------------------------------------------
; Pause between two accesses to the same chip: two jumps to the next instruction, at least 1.6 us at 15 MHz. The
; 8253 needs 1 us, the 8255A 0.85 us. Changes no register and needs no stack.
;------------------------------------------------------------------------------
        macro   pause
        .byte   0xeb,0,0xeb,0
        mend

;------------------------------------------------------------------------------
; Clock of the CPU, only with the V30IDE board (see PA_SLOW). Also usable without a stack. Changes AL. Every mode word of the PPI clears the outputs of the
; ports A and C, so 84H (port A = output) alone gives bit 4 = 0 = 15 MHz. 94H makes port A an input again, and the
; resistor on the V30IDE board keeps the level. The last step sets PC4 as init_hw does it.
; There is no way to the slow clock that avoids 15 MHz for the two instructions between the first mode word and the
; output to port A.
;------------------------------------------------------------------------------
        macro   to_15mhz
        mov     al,#0x84
        out     #PPI_CTL,al
        pause
        mov     al,#0x94
        out     #PPI_CTL,al
        pause
        mov     al,#9
        out     #PPI_CTL,al
        mend

        macro   to_slow
        mov     al,#0x84
        out     #PPI_CTL,al
        pause
        mov     al,#PA_SLOW
        out     #PPI_A,al
        pause
        mov     al,#0x94
        out     #PPI_CTL,al
        pause
        mov     al,#9
        out     #PPI_CTL,al
        mend

;------------------------------------------------------------------------------
; One pulse for the tone generator (PC6). It holds the tone for about 0.1 s.
;------------------------------------------------------------------------------
        macro   beep
        mov     al,#0x0d
        out     #PPI_CTL,al
        pause
        pause
        pause
        mov     al,#0x0c
        out     #PPI_CTL,al
        mend
