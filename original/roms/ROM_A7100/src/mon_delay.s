;==============================================================================
; mon_delay.s - delay of the monitor
;
; A7100 monitor/ACT ROM V1.1 (ZVE K2771.10), offset 0x1952 of segment F800
;==============================================================================

;------------------------------------------------------------------------------
; Delay of AX milliseconds
; 50 times MUL = about 5000 clocks at 4.9 MHz.
;------------------------------------------------------------------------------
delay_ms:
        push    cx

delay_ms_outer:
        push    ax
        mov     cx,#0x32

delay_ms_inner:
        mul     al,al
        loop    delay_ms_inner
        pop     ax
        dec     ax
        jne     delay_ms_outer
        pop     cx
        ret
        .byte   0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff  ; fill up to the next paragraph
