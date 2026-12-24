;==============================================================================
; title.s - version and date of the ROM, first line on the screen (at most 79 characters)
;==============================================================================
txt_title:
        .asciz  "A C T - A7100 CONFIDENCE TEST, V2.1 V30IDE VERSION, 2026-12-24"

        .even
rom_fix_low:
        .word   0                       ; for the sums of the EPROMs 262 and 260, set by rom_image.py
