;==============================================================================
; time.s - waits and time limits
;
; Everything is measured with timer 1 of the PIT, so it does not depend on the clock of the CPU. The timer counts down
; with 153.6 kHz and starts again after 65536 ticks = 427 ms. time_over adds up the ticks between two looks, so it
; has to be called at least every 400 ms.
; There is only one time limit. A routine that waits or prints ends the limit of its caller.
; time_set always starts the timer again, because init_hw and other programs stop it. The output of the timer is not
; connected, so this disturbs nobody.
; All routines keep the registers that they do not return, and work with every value of DS.
;==============================================================================
TICKS_PER_MS = 154              ; 153.6

;------------------------------------------------------------------------------
; Set the time limit. AX = milliseconds
;------------------------------------------------------------------------------
time_set:
        push    ax
        push    cx
        push    dx
        push    ds
        xor     cx,cx
        mov     ds,cx
        mov     dx,#TICKS_PER_MS
        mul     dx
        mov     [time_left],ax
        mov     [time_left+2],dx
        mov     al,#0x70                ; timer 1, mode 0, low and high byte
        out     #PIT_CTL,al
        pause
        xor     al,al                   ; from 0 = 65536 downwards
        out     #PIT_CNT1,al
        pause
        out     #PIT_CNT1,al
        mov     cx,#24                  ; the timer takes the new value with its next tick (6.5 us)

time_set_wait:
        loop    time_set_wait
        call    time_read
        mov     [time_last],ax
        pop     ds
        pop     dx
        pop     cx
        pop     ax
        ret

;------------------------------------------------------------------------------
; Is the time over? CF = 1: yes
;------------------------------------------------------------------------------
time_over:
        push    ax
        push    bx
        push    ds
        xor     bx,bx
        mov     ds,bx
        call    time_read
        mov     bx,ax
        xchg    bx,[time_last]
        sub     bx,ax                   ; ticks since the last look
        sub     [time_left],bx
        sbb     word ptr [time_left+2],#0
        pop     ds
        pop     bx
        pop     ax
        ret

;------------------------------------------------------------------------------
; Wait AX milliseconds
;------------------------------------------------------------------------------
time_wait:
        call    time_set

time_wait_loop:
        call    time_over
        jnb     time_wait_loop
        ret

;------------------------------------------------------------------------------
; AX = value of timer 1
;------------------------------------------------------------------------------
time_read:
        mov     al,#0x40                ; keep the value of timer 1 for reading
        out     #PIT_CTL,al
        pause
        in      al,#PIT_CNT1
        mov     ah,al
        pause
        in      al,#PIT_CNT1
        xchg    al,ah
        ret
