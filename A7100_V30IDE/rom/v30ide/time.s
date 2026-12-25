;==============================================================================
; time.s - waits and time limits
;
; Everything is measured with timer 1 of the PIT, so it does not depend on the clock of the CPU. The timer counts down
; with 153.6 kHz and starts again after 65536 ticks = 427 ms. time_over adds up the ticks between two looks, so it
; has to be called at least every 400 ms.
; There is only one time limit. A routine that waits or prints ends the limit of its caller.
; time_set always starts the timer again, because init_hw and other programs stop it. The output of the timer is not
; connected, so this disturbs nobody.
; At 15 MHz the PIT works outside its data sheet, so a single access could fail. Without a check a lost value would stop
; the timer, and the computer would wait for ever; a wrong value would shorten a time limit by 427 ms. So
; time_start looks if the timer runs, and time_over starts it again if its values cannot be right.
; All routines keep the registers that they do not return, and work with every value of DS.
;==============================================================================
TICKS_PER_MS = 154              ; 153.6
TIME_NEAR = 64                  ; ticks (0.4 ms): two values with a smaller distance fit together
TIME_GAP = 0xf000               ; ticks (400 ms): there is never more time between two looks

;------------------------------------------------------------------------------
; Set the time limit. AX = milliseconds
;------------------------------------------------------------------------------
time_set:
        push    ax
        push    dx
        push    ds
        xor     dx,dx
        mov     ds,dx
        mov     dx,#TICKS_PER_MS
        mul     dx
        mov     [time_left],ax
        mov     [time_left+2],dx
        call    time_start
        pop     ds
        pop     dx
        pop     ax
        ret

;------------------------------------------------------------------------------
; Start timer 1 with 65536 and look if it runs. If not, try it again. DS = 0. Changes AX
;------------------------------------------------------------------------------
time_start:
        push    bx
        push    cx
        push    dx
        mov     bx,#TIMER_REPEAT+1

time_start_load:
        mov     al,#0x70                ; timer 1, mode 0, low and high byte
        out     #PIT_CTL,al
        pause
        xor     al,al                   ; from 0 = 65536 downwards
        out     #PIT_CNT1,al
        pause
        out     #PIT_CNT1,al
        mov     cx,#24                  ; the timer takes the new value with its next tick (6.5 us)

time_start_wait:
        loop    time_start_wait
        call    time_read
        mov     dx,ax
        mov     cx,#50                  ; does it count? A tick is over after one to three looks

time_start_look:
        call    time_read
        cmp     ax,dx
        loope   time_start_look
        je      time_start_again
        cmp     ax,#0xff00              ; it has just started
        jnb     time_start_end

time_start_again:
        dec     bx
        jne     time_start_load

time_start_end:
        mov     [time_last],ax
        mov     byte ptr [time_still],#0
        pop     dx
        pop     cx
        pop     bx
        ret

;------------------------------------------------------------------------------
; Is the time over? CF = 1: yes
;------------------------------------------------------------------------------
time_over:
        push    ax
        push    bx
        push    dx
        push    ds
        xor     bx,bx
        mov     ds,bx
        call    time_read
        mov     bx,[time_last]
        sub     bx,ax                   ; ticks since the last look
        je      time_over_still
        mov     byte ptr [time_still],#0
        cmp     bx,#TIME_NEAR
        jb      time_over_good
        cmp     bx,#TIME_GAP
        jnb     time_over_restart       ; the timer cannot go backwards
        mov     dx,ax                   ; a long time: does a second look fit to it?
        call    time_read
        xchg    ax,dx
        sub     dx,ax
        neg     dx
        cmp     dx,#TIME_NEAR
        jnb     time_over_restart

time_over_good:
        mov     [time_last],ax
        sub     [time_left],bx
        sbb     word ptr [time_left+2],#0
        jmp     time_over_end

time_over_still:
        inc     byte ptr [time_still]   ; 256 looks without a change: the timer has stopped
        jne     time_over_no

time_over_restart:                      ; the remaining time stays as it is
        call    time_start

time_over_no:
        clc

time_over_end:
        pop     ds
        pop     dx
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
