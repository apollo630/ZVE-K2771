;==============================================================================
; ram_screen.s - only in the copy of the ROM for the RAM, in the unused part behind the other code
;
; The dialogue with the terminal card is only possible after RESET. Here the card is working already, so the 8 dots of
; ABS or KGS/ABG are "-".
;==============================================================================
test_screen_ram:
        mov     cx,#8

test_screen_ram_next:
        call    act_skip
        loop    test_screen_ram_next
        ret
