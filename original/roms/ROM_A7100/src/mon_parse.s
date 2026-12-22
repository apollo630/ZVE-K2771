;==============================================================================
; mon_parse.s - line editor and expression parser
;
; A7100 monitor/ACT ROM V1.1 (ZVE K2771.10), offset 0x0a58 of segment F800
;==============================================================================

;------------------------------------------------------------------------------
; Entries of the coprocessor (8087) command extension
; The A7100 ROM is generated without it (cfg_npx_cmds = 0), therefore all
; entries end in the message "NPX unavailable".
;------------------------------------------------------------------------------
npx_registers:
        br      err_npx                 ; X with an 8087 register name

npx_display:
        br      err_npx                 ; D with a real/integer data type

npx_show:
        br      err_npx                 ; S: show a value

npx_input:
        br      err_npx                 ; S: read a value

npx_store:
        br      err_npx                 ; S: store a value
        .byte   0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff  ; fill up to the next paragraph

;------------------------------------------------------------------------------
; Restore the read position in the command line
;------------------------------------------------------------------------------
restore_line:
        push    ax
        mov     ax,[line_save]
        mov     [line_ptr],ax
        pop     ax
        ret

;------------------------------------------------------------------------------
; Read a command line into line_buf, answer requests of the host
;------------------------------------------------------------------------------
read_line:
        push    cx
        push    si
        mov     ch,#0xfe                ; CH = maximum length
        mov     cl,#0x0d                ; CL = end character CR
        push    ax
        push    bx

read_line_restart:
        xor     bx,bx                   ; not referenced
        mov     si,#line_buf

read_line_ptr:
        mov     [line_ptr],si           ; not referenced
        jmp     line_wait_first

line_host_end:
        mov     al,#0x96                ; answer to an end record
        call    put_raw

line_wait_first:
        call    poll_key                ; was a key pressed (Control-S, Control-C)?
        je      line_wait_first
        test    byte ptr [mon_flags],#1 ; host connected?
        jne     line_host_char
        cmp     byte ptr [con_serial],#0xff  ; console at the serial port?
        jne     line_char

line_host_char:
        mov     al,[last_char]          ; the character with bit 7
        cmp     al,#0xc9                ; C9 = end record
        je      line_host_end
        cmp     al,#0xde                ; DE = data record: load it
        jne     line_char
        push    si
        push    cx
        push    bx
        call    load_next
        pop     bx
        pop     cx
        pop     si
        jmp     line_wait_first

;------------------------------------------------------------------------------
; Read the answer to a question inside a command into ask_buf
; End character is CR or a comma. The old read position is kept in line_save.
;------------------------------------------------------------------------------
read_answer:
        push    cx
        push    si
        push    ax
        push    bx
        xor     bx,bx
        mov     cx,[line_ptr]
        mov     [line_save],cx
        mov     ch,#0x1d                ; CH = maximum length
        mov     cl,#0x2c                ; CL = end character ","
        mov     si,#ask_buf
        mov     [line_ptr],si           ; parser continues in this buffer

        ; Common input loop. BX = length, SI = buffer, CH = maximum, CL = end
        ; character
line_loop:
        cmp     cl,#0x2c
        jne     line_wait
        test    byte ptr [mon_flags],#1 ; host computer connected?
        jne     line_ask_host
        cmp     byte ptr [con_serial],#0xff  ; console at the serial port?
        jne     line_wait

line_ask_host:
        mov     al,#0x95                ; 95 = "send a character" for the host
        call    put_raw

line_wait:
        call    poll_key                ; was a key pressed (Control-S, Control-C)?
        je      line_wait

line_char:
        and     al,#0x7f
        cmp     al,#0x18                ; Control-X: discard the line
        jne     line_rubout
        mov     al,#0x23                ; "#"
        call    put_char
        call    new_line
        xor     bx,bx
        jmp     line_loop

line_rubout:
        cmp     al,#0x7f                ; DEL
        jne     line_cr
        cmp     bx,#0                   ; nothing to delete
        je      line_bell
        mov     al,#8                   ; backspace, space, backspace
        call    put_char
        mov     al,#0x20                ; blank
        call    put_char
        mov     al,#8
        call    put_char
        dec     bx
        jmp     line_loop

line_cr:
        cmp     al,#0x0d                ; CR
        jne     line_check_end
        cmp     cl,#',
        je      line_cr_echo
        test    byte ptr [mon_flags],#1 ; no echo if the host is connected
        jne     line_end
        cmp     byte ptr [con_serial],#0xff  ; console at the serial port?
        je      line_end

line_cr_echo:
        call    new_line
        jmp     line_end

line_check_end:
        cmp     al,cl                   ; end character?
        jne     line_store
        call    put_char

line_end:
        mov     [bx+si],al
        pop     bx
        pop     ax
        pop     cx
        pop     cx                      ; discards SI
        ret

line_store:
        cmp     bl,ch                   ; line full
        je      line_bell
        cmp     cl,#',
        je      line_echo
        test    byte ptr [mon_flags],#1 ; host computer connected?
        jne     line_upper
        cmp     byte ptr [con_serial],#0xff  ; console at the serial port?
        je      line_upper

line_echo:
        call    put_char

line_upper:
        cmp     al,#'a                  ; convert to upper case
        jb      line_put
        cmp     al,#'z
        ja      line_put
        sub     al,#0x20

line_put:
        mov     [bx+si],al
        inc     bx
        br      line_loop

line_bell:
        mov     al,#7                   ; BEL
        call    put_char
        br      line_loop

;------------------------------------------------------------------------------
; Skip blanks, DL = current character
;------------------------------------------------------------------------------
skip_blanks:
        call    cur_char                ; DL = current character

skip_blanks_loop:
        cmp     dl,#0x20
        jne     skip_blanks_end
        call    next_char               ; go to the next character (DL)
        jmp     skip_blanks_loop

skip_blanks_end:
        ret

;------------------------------------------------------------------------------
; Go to the next character, DL = current character
;------------------------------------------------------------------------------
next_char:
        inc     word ptr [line_ptr]

;------------------------------------------------------------------------------
; DL = current character of the command line
;------------------------------------------------------------------------------
cur_char:
        push    si
        mov     si,[line_ptr]
        mov     dl,[si]
        pop     si
        ret

;------------------------------------------------------------------------------
; Search a word of the command line in a list
; ES:DI = list of words, each with a 0 at the end; an empty word ends the
; list. CF = 0: found, AX = index (0 ...), line_ptr behind the word. CF = 1:
; not found.
;------------------------------------------------------------------------------
find_word:
        push    si
        push    cx
        push    dx
        call    skip_blanks             ; DL = first character that is not a blank
        cmp     dl,#0x0d                ; end of the line?
        je      find_word_none
        mov     dx,#0xffff              ; index
        cld

find_word_next:
        mov     si,[line_ptr]
        inc     dx
        mov     cx,#0xffff              ; search the 0 behind the word
        xor     ax,ax
        repne
        scasb
        not     cx                      ; length with the 0
        sub     di,cx                   ; back to the start
        dec     cx                      ; empty word: end of the list
        je      find_word_none
        rep                             ; compare
        cmpsb
        lahf                            ; keep the result
        add     di,cx                   ; DI behind the 0 of this word
        inc     di
        sahf
        jne     find_word_next
        mov     [line_ptr],si
        xchg    ax,dx
        clc
        jmp     find_word_exit
        nop                             ; padding: the assembler had reserved a long jump

find_word_none:
        stc

find_word_exit:
        pop     dx
        pop     cx
        pop     si
        ret

;------------------------------------------------------------------------------
; Print blanks up to column AL
;------------------------------------------------------------------------------
tab_to:
        push    ax
        sub     al,[column]
        jna     tab_to_end
        push    cx
        xchg    ax,cx
        mov     ch,#0
        mov     al,#0x20                ; blank

tab_to_loop:
        call    put_char
        loop    tab_to_loop
        pop     cx

tab_to_end:
        pop     ax
        ret
        .byte   0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff  ; fill up to the next paragraph

;------------------------------------------------------------------------------
; Read an address range
; Forms: address, address1!address2, address#length, or !address and #length
; with CS:IP as start. Returns ES:BX = start, CX = length (1 if only one
; address is given).
;------------------------------------------------------------------------------
get_range:
        call    skip_blanks             ; DL = first character that is not a blank
        mov     es,[sav_cs]             ; default is CS:IP
        mov     bx,[sav_ip]
        cmp     dl,#'#                  ; "#" length
        je      range_length
        cmp     dl,#'!                  ; "!" end address
        je      range_end
        call    get_address             ; ES:BX = address
        test    byte ptr [expr_flags],#0x40  ; expression found?
        je      range_single
        jmp     range_second
        nop                             ; padding: the assembler had reserved a long jump

range_error:
        br      err_syntax

range_second:
        call    skip_blanks             ; DL = first character that is not a blank
        cmp     dl,#'#
        je      range_length
        cmp     dl,#'!
        je      range_end

range_single:
        mov     cx,#1
        ret

range_length:
        call    next_char               ; go to the next character (DL)
        push    bx
        call    get_expr                ; BX = value of the expression
        test    byte ptr [expr_flags],#0x40  ; was there an expression?
        je      range_error
        mov     cx,bx
        pop     bx
        ret

range_end:
        call    next_char               ; go to the next character (DL)
        push    bx
        push    es
        call    get_address             ; ES:BX = address
        test    byte ptr [expr_flags],#0x40  ; was there an expression?
        je      range_error
        pop     ax                      ; both addresses must have the same segment
        mov     dx,es
        cmp     ax,dx
        jne     range_error
        mov     cx,bx
        pop     bx
        sub     cx,bx                   ; length = end - start + 1
        jb      range_error
        inc     cx
        ret

;------------------------------------------------------------------------------
; Read an address: [segment:]offset or +displacement
; ES:BX = default on entry and result. Bit 6 of expr_flags: something was
; read, bit 7: with segment. The pushes and pops keep the old values as long
; as no new ones are there.
;------------------------------------------------------------------------------
get_address:
        push    ax
        push    bx
        push    es
        mov     byte ptr [expr_flags],#0
        call    skip_blanks             ; DL = first character that is not a blank
        cmp     dl,#'+                  ; "+": relative to the default address
        jne     addr_absolute
        call    next_char               ; go to the next character (DL)
        call    get_expr                ; BX = value of the expression
        mov     ax,bx
        pop     es
        pop     bx
        add     bx,ax
        pop     ax
        ret

addr_absolute:
        call    get_expr                ; BX = value of the expression
        test    byte ptr [expr_flags],#0x40  ; was there an expression?
        jne     addr_segment
        pop     es                      ; nothing read: default address
        pop     bx
        pop     ax
        ret

addr_segment:
        call    cur_char                ; DL = current character
        cmp     dl,#':                  ; ":"
        je      addr_offset
        pop     es                      ; only an offset: keep the default segment
        pop     ax
        pop     ax
        ret

addr_offset:
        mov     es,bx                   ; first number was the segment
        call    next_char               ; go to the next character (DL)
        mov     byte ptr [expr_flags],#0x80
        call    get_expr                ; BX = value of the expression
        test    byte ptr [expr_flags],#0x40  ; was there an expression?
        jne     addr_exit
        br      err_syntax              ; offset is missing

addr_exit:
        pop     ax
        pop     ax
        pop     ax
        ret

;------------------------------------------------------------------------------
; Read an expression: number or register, linked with + and -; result BX
;------------------------------------------------------------------------------
get_expr:
        and     byte ptr [expr_flags],#0xbf  ; bit 6 = 0: nothing found yet
        push    ax
        push    bx
        call    get_operand
        jb      expr_first
        pop     bx
        pop     ax
        ret

expr_first:
        pop     bx
        push    ax                      ; intermediate result on the stack

expr_loop:
        call    skip_blanks             ; DL = first character that is not a blank
        cmp     dl,#'+                  ; "+"
        jne     expr_minus
        call    next_char               ; go to the next character (DL)
        call    get_operand
        jb      expr_add
        br      err_syntax

expr_add:
        mov     bp,sp
        add     [bp+0],ax
        jmp     expr_loop

expr_minus:
        cmp     dl,#'-                  ; "-"
        jne     expr_end
        call    next_char               ; go to the next character (DL)
        call    get_operand
        jb      expr_sub
        br      err_syntax

expr_sub:
        mov     bp,sp
        sub     [bp+0],ax
        jmp     expr_loop

expr_end:
        or      byte ptr [expr_flags],#0x40  ; expression found
        pop     bx                      ; result
        pop     ax
        ret

;------------------------------------------------------------------------------
; Read an operand: register name, decimal number with T or hexadecimal number
; CF = 1: found, value in AX
;------------------------------------------------------------------------------
get_operand:
        call    skip_blanks             ; DL = first character that is not a blank
        push    bx
        mov     si,[line_ptr]
        mov     ax,[si]                 ; two characters
        call    find_register
        ja      operand_number
        mov     ax,[bx+sav_ax]          ; value of the register in the SAVE area
        call    next_char               ; skip the name
        call    next_char               ; go to the next character (DL)
        call    skip_blanks             ; DL = first character that is not a blank
        stc
        pop     bx
        ret

operand_number:
        push    word ptr [line_ptr]
        call    get_decimal             ; decimal, ends with T
        jnb     operand_hex
        pop     bx                      ; drop the saved line_ptr
        pop     bx
        ret

operand_hex:
        pop     word ptr [line_ptr]     ; no: read again as hexadecimal number
        xor     bx,bx
        call    cur_char                ; DL = current character
        mov     al,dl
        call    hex_digit
        jb      operand_hex_loop
        pop     bx
        ret

operand_hex_loop:
        shl     bx,#1                   ; BX = BX * 16 + digit
        shl     bx,#1
        shl     bx,#1
        shl     bx,#1
        or      bl,al
        call    next_char               ; go to the next character (DL)
        call    cur_char                ; DL = current character
        mov     al,dl
        call    hex_digit
        jb      operand_hex_loop
        mov     ax,bx
        pop     bx
        stc
        ret

;------------------------------------------------------------------------------
; Is AX the name of a register? CF = 1: yes, BX = offset in the SAVE area
;------------------------------------------------------------------------------
find_register:
        push    cx
        mov     cx,#0x0e                ; 14 registers
        mov     bx,#0

find_reg_loop:
        seg     cs
        cmp     ax,[bx+w_reg_names]
        je      find_reg_found
        add     bx,#2
        loop    find_reg_loop
        pop     cx
        clc
        ret

find_reg_found:
        pop     cx
        stc
        ret

;------------------------------------------------------------------------------
; Hexadecimal digit in AL to a number, CF = 1 if valid
;------------------------------------------------------------------------------
hex_digit:
        cmp     al,#'0
        jb      hex_invalid
        cmp     al,#'9
        ja      hex_letter
        sub     al,#0x30
        stc
        ret

hex_letter:
        cmp     al,#'A
        jb      hex_invalid
        cmp     al,#'F
        ja      hex_invalid
        sub     al,#0x37
        stc
        ret

hex_invalid:
        clc
        ret

;------------------------------------------------------------------------------
; Read a decimal number, AX = value (0 if there is none), CF = 1: ends with T
; Also used for the repeat factor in front of a command.
;------------------------------------------------------------------------------
get_decimal:
        xor     bx,bx
        call    skip_blanks             ; DL = first character that is not a blank
        mov     al,dl
        sub     al,#0x30
        jb      decimal_none
        cmp     al,#9
        jna     decimal_loop

decimal_none:
        clc
        xor     ax,ax
        ret

decimal_loop:
        mov     ah,#0
        push    dx
        mov     dx,#0x0a
        xchg    ax,bx                   ; BX = BX * 10 + digit
        mul     dx
        add     bx,ax
        pop     dx
        call    next_char               ; go to the next character (DL)
        call    cur_char                ; DL = current character
        mov     al,dl
        sub     al,#0x30
        jb      decimal_end
        cmp     al,#9
        jna     decimal_loop

decimal_end:
        call    skip_blanks             ; DL = first character that is not a blank
        mov     ax,bx
        cmp     dl,#'T                  ; "T" marks a decimal number
        jne     decimal_no_t
        call    next_char               ; go to the next character (DL)
        stc
        ret

decimal_no_t:
        clc
        ret
