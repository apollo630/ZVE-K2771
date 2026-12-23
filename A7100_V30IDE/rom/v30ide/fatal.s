;==============================================================================
; fatal.s - signals for errors without a screen, as described in the operating manual
;
; 1  no memory, or the cells 00400 and 00401 defective: endless fast beeps
; 2  error in the RAM 00000-00FFF: endless fast beeps, RUN (green) and HALT (red) alternate very fast
; 3  timer defective: RUN and HALT alternate with about 3 Hz, no tone
; 4  terminal card dead: 1, 2 or 3 series of 32 fast beeps, then RUN and HALT alternate with about 1 Hz
;
; HLT switches the LED to HALT, an interrupt of timer 0 (every 53 ms) switches it back to RUN. The RAM can be defective,
; so the code keeps everything in registers: the interrupt vector points to fatal_next, which never returns.
; The waits are counted for the slow clock (LOOP takes 4.3 us). There is no way out except RESET.
;==============================================================================
FATAL_10MS = 2304               ; turns of LOOP

fatal_low_ram:                          ; SI = address of the bad cell: error 1 or 2
        cmp     si,#0x0400
        jne     fatal_ram
        br      fatal_beeps

fatal_ram:
        mov     bx,#0x0200
        jmp     fatal_start

fatal_timer:                            ; error 3
        mov     bx,#0x0300
        jmp     fatal_start

fatal_screen:                           ; error 4, AL = number of series: 1 IBF, 2 data, 3 both
        cli
        cbw
        mov     bx,ax
        call    clock_slow

fatal_series:
        mov     si,#32

fatal_series_beep:
        beep
        mov     cx,#5*FATAL_10MS

fatal_series_wait:
        loop    fatal_series_wait
        dec     si
        jne     fatal_series_beep
        mov     dx,#100                 ; pause of 1 s

fatal_series_pause:
        mov     cx,#FATAL_10MS

fatal_series_pause_wait:
        loop    fatal_series_pause_wait
        dec     dx
        jne     fatal_series_pause
        dec     bx
        jne     fatal_series
        mov     bx,#0x0401

;------------------------------------------------------------------------------
; Alternate RUN and HALT. BH = number of the error, BL = counter for error 4
;------------------------------------------------------------------------------
fatal_start:
        cli
        mov     al,#0x17                ; PIC: single, edge triggered, ICW4 follows
        out     #PIC_CMD,al
        pause
        mov     al,#0x20                ; vectors from 20H on
        out     #PIC_DATA,al
        pause
        mov     al,#0x0f                ; 8086, automatic end of interrupt, buffered master
        out     #PIC_DATA,al
        pause
        mov     al,#0xfb                ; only IR2 = timer 0
        out     #PIC_DATA,al
        xor     ax,ax
        mov     ds,ax
        mov     ss,ax
        mov     word ptr [0x0088],#fatal_next
        mov     [0x008a],cs
        cmp     word ptr [0x0088],#fatal_next  ; no HLT if the vector cannot be stored
        jne     fatal_beeps
        mov     ax,cs
        cmp     [0x008a],ax
        jne     fatal_beeps
        mov     al,#0x36                ; timer 0: mode 3, count 0 = 65536, 53 ms
        out     #PIT_CTL,al
        pause
        xor     al,al
        out     #PIT_CNT0,al
        pause
        out     #PIT_CNT0,al

fatal_next:                             ; every interrupt comes here
        mov     sp,#act_stack
        mov     dx,#1
        cmp     bh,#2
        je      fatal_wait              ; error 2: 10 ms and a beep
        mov     dx,#25
        cmp     bh,#3
        je      fatal_wait              ; error 3: 250 ms
        dec     bl
        jne     fatal_halt
        mov     bl,#12                  ; error 4: 400 ms at every 12th interrupt
        mov     dx,#40

fatal_wait:
        mov     cx,#FATAL_10MS

fatal_wait_loop:
        loop    fatal_wait_loop
        dec     dx
        jne     fatal_wait
        cmp     bh,#2
        jne     fatal_halt
        beep

fatal_halt:
        sti
        hlt
        jmp     fatal_next

;------------------------------------------------------------------------------
; Error 1: beeps without RAM
;------------------------------------------------------------------------------
fatal_beeps:
        beep
        mov     cx,#5*FATAL_10MS

fatal_beeps_wait:
        loop    fatal_beeps_wait
        jmp     fatal_beeps
