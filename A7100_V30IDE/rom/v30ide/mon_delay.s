;==============================================================================
; mon_delay.s - delay of the monitor
;
; At the same place as in the original ROM, because other programs could use it. The original counts instructions, so
; its delay depends on the clock of the CPU.
;==============================================================================
        .org    0x1952

delay_ms:                               ; wait AX milliseconds
        br      time_wait

        .org    0x1970
