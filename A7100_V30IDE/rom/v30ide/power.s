;==============================================================================
; power.s - switch the computer off: monitor command OFF
;==============================================================================

;------------------------------------------------------------------------------
; Monitor command O: OFF alone in the line switches the computer off, everything else is the output command of the
; original monitor. No meaning of O is lost: OFF without ",data" was a syntax error, OFF,20 still writes to port FF.
;
; OFF does the same as O CC,20: PC5 = SET-DC-OFF goes High and the main power supply goes off. The auxiliary supply
; stays on, it waits for the remote start by the ASP. If the supply does not react, the monitor goes on; the NMI is off
; then (PC7 = 0).
;------------------------------------------------------------------------------
cmd_o_off:
        push    word ptr [line_ptr]
        call    cur_char                ; DL = current character
        cmp     dl,#'F
        jne     cmd_o_output
        call    next_char
        cmp     dl,#'F
        jne     cmd_o_output
        call    next_char
        call    at_end                  ; CF = 1: end of the line
        jnb     cmd_o_output
        pop     ax
        mov     al,#0x20
        out     #PPI_C,al
        ret

cmd_o_output:
        pop     word ptr [line_ptr]
        br      cmd_o
