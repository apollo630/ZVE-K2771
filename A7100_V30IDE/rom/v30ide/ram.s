;==============================================================================
; ram.s - RAM-TEST and PARITY-TEST
;
; Two kinds of memory cards are possible, but never together, because the SRAM card answers every address:
; - 1 to 3 cards OPS K3571 with 256 KByte each. Every card has a parity error register (PER) at port 00, 02, 40 or 42.
; - the SRAM card (A7100_V30IDE/sram) with 1 MiB. The CPU sees 992 KByte, the EPROMs begin at F8000. No parity.
; The dual port memory ZPS of the original ACT is not supported: its place in the computer is used by other cards.
;==============================================================================
RAM_BLOCK = 0x0400              ; the tests work in blocks of 16 KByte (paragraphs)
RAM_BANK = 0x2000               ; one dot for 128 KByte
RAM_CARD = 0x4000               ; size of an OPS
RAM_TOP = 0xf800                ; begin of the EPROMs
RAM_TEST = 0x1000               ; the RAM below has been tested in start.s

per_ports:
        .byte   0x00,0x02,0x40,0x42

;------------------------------------------------------------------------------
; Which cards are there, and where does the RAM end?
; Out: [ops_ports] = PERs that answer, [act_ram_end] = end of the RAM as segment
; The contents of the RAM do not change. A block exists if one of four places in it keeps two different words.
; Every access to missing RAM or to a missing PER takes 10 ms.
;------------------------------------------------------------------------------
ram_size:
        call    per_clear
        xor     bx,bx
        mov     dx,bx
        mov     cx,#0x0401              ; CH = 4 PERs, CL = bit

ram_size_per:
        seg     cs
        mov     dl,[bx+per_ports]
        in      al,dx                   ; bit 3 is always 1, bits 4 to 7 are always 0
        and     al,#0xf8
        cmp     al,#8
        jne     ram_size_no_per
        or      [ops_ports],cl

ram_size_no_per:
        inc     bx
        shl     cl,#1
        dec     ch
        jne     ram_size_per
        mov     ax,#RAM_BLOCK           ; the first block exists, see start.s

ram_size_block:
        mov     es,ax
        xor     di,di

ram_size_place:
        call    ram_probe
        jnb     ram_size_next
        add     di,#0x1554
        cmp     di,#4*0x1554
        jb      ram_size_place
        jmp     ram_size_end

ram_size_next:
        add     ax,#RAM_BLOCK
        cmp     ax,#RAM_TOP
        jb      ram_size_block

ram_size_end:
        mov     [act_ram_end],ax
        ret

ram_probe:                              ; are there two words at ES:DI? CF = 1: no
        push    cx
        push    dx
        seg     es
        mov     cx,[di]
        seg     es
        mov     dx,[di+2]
        seg     es
        mov     word ptr [di],#0x5aa5
        seg     es
        mov     word ptr [di+2],#0xa55a
        seg     es
        cmp     word ptr [di],#0x5aa5
        jne     ram_probe_bad
        seg     es
        cmp     word ptr [di+2],#0xa55a
        jne     ram_probe_bad
        seg     es
        mov     [di],cx
        seg     es
        mov     [di+2],dx
        pop     dx
        pop     cx
        clc
        ret

ram_probe_bad:
        pop     dx
        pop     cx
        stc
        ret

;------------------------------------------------------------------------------
; Clear the parity errors of all OPS cards, normal (odd) parity
;------------------------------------------------------------------------------
per_clear:
        push    ax
        mov     al,#1
        out     #OPS_PER0,al
        out     #OPS_PER1,al
        out     #OPS_PER2,al
        out     #OPS_PER3,al
        pop     ax
        ret

;------------------------------------------------------------------------------
; Tests of the RAM during the start
;------------------------------------------------------------------------------
ram_main:
        mov     si,#txt_ram
        mov     bx,#test_ram
        call    run_test
        cmp     byte ptr [ops_ports],#0
        je      ram_main_end
        mov     si,#txt_parity
        mov     bx,#test_parity
        call    run_test

ram_main_end:
        ret

txt_ram:
        .asciz  "RAM-TEST"

txt_parity:
        .asciz  "PARITY-TEST"

;------------------------------------------------------------------------------
; RAM-TEST
; No PER answers: "RAM", one line, one dot for every 128 KByte (the last one is for 96 KByte). This is a card without
; parity such as the SRAM card; the ROM cannot see which one. OPS: one line for each card with one dot for each half.
; A part that does not exist is an error.
;------------------------------------------------------------------------------
test_ram:
        call    to_info
        call    act_print
        .asciz  "TOTAL MEMORY = "
        mov     ax,[act_ram_end]
        call    ram_print_size
        call    act_newline
        call    ram_check
        mov     bl,[ram_banks]
        cmp     byte ptr [ops_ports],#0
        jne     test_ram_ops
        call    act_print
        .asciz  "  RAM <= "
        mov     ax,[act_ram_end]
        call    ram_print_size
        call    to_dots
        xor     dx,dx

test_ram_sram:
        shr     bl,#1
        call    act_dot
        add     dx,#RAM_BANK
        jb      test_ram_sram_end       ; 1 MiB
        cmp     dx,[act_ram_end]
        jb      test_ram_sram

test_ram_sram_end:
        call    act_line_end
        jmp     test_ram_error

test_ram_ops:
        xor     dx,dx                   ; begin of the card

test_ram_card:
        call    act_print
        .asciz  "  OPS <= "
        mov     ax,dx
        add     ax,#RAM_CARD
        call    ram_print_size
        call    to_dots
        call    test_ram_half
        call    test_ram_half
        call    act_line_end
        cmp     dx,[act_ram_end]
        jb      test_ram_card

test_ram_error:
        cmp     word ptr [ram_seg],#0xffff
        je      test_ram_end
        call    act_print
        .asciz  "    FIRST ERROR AT "
        mov     ax,[ram_seg]
        call    act_hex16
        mov     al,#':
        call    act_putc
        mov     ax,[ram_ofs]
        call    act_hex16
        call    act_print
        .asciz  ": "
        mov     ax,[ram_wrote]
        call    act_hex16
        call    act_print
        .asciz  " WRITTEN, "
        mov     ax,[ram_read]
        call    act_hex16
        call    act_print
        .byte   0x20,'R,'E,'A,'D,0x0d,0

test_ram_end:
        ret

test_ram_half:                          ; one half of an OPS that begins at DX. BL = bad banks
        shr     bl,#1
        jb      test_ram_half_dot
        cmp     dx,[act_ram_end]        ; does it exist? CF = 1: yes
        cmc

test_ram_half_dot:
        call    act_dot
        add     dx,#RAM_BANK
        ret

ram_print_size:                         ; AX = size in paragraphs, printed in KByte
        push    cx
        mov     cl,#6
        shr     ax,cl
        call    act_dec
        mov     al,#'K
        call    act_putc
        pop     cx
        ret

;------------------------------------------------------------------------------
; Test all cells from 01000 to [act_ram_end]
; Out: [ram_banks] bit n = 1: error in the bank n of 128 KByte; [ram_seg] to [ram_read] = first error
; 1. The block at 04000 gets 8192 different words. They are copied from block to block (REP MOVSW, the fastest
;    accesses of the CPU), then each block is compared with the one before it. Finds wrong address lines inside a
;    block and errors with fast accesses.
; 2. Bytes at even and odd addresses, 128 bytes in each block. A byte must not change the other half of the word.
; 3. All cells get A55A. Then every block is checked, gets 5AA5 and is checked again. If two blocks share the same
;    cells because of a wrong address line, the second one is not A55A any more. Every bit has been 0 and 1.
; At the end all cells contain 5AA5 as with the original ROM.
; 992 KByte take about 2.6 s at 15 MHz and 7 s with the slow clock.
;------------------------------------------------------------------------------
ram_check:
        mov     byte ptr [ram_banks],#0
        mov     word ptr [ram_seg],#0xffff
        call    per_clear               ; cells were read before they were written
        push    ds

        ; Part 1: different words
        mov     ax,#RAM_BLOCK
        mov     es,ax
        xor     di,di
        mov     cx,#0x2000
        mov     ax,#0x1234

ram_check_words:
        stosw
        add     ax,#0x6f35              ; odd, so the value does not repeat within 65536 words
        loop    ram_check_words
        xor     di,di
        mov     cx,#0x2000
        mov     ax,#0x1234

ram_check_first:
        scasw
        jne     ram_check_first_bad
        add     ax,#0x6f35
        loop    ram_check_first
        jmp     ram_check_copy

ram_check_first_bad:
        call    ram_error

ram_check_copy:
        mov     dx,#RAM_BLOCK           ; copy to the block 0 and to all blocks behind the first one
        xor     ax,ax
        call    ram_copy
        mov     ax,#2*RAM_BLOCK

ram_check_copy_next:
        cmp     ax,#RAM_TOP
        jnb     ram_check_compare
        call    ram_exists
        jnb     ram_check_compare
        mov     dx,ax
        sub     dx,#RAM_BLOCK
        call    ram_copy
        add     ax,#RAM_BLOCK
        jmp     ram_check_copy_next

ram_check_compare:
        mov     dx,#RAM_BLOCK
        xor     ax,ax
        call    ram_compare
        mov     ax,#2*RAM_BLOCK

ram_check_compare_next:
        call    ram_exists
        jnb     ram_check_bytes
        mov     dx,ax
        sub     dx,#RAM_BLOCK
        call    ram_compare
        add     ax,#RAM_BLOCK
        jmp     ram_check_compare_next

        ; Part 2: bytes
ram_check_bytes:
        xor     dx,dx

ram_check_bytes_block:
        mov     es,dx
        mov     di,#0x2000
        mov     cx,#64

ram_check_bytes_word:
        xor     ax,ax
        seg     es
        mov     [di],ax
        mov     al,#0x5a                ; 005A: only the low byte
        seg     es
        mov     [di],al
        call    ram_check_cell
        mov     ah,#0xa5                ; A55A: only the high byte
        seg     es
        mov     [di+1],ah
        call    ram_check_cell
        seg     es                      ; read single bytes
        mov     al,[di+1]
        seg     es
        mov     ah,[di]
        xchg    al,ah
        call    ram_check_cell
        add     di,#2
        loop    ram_check_bytes_word
        add     dx,#RAM_BLOCK
        mov     ax,dx
        call    ram_exists
        jb      ram_check_bytes_block

        ; Part 3: A55A and 5AA5
        xor     dx,dx

ram_check_fill:
        call    ram_range
        mov     ax,#0xa55a
        rep
        stosw
        add     dx,#RAM_BLOCK
        mov     ax,dx
        call    ram_exists
        jb      ram_check_fill
        xor     dx,dx

ram_check_block:
        call    ram_range
        mov     ax,#0xa55a
        call    ram_scan
        call    ram_range
        mov     ax,#0x5aa5
        rep
        stosw
        call    ram_range
        call    ram_scan
        add     dx,#RAM_BLOCK
        mov     ax,dx
        call    ram_exists
        jb      ram_check_block
        pop     ds
        ret

;------------------------------------------------------------------------------
; Is AX (segment) below the end of the RAM? CF = 1: yes
;------------------------------------------------------------------------------
ram_exists:
        push    ds
        push    bx
        xor     bx,bx
        mov     ds,bx
        cmp     ax,[act_ram_end]
        pop     bx
        pop     ds
        ret

;------------------------------------------------------------------------------
; Block at the segment DX. Out: ES:DI = first cell, CX = number of words. The block 0 begins at 01000
;------------------------------------------------------------------------------
ram_range:
        mov     es,dx
        xor     di,di
        mov     cx,#0x2000
        or      dx,dx
        jne     ram_range_end
        mov     di,#RAM_TEST
        mov     cx,#0x2000-RAM_TEST/2

ram_range_end:
        ret

;------------------------------------------------------------------------------
; Copy the block at the segment DX to the segment AX, or compare both. Keep AX and DX
;------------------------------------------------------------------------------
ram_copy:
        call    ram_pair
        rep
        movsw
        ret

ram_compare:
        call    ram_pair
        repe
        cmpsw
        je      ram_compare_end
        push    ax
        mov     ax,[si-2]               ; word that should be there
        call    ram_error
        pop     ax

ram_compare_end:
        ret

ram_pair:
        push    dx
        mov     dx,ax
        call    ram_range
        pop     dx
        mov     ds,dx
        mov     si,di
        ret

;------------------------------------------------------------------------------
; Compare CX words from ES:DI on with AX
;------------------------------------------------------------------------------
ram_scan:
        repe
        scasw
        jne     ram_error
        ret

;------------------------------------------------------------------------------
; Compare the word at ES:DI with AX
;------------------------------------------------------------------------------
ram_check_cell:
        seg     es
        cmp     [di],ax
        je      ram_error_end
        add     di,#2
        call    ram_error
        sub     di,#2
        ret

;------------------------------------------------------------------------------
; Note an error. ES:DI = cell behind the bad one, AX = value that was written
;------------------------------------------------------------------------------
ram_error:
        push    ax
        push    bx
        push    cx
        push    ds
        xor     bx,bx
        mov     ds,bx
        mov     bx,es                   ; bit for the bank of 128 KByte
        mov     cl,#13
        shr     bx,cl
        mov     cl,bl
        mov     ch,#1
        shl     ch,cl
        or      [ram_banks],ch
        cmp     word ptr [ram_seg],#0xffff
        jne     ram_error_pop
        mov     [ram_wrote],ax
        mov     [ram_seg],es
        lea     bx,[di-2]
        mov     [ram_ofs],bx
        seg     es
        mov     ax,[bx]
        mov     [ram_read],ax

ram_error_pop:
        pop     ds
        pop     cx
        pop     bx
        pop     ax

ram_error_end:
        ret

;------------------------------------------------------------------------------
; PARITY-TEST, only with OPS cards
; An OPS stores a parity bit for every byte. A wrong one sets bits in the PER and requests an NMI. Write 1 to the PER:
; clear the error, odd parity; 0: even parity, so that every cell written before gives an error. Read 0F: no error;
; bit 0 or 1 = 0: error in the low or high byte.
; First line: no error during the RAM test, one dot for each PER. Then one line for each card: 1 the error is in a PER,
; 2 the NMI comes. The cards may use the PER addresses in any order.
; While the parity is even, nothing may be written to the RAM, not even on the stack, because the cell would keep the
; wrong parity bits. So these parts only use registers.
;------------------------------------------------------------------------------
test_parity:
        xor     bx,bx

test_parity_per:
        mov     cl,bl
        mov     al,#1
        shl     al,cl
        test    al,[ops_ports]          ; a missing PER cannot report an error
        je      test_parity_dot
        xor     dx,dx
        seg     cs
        mov     dl,[bx+per_ports]
        in      al,dx
        and     al,#3
        cmp     al,#3                   ; CF = 1: error

test_parity_dot:
        call    act_dot
        inc     bx
        cmp     bx,#4
        jne     test_parity_per
        call    act_line_end
        cli
        mov     word ptr [0x0008],#isr_nmi  ; NMI
        mov     [0x000a],cs
        mov     word ptr [ops_per],#0xffff
        mov     byte ptr [ops_per+2],#0xff
        xor     si,si                   ; number of the card
        mov     di,#RAM_BANK            ; segment in the middle of the card

test_parity_card:
        call    per_clear
        mov     es,di
        xor     al,al                   ; even parity
        out     #OPS_PER0,al
        out     #OPS_PER1,al
        out     #OPS_PER2,al
        out     #OPS_PER3,al
        seg     es
        mov     ax,[0]                  ; error in this card
        xor     bx,bx                   ; which PER has it?
        xor     dx,dx

parity_search:
        seg     cs
        mov     dl,[bx+per_ports]
        in      al,dx
        mov     ah,al
        and     al,#0xf8
        cmp     al,#8
        jne     parity_search_next
        and     ah,#3
        cmp     ah,#3
        jne     parity_search_end

parity_search_next:
        inc     bx
        cmp     bx,#4
        jne     parity_search
        mov     bl,#0xff                ; no PER

parity_search_end:
        mov     al,#1                   ; odd parity
        out     #OPS_PER0,al
        out     #OPS_PER1,al
        out     #OPS_PER2,al
        out     #OPS_PER3,al
        mov     [si+ops_per],bl
        call    act_print
        .asciz  "  OPS PER "
        cmp     bl,#0xff
        je      parity_unknown
        seg     cs
        mov     al,[bx+per_ports]
        call    act_hex8
        jmp     parity_dots

parity_unknown:
        call    act_print
        .asciz  "??"

parity_dots:
        call    to_dots
        cmp     bl,#0xff                ; CF = 1: found
        cmc
        call    act_dot

        ; NMI
        mov     es,di
        xor     bl,bl                   ; the NMI routine sets BL
        xor     al,al
        out     #OPS_PER0,al
        out     #OPS_PER1,al
        out     #OPS_PER2,al
        out     #OPS_PER3,al
        mov     al,#0x0f                ; PC7 = 1: enable the NMI
        out     #PPI_CTL,al
        seg     es
        mov     ax,[0]
        mov     cx,#64

parity_nmi_wait:
        loop    parity_nmi_wait
        mov     al,#0x0e                ; PC7 = 0
        out     #PPI_CTL,al
        mov     al,#1
        out     #OPS_PER0,al
        out     #OPS_PER1,al
        out     #OPS_PER2,al
        out     #OPS_PER3,al
        cmp     bl,#1                   ; CF = 1: no NMI
        call    act_dot
        call    act_line_end
        inc     si
        add     di,#RAM_CARD
        cmp     si,#3
        je      parity_same
        cmp     di,[act_ram_end]
        jnb     parity_same
        br      test_parity_card

parity_same:                            ; two cards with the same PER?
        mov     al,[ops_per]
        mov     ah,[ops_per+1]
        mov     bl,[ops_per+2]
        cmp     al,#0xff
        je      parity_same_23
        cmp     al,ah
        je      parity_same_found
        cmp     al,bl
        je      parity_same_found

parity_same_23:
        cmp     ah,#0xff
        je      parity_end
        cmp     ah,bl
        jne     parity_end

parity_same_found:
        call    act_print
        .byte   0x20,0x20
        .asciz  "TWO OPS CARDS HAVE THE SAME PER ADDRESS"
        mov     byte ptr [line_bad],#1
        call    act_line_end

parity_end:
        ret

isr_nmi:                                ; only a mark in BL. The stack is written and read with even parity here
        mov     bl,#1
        iret
