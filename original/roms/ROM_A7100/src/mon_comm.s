;==============================================================================
; mon_comm.s - monitor commands C M F I O P G T U V W X S D
;
; A7100 monitor/ACT ROM V1.1 (ZVE K2771.10), offset 0x0dc0 of segment F800
;==============================================================================

;------------------------------------------------------------------------------
; Command C range,address - compare two memory areas
;------------------------------------------------------------------------------
cmd_c:
        call    get_range_dest          ; BX:SI = source, DX:DI = destination, CX = length

compare_loop:
        mov     es,bx
        seg     es
        mov     al,[si]
        mov     es,dx
        seg     es
        cmp     al,[di]
        je      compare_next
        call    show_difference

compare_next:
        inc     di
        inc     si
        loop    compare_loop
        ret

;------------------------------------------------------------------------------
; Print address and contents of both cells (BX:SI and DX:DI)
;------------------------------------------------------------------------------
show_difference:
        mov     es,bx
        push    bx
        mov     bx,si
        call    put_address             ; print ES:BX as segment:offset
        seg     es
        mov     al,[bx]
        call    put_hex8                ; print AL hexadecimal
        mov     al,#0x20                ; blank
        call    put_char
        mov     es,dx
        mov     bx,di
        seg     es
        mov     al,[bx]
        call    put_hex8                ; print AL hexadecimal
        mov     al,#0x20                ; blank
        call    put_char
        call    put_address             ; print ES:BX as segment:offset
        call    new_line
        pop     bx
        ret

range2_error:
        br      err_syntax
        br      err_write

;------------------------------------------------------------------------------
; Command M range,address - move memory with check
;------------------------------------------------------------------------------
cmd_m:
        call    get_range_dest
        xchg    bx,di                   ; DI:SI = source, DX:BX = destination

move_loop:
        mov     es,di
        seg     es
        mov     al,[si]
        mov     es,dx
        call    write_verify            ; write and verify
        je      move_next
        call    show_difference         ; not equal: print both cells

move_next:
        inc     si
        inc     bx
        loop    move_loop
        ret

;------------------------------------------------------------------------------
; Read "range,address" for C and M
; Returns BX:SI = source, DX:DI = destination, CX = length. If only one source
; address is given, the repeat factor is the length.
;------------------------------------------------------------------------------
get_range_dest:
        call    get_range               ; ES:BX = start, CX = length
        call    skip_blanks             ; DL = first character that is not a blank
        cmp     dl,#',                  ; ","
        jne     range2_error
        call    next_char               ; go to the next character (DL)
        push    bx
        push    es
        call    get_address             ; ES:BX = address
        test    byte ptr [expr_flags],#0x40  ; was there an expression?
        je      range2_error
        push    es
        mov     di,bx
        call    at_end                  ; CF = 1: end of the command
        ja      range2_error
        pop     dx                      ; DX = destination segment
        pop     bx                      ; BX = source segment
        pop     si                      ; SI = source offset
        cmp     cx,#1
        jne     range_dest_exit
        mov     cx,[rep_count]

range_dest_exit:
        ret
        .byte   0xff                    ; fill up to the next paragraph

;------------------------------------------------------------------------------
; Command F range,data - find a byte sequence or a string
;------------------------------------------------------------------------------
cmd_f:
        call    get_range               ; ES:BX = start, CX = length
        cmp     cx,#1
        jne     find_pattern
        mov     cx,[rep_count]

find_pattern:
        call    skip_blanks             ; DL = first character that is not a blank
        cmp     dl,#',
        jne     param_error
        call    next_char               ; go to the next character (DL)
        mov     ah,#0                   ; number of digits
        mov     si,#bp_data             ; pattern goes to bp_data

find_digit:
        call    skip_blanks             ; DL = first character that is not a blank
        mov     al,dl
        sub     al,#0x30
        cmp     al,#0x0a
        jb      find_store
        cmp     al,#0x11
        jb      find_ready
        sub     al,#7
        cmp     al,#0x0f
        ja      find_ready

find_store:
        call    next_char               ; go to the next character (DL)
        cmp     ah,#0x20                ; at most 32 digits = 16 bytes
        je      param_error
        inc     ah
        test    ah,#1                   ; second digit of a byte?
        je      find_low_digit
        mov     [si],al
        jmp     find_digit

find_low_digit:
        mov     dl,al
        mov     al,[si]
        rol     al,#1                   ; first digit to the upper half
        rol     al,#1
        rol     al,#1
        rol     al,#1
        or      al,dl
        mov     [si],al
        inc     si
        jmp     find_digit

find_ready:
        call    at_end                  ; CF = 1: end of the command
        ja      param_error
        mov     si,bx
        mov     di,#bp_data
        clc
        cmp     ah,#1                   ; a single digit is allowed, else the number must be even
        je      find_start
        test    ah,#1
        jne     param_error

find_start:
        inc     ah
        rcr     ah,#1                   ; DX = number of bytes
        mov     dl,ah
        mov     dh,#0

find_loop:
        mov     bx,dx
        dec     bx                      ; compare from the last byte to the first

find_compare:
        seg     es
        mov     al,[bx+si]
        cmp     al,[bx+di]
        jne     find_next
        dec     bx
        cmp     bl,#0xff
        jne     find_compare
        mov     bx,si                   ; found: print the address
        call    put_address             ; print ES:BX as segment:offset
        call    new_line

find_next:
        inc     si
        loop    find_loop
        ret

param_error:
        br      err_syntax

;------------------------------------------------------------------------------
; Command I[W] port - read a byte or word from a port, rep_count times
;------------------------------------------------------------------------------
cmd_i:
        call    cur_char                ; DL = current character
        cmp     dl,#'W                  ; W = word
        je      in_word
        call    get_port

in_byte_loop:
        in      al,dx
        call    put_hex8                ; print AL hexadecimal
        call    new_line
        loop    in_byte_loop
        ret

in_word:
        call    next_char               ; go to the next character (DL)
        call    get_port

in_word_loop:
        in      ax,dx
        call    put_hex16               ; print AX hexadecimal
        call    new_line
        loop    in_word_loop
        ret

;------------------------------------------------------------------------------
; Read a port number: DX = port, CX = repeat factor
;------------------------------------------------------------------------------
get_port:
        call    get_expr                ; BX = value of the expression
        test    byte ptr [expr_flags],#0x40  ; was there an expression?
        je      param_error
        call    skip_blanks             ; DL = first character that is not a blank
        call    at_end                  ; CF = 1: end of the command
        ja      param_error
        mov     dx,bx
        mov     cx,[rep_count]
        ret

;------------------------------------------------------------------------------
; Command O[W] port,data - write a byte or word to a port, rep_count times
;------------------------------------------------------------------------------
cmd_o:
        call    cur_char                ; DL = current character
        cmp     dl,#'W                  ; W = word
        je      out_word
        call    get_port_data

out_byte_loop:
        out     dx,al
        loop    out_byte_loop
        ret

out_word:
        call    next_char               ; go to the next character (DL)
        call    get_port_data

out_word_loop:
        out     dx,ax
        loop    out_word_loop
        ret

;------------------------------------------------------------------------------
; Read "port,data": DX = port, AX = data, CX = repeat factor
;------------------------------------------------------------------------------
get_port_data:
        call    get_expr                ; BX = value of the expression
        test    byte ptr [expr_flags],#0x40  ; was there an expression?
        je      param_error
        push    bx
        call    skip_blanks             ; DL = first character that is not a blank
        cmp     dl,#',
        jne     param_error
        call    next_char               ; go to the next character (DL)
        call    get_expr                ; BX = value of the expression
        test    byte ptr [expr_flags],#0x40  ; was there an expression?
        je      param_error
        mov     ax,bx
        pop     dx
        mov     cx,[rep_count]
        ret
        .byte   0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff  ; fill up to the next paragraph

;------------------------------------------------------------------------------
; Command P[T|S|Q] list - print numbers and texts
; P: hexadecimal, PT: unsigned decimal, PS: signed decimal, PQ: rest of the
; line as it is. Elements: expression, segment:offset, 'text'.
;------------------------------------------------------------------------------
cmd_p:
        call    cur_char                ; DL = current character
        mov     cl,#0x20                ; " " = hexadecimal
        cmp     dl,#'T
        je      print_type
        cmp     dl,#'Q
        je      print_type
        cmp     dl,#'S
        jne     print_next

print_type:
        mov     cl,dl
        call    next_char               ; go to the next character (DL)

print_next:
        call    skip_blanks             ; DL = first character that is not a blank
        call    at_end                  ; CF = 1: end of the command
        ja      print_comma

print_end:
        call    new_line
        ret

print_comma:
        cmp     dl,#',                  ; a comma prints a blank
        jne     print_text
        call    next_char               ; go to the next character (DL)
        mov     al,#0x20                ; blank
        call    put_char
        jmp     print_next

print_text:
        cmp     dl,#0x27                ; "'" starts a text
        jne     print_quote
        call    next_char               ; go to the next character (DL)

print_text_loop:
        call    cur_char                ; DL = current character
        cmp     dl,#0x0d                ; end of the line?
        je      print_end
        cmp     dl,#0x27
        jne     print_text_char
        call    next_char               ; go to the next character (DL)
        call    cur_char                ; DL = current character
        cmp     dl,#0x27                ; two quotes = one quote in the text
        je      print_text_char
        jmp     print_next

print_text_char:
        mov     al,dl
        call    put_char
        call    next_char               ; go to the next character (DL)
        jmp     print_text_loop

print_quote:
        cmp     cl,#'Q
        jne     print_value

print_quote_loop:
        mov     al,dl
        call    put_char
        call    next_char               ; go to the next character (DL)
        call    cur_char                ; DL = current character
        cmp     dl,#0x0d                ; end of the line?
        je      print_end
        jmp     print_quote_loop

print_value:
        call    get_address             ; ES:BX = address
        test    byte ptr [expr_flags],#0x40  ; was there an expression?
        jne     print_value_ok
        br      err_syntax

print_value_ok:
        test    byte ptr [expr_flags],#0x80  ; with segment: print as address
        je      print_hex
        call    put_address             ; print ES:BX as segment:offset
        jmp     print_next

print_hex:
        cmp     cl,#0x20
        jne     print_dec
        mov     ax,bx
        call    put_hex16               ; print AX hexadecimal
        br      print_next

print_dec:
        cmp     cl,#'S                  ; PS: signed
        jne     print_dec_abs
        or      bx,bx
        jns     print_dec_abs
        mov     al,#0x2d                ; "-"
        call    put_char
        neg     bx

print_dec_abs:
        mov     ax,bx
        call    put_dec                 ; print AX decimal
        br      print_next
        .byte   0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff  ; fill up to the next paragraph

;------------------------------------------------------------------------------
; Command G [start][,breakpoint...] - start a program
; A breakpoint is an address or, in parentheses, a range of up to 16 bytes
; that is watched for changes. With a watch the program runs in single steps.
; Up to 4 entries.
;------------------------------------------------------------------------------
cmd_g:
        mov     es,[sav_cs]
        mov     bx,[sav_ip]             ; default start CS:IP
        call    get_address             ; ES:BX = address
        mov     [sav_cs],es
        mov     [sav_ip],bx
        mov     dh,#0x40                ; bit 4 of the new flags: a breakpoint at the start address, bit 5: memory
                                        ; watch
        mov     di,#0xffea              ; -22: index before the first entry

go_next:
        add     di,#0x16
        call    at_end                  ; CF = 1: end of the command
        jnb     go_param
        br      go_start

go_param:
        cmp     di,#0x58                ; table full (4 entries)
        je      go_error
        call    cur_char                ; DL = current character
        cmp     dl,#',
        jne     go_error
        call    next_char               ; go to the next character (DL)
        call    skip_blanks             ; DL = first character that is not a blank
        cmp     dl,#'(                  ; "(": memory watch
        je      go_watch
        mov     es,[sav_cs]
        mov     bx,[sav_ip]
        call    get_address             ; ES:BX = address
        test    byte ptr [expr_flags],#0x40  ; was there an expression?
        je      go_error
        mov     byte ptr [di+bp_type],#1  ; type 1 = breakpoint
        mov     [di+bp_ofs],bx
        mov     [di+bp_seg],es
        seg     es
        mov     al,[bx]
        mov     [di+bp_len],al          ; original byte
        cmp     bx,[sav_ip]             ; breakpoint at the start address?
        jne     go_next
        mov     bx,es
        cmp     bx,[sav_cs]
        jne     go_next
        or      dh,#0x10                ; then one step is needed first
        jmp     go_next

go_error:
        br      err_syntax

go_watch:
        or      dh,#0x20
        call    next_char               ; go to the next character (DL)
        push    dx
        call    get_range               ; ES:BX = start, CX = length
        pop     dx
        mov     byte ptr [di+bp_type],#2  ; type 2 = memory watch
        mov     [di+bp_ofs],bx
        mov     [di+bp_seg],es
        or      cx,cx                   ; length 1 ... 16
        je      go_error
        cmp     cx,#0x10
        ja      go_error
        mov     [di+bp_len],cl
        call    cur_char                ; DL = current character
        cmp     dl,#')                  ; ")"
        jne     go_error
        call    next_char               ; go to the next character (DL)
        push    si
        push    di
        mov     ax,es                   ; copy the area to bp_data (DS and ES exchanged)
        push    ds
        pop     es
        mov     ds,ax
        mov     si,bx
        lea     di,[di+bp_data]
        cld
        rep
        movsb
        mov     ax,es
        push    ds
        pop     es
        mov     ds,ax
        pop     di
        pop     si
        br      go_next

go_start:
        mov     byte ptr [di+bp_type],#0  ; end of the table
        or      [mon_flags],dh
        mov     byte ptr [step_flags],#0  ; no options of N
        test    dh,#0x10                ; start address = breakpoint: execute one instruction first
        je      go_set
        br      step_exec

;------------------------------------------------------------------------------
; Write INT 3 to all breakpoints and start the program
;------------------------------------------------------------------------------
go_set:
        mov     di,#0xffea

go_set_loop:
        add     di,#0x16
        cmp     byte ptr [di+bp_type],#1
        jb      go_run
        jne     go_set_loop
        mov     es,[di+bp_seg]
        mov     bx,[di+bp_ofs]
        mov     al,#0xcc                ; INT 3
        call    write_verify            ; write AL to ES:BX and check it
        je      go_set_loop
        call    bp_remove               ; not writable: remove the others, message
        and     byte ptr [mon_flags],#0x81
        br      err_write

go_run:
        test    byte ptr [mon_flags],#0x20  ; watch active: single step
        je      go_resume
        br      step_exec

go_resume:
        br      resume
        .byte   0xff                    ; fill up to the next paragraph

;------------------------------------------------------------------------------
; Command T range[,start] - transmit memory to the host computer
;------------------------------------------------------------------------------
cmd_t:
        call    get_range               ; ES:BX = start, CX = length
        call    skip_blanks             ; DL = first character that is not a blank
        cmp     dl,#',
        jne     transmit_no_start
        push    es
        push    bx
        call    next_char               ; start address
        call    get_address             ; ES:BX = address
        call    at_end                  ; CF = 1: end of the command
        ja      transmit_error
        mov     al,#0xde                ; record with the start address (see load_record)
        call    put_char
        mov     ax,#4                   ; length 4
        call    send_word
        mov     ax,#0xffff              ; segment FFFF, offset FFFF
        call    send_word
        call    send_word
        mov     ax,bx                   ; IP
        call    send_word
        mov     ax,es                   ; CS
        call    send_word
        pop     bx
        pop     es
        jmp     transmit_data
        nop                             ; padding: the assembler had reserved a long jump

transmit_no_start:
        call    at_end                  ; CF = 1: end of the command
        ja      transmit_error

transmit_data:
        mov     al,#0xde                ; data record
        call    put_char
        mov     ax,cx                   ; length
        call    send_word
        mov     ax,bx                   ; offset
        call    send_word
        mov     ax,es                   ; segment
        call    send_word

transmit_loop:
        seg     es
        mov     al,[bx]
        call    put_char
        inc     bx
        loop    transmit_loop
        mov     al,#0xc9                ; C9 = end
        call    put_char
        ret

transmit_error:
        br      err_syntax

;------------------------------------------------------------------------------
; Send the word AX, low byte first
;------------------------------------------------------------------------------
send_word:
        push    ax
        call    put_char
        mov     al,ah
        call    put_char
        pop     ax
        ret
        .byte   0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff  ; fill up to the next paragraph

;------------------------------------------------------------------------------
; Command U: call the user routine
; Parameters on the stack: repeat factor and far pointer to the SAVE area. The
; routine has to remove them (RETF 6).
;------------------------------------------------------------------------------
cmd_u:
        mov     ax,[user_vec_u]
        or      ax,[user_vec_u+2]
        je      user_undefined          ; no routine defined: "Bad Command"
        push    word ptr [rep_count]
        push    ds
        lea     ax,[sav_ax]
        push    ax
        callf   [user_vec_u]
        ret

;------------------------------------------------------------------------------
; Command V: call the user routine
;------------------------------------------------------------------------------
cmd_v:
        mov     ax,[user_vec_v]
        or      ax,[user_vec_v+2]
        je      user_undefined
        push    word ptr [rep_count]
        push    ds
        lea     ax,[sav_ax]
        push    ax
        callf   [user_vec_v]
        ret

;------------------------------------------------------------------------------
; Command W: call the user routine
;------------------------------------------------------------------------------
cmd_w:
        mov     ax,[user_vec_w]
        or      ax,[user_vec_w+2]
        je      user_undefined
        push    word ptr [rep_count]
        push    ds
        lea     ax,[sav_ax]
        push    ax
        callf   [user_vec_w]
        ret

user_undefined:
        br      err_command

;------------------------------------------------------------------------------
; Service: set the routine of a user command
; AL = 0: U, 1: V, 2: W; ES:BX = address. Bug: with AL > 2 the routine returns
; without POP DS, the far return then takes a wrong address.
;------------------------------------------------------------------------------
svc_uservec:
        push    ds
        seg     cs
        mov     ds,[mon_dseg]
        cmp     al,#3
        jnb     uservec_exit
        xor     ah,ah
        push    si
        mov     si,ax
        shl     si,#1                   ; 4 bytes per entry
        shl     si,#1
        mov     [si+user_vec_u],bx
        mov     [si+user_vec_u+2],es
        pop     si
        pop     ds

uservec_exit:
        retf
        .byte   0xff,0xff,0xff,0xff,0xff,0xff,0xff

;------------------------------------------------------------------------------
; Names of the flag bits from bit 15 to bit 0, X = not used
;------------------------------------------------------------------------------
flag_names:
        .ascii  "XXXXODITSZXAXPXC"

;------------------------------------------------------------------------------
; Command X[register[=value]] - show or change registers
;------------------------------------------------------------------------------
cmd_x:
        call    skip_blanks             ; DL = first character that is not a blank
        call    at_end                  ; CF = 1: end of the command
        jb      x_all
        jmp     x_one
        nop                             ; padding: the assembler had reserved a long jump

        ; X alone: table with 4 lines, the last line shows the flags
x_all:
        mov     dx,#4                   ; DX = lines
        mov     bx,#0

x_line:
        mov     cx,#4
        cmp     dx,#3                   ; the last two lines have only 3 registers
        jnb     x_register
        mov     cx,#3

x_register:
        seg     cs
        mov     ax,[bx+w_reg_names]
        call    put_char
        mov     al,ah
        call    put_char
        mov     al,#0x3d                ; "="
        call    put_char
        mov     ax,[bx+sav_ax]
        call    put_hex16               ; print AX hexadecimal
        mov     al,#0x20                ; blank
        call    put_char
        add     bx,#8                   ; next column is 4 registers further
        loop    x_register
        sub     bx,#0x1e                ; back to the start of the next line
        cmp     dx,#3
        jnb     x_flags
        add     bx,#8

x_flags:
        jne     x_line_end              ; after AX ... FL: flags
        push    bx
        push    dx
        mov     al,#0x3d                ; '='
        call    put_char
        mov     bx,#flag_names          ; "XXXXODITSZXAXPXC"
        mov     dx,[sav_fl]
        mov     cx,#0x10                ; 16 bits

x_flag_loop:
        seg     cs
        mov     ah,[bx]
        cmp     ah,#'X
        je      x_flag_next
        mov     al,#0x20                ; blank
        call    put_char
        mov     al,ah
        call    put_char
        shl     dx,#1                   ; value of the bit
        mov     al,#0x30
        adc     al,#0
        call    put_char
        shr     dx,#1

x_flag_next:
        inc     bx
        shl     dx,#1
        loop    x_flag_loop
        pop     dx
        pop     bx

x_line_end:
        call    new_line
        dec     dx
        jne     x_line
        ret

        ; X with a register name
x_one:
        mov     si,[line_ptr]
        mov     ax,[si]
        call    find_register
        mov     di,bx
        jne     x_npx                   ; not a CPU register: coprocessor
        call    next_char               ; go to the next character (DL)
        call    next_char               ; go to the next character (DL)
        call    skip_blanks             ; DL = first character that is not a blank
        call    at_end                  ; CF = 1: end of the command
        ja      x_assign
        call    put_char                ; print the name
        mov     al,ah
        call    put_char
        mov     al,#0x3d                ; '='
        call    put_char
        mov     ax,[di+sav_ax]          ; current value
        call    put_hex16               ; print AX hexadecimal
        mov     al,#0x2d                ; "-": wait for a new value
        call    put_char
        call    read_answer             ; read a line into the second buffer
        call    get_expr                ; BX = value of the expression
        call    cur_char                ; DL = current character
        call    restore_line            ; back to the command line
        cmp     dl,#0x0d                ; end of the line?
        je      x_store
        br      err_expression

x_assign:
        cmp     dl,#'=                  ; "="
        je      x_assign_value
        br      err_syntax

x_assign_value:
        call    next_char               ; go to the next character (DL)
        call    get_expr                ; BX = value of the expression
        call    at_end                  ; CF = 1: end of the command
        jb      x_store
        br      err_syntax

x_no_npx:
        br      err_npx

x_store:
        test    byte ptr [expr_flags],#0x40  ; no value: unchanged
        je      x_exit
        mov     [di+sav_ax],bx

x_exit:
        ret

x_npx:
        test    byte ptr [npx_flags],#1 ; coprocessor present?
        je      x_no_npx
        seg     cs
        cmp     byte ptr [cfg_npx_cmds],#0
        je      x_no_npx
        br      npx_registers
        .byte   0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff
        .byte   0xff

;------------------------------------------------------------------------------
; Data of the commands S and D
;------------------------------------------------------------------------------
txt_dash:
        .asciz  " - "

s_types:
        .byte   0x57,0,0x49,0           ; data types of S: W word, I short/word integer, SI, LI, SR, LR, TR, T
                                        ; (the last ones need an 8087)
        .asciz  "SI"
        .asciz  "LI"
        .asciz  "SR"
        .asciz  "LR"
        .asciz  "TR"
        .byte   0x54,0,0

s_sizes:
        .byte   1,2,2,4,8,4,8,0x0a      ; size of the data types in bytes, 0 = byte
        .byte   0x0a

s_show:
        .word   show_byte               ; routines that show a value: byte, word, coprocessor
        .word   show_word
        .word   show_npx

s_enter:
        .word   enter_byte              ; routines that read and store a value
        .word   enter_word
        .word   enter_npx

s_npx_digits:
        .byte   6,0x0b,0x12,7,0x0f,0x12,0x12  ; digits, only used for the coprocessor types

;------------------------------------------------------------------------------
; Command S[type] address[=value/value...] - show and change memory
; type index 0 = byte, 1 = word, 2 ... = coprocessor types. A comma goes to
; the next element, CR ends.
;------------------------------------------------------------------------------
cmd_s:
        push    cs
        pop     es
        mov     di,#s_types             ; "W"
        call    find_word
        jnb     s_type_found            ; found?
        mov     ax,#0                   ; no type: bytes
        jmp     s_address
        nop                             ; padding: the assembler had reserved a long jump

s_type_found:
        inc     ax

s_address:
        push    ax
        mov     es,[sav_cs]
        mov     bx,[sav_ip]
        call    get_address             ; ES:BX = address
        pop     si
        mov     di,si
        mov     [s_type],si
        cmp     si,#2                   ; all coprocessor types use the same routine (index 2)
        jb      s_type_index
        mov     di,#2

s_type_index:
        shl     di,#1
        mov     [s_index],di
        cmp     dl,#'=                  ; "=": enter values without display
        jne     s_comma
        call    next_char               ; go to the next character (DL)
        call    enter_values
        call    at_end                  ; CF = 1: end of the command
        jnb     s_error

s_exit:
        ret

s_error:
        br      err_syntax

s_comma:
        cmp     dl,#',
        jne     s_no_comma
        call    next_char               ; go to the next character (DL)
        jmp     s_next
        nop                             ; padding: the assembler had reserved a long jump

s_no_comma:
        call    at_end                  ; CF = 1: end of the command
        jnb     s_error

s_next:
        mov     di,[s_index]            ; show the value
        seg     cs
        call    word ptr [di+s_show]
        cmp     di,#4                   ; longer formats: new line and indent
        jb      s_ask
        push    ax
        push    si
        mov     si,[s_type]
        lea     ax,[si-2]
        cmp     ax,#3
        jb      s_ask_pop
        call    new_line
        mov     ax,#0x0b
        call    tab_to

s_ask_pop:
        pop     si
        pop     ax

s_ask:
        push    di
        mov     di,#txt_dash            ; " - "
        call    put_text
        pop     di
        call    read_answer             ; new value
        call    enter_values
        call    restore_line            ; back to the command line
        mov     al,dl
        cmp     al,#',                  ; comma: next element
        jne     s_last
        call    new_line
        jmp     s_next

s_last:
        cmp     al,#0x0d
        je      s_exit
        jmp     s_error

;------------------------------------------------------------------------------
; Print the address ES:BX and two more blanks
;------------------------------------------------------------------------------
show_address:
        call    put_address             ; print ES:BX as segment:offset
        mov     al,#0x20                ; blank
        call    put_char
        call    put_char
        ret

;------------------------------------------------------------------------------
; S: show a word
;------------------------------------------------------------------------------
show_word:
        call    show_address
        seg     es
        mov     ax,[bx]
        call    put_hex16               ; print AX hexadecimal
        ret

;------------------------------------------------------------------------------
; S: show a byte
;------------------------------------------------------------------------------
show_byte:
        call    show_address
        seg     es
        mov     al,[bx]
        call    put_hex8                ; print AL hexadecimal
        ret

;------------------------------------------------------------------------------
; S: show a coprocessor value
;------------------------------------------------------------------------------
show_npx:
        test    byte ptr [npx_flags],#1 ; coprocessor present?
        je      npx_missing
        seg     cs
        cmp     byte ptr [cfg_npx_cmds],#0
        je      npx_missing
        call    show_address
        mov     si,[s_type]
        mov     ax,[npx_size]
        seg     cs
        mov     cl,[si+0x137d]
        mov     ch,#0
        cmp     cx,ax
        jb      show_npx_call
        xchg    ax,cx

show_npx_call:
        lea     ax,[si-2]
        call    npx_show
        ret

npx_missing:
        br      err_npx

;------------------------------------------------------------------------------
; S: read a list of values separated by "/" and store them, rep_count times
;------------------------------------------------------------------------------
enter_values:
        mov     bp,[line_ptr]
        mov     cx,[rep_count]
        or      cx,cx                   ; without a factor once
        jne     enter_repeat
        mov     cx,#1

enter_repeat:
        mov     [line_ptr],bp           ; again from the start of the list

enter_loop:
        call    skip_blanks             ; DL = first character that is not a blank
        mov     al,dl
        cmp     al,#',                  ; "," or "/" without value: leave it unchanged
        je      enter_next
        cmp     al,#'/
        je      enter_next
        cmp     al,#0x0d
        je      enter_exit
        mov     di,[s_index]
        seg     cs
        call    word ptr [di+s_enter]

enter_next:
        mov     si,[s_type]
        seg     cs
        mov     al,[si+s_sizes]
        cbw
        add     bx,ax                   ; address of the next element
        call    skip_blanks             ; DL = first character that is not a blank
        cmp     dl,#'/                  ; "/"
        jne     enter_again
        call    next_char               ; go to the next character (DL)
        jmp     enter_loop

enter_again:
        loop    enter_repeat

enter_exit:
        ret

enter_error:
        br      err_write

;------------------------------------------------------------------------------
; S: read a word and store it
;------------------------------------------------------------------------------
enter_word:
        push    bx
        call    get_expr                ; BX = value of the expression
        xchg    ax,bx
        pop     bx
        call    check_value_end
        call    write_word              ; write AX to ES:BX and check it
        jne     enter_error
        ret

;------------------------------------------------------------------------------
; S: read a byte and store it
;------------------------------------------------------------------------------
enter_byte:
        push    bx
        call    get_expr                ; BX = value of the expression
        xchg    ax,bx
        pop     bx
        call    check_value_end
        call    write_verify            ; write AL to ES:BX and check it
        jne     enter_error
        ret

;------------------------------------------------------------------------------
; S: read a coprocessor value and store it
;------------------------------------------------------------------------------
enter_npx:
        test    byte ptr [npx_flags],#1 ; coprocessor present?
        je      npx_missing
        seg     cs
        cmp     byte ptr [cfg_npx_cmds],#0
        je      npx_missing
        mov     si,[s_type]
        lea     ax,[si-2]
        call    npx_input
        lea     ax,[si-2]
        call    npx_store
        ret

;------------------------------------------------------------------------------
; Is the current character a valid end of a value (CR , / ; >)?
;------------------------------------------------------------------------------
check_value_end:
        push    ax
        push    dx
        call    skip_blanks             ; DL = first character that is not a blank
        mov     al,dl
        cmp     al,#0x0d
        je      value_end_ok
        cmp     al,#'/
        je      value_end_ok
        cmp     al,#';
        je      value_end_ok
        cmp     al,#'>
        je      value_end_ok
        cmp     al,#',
        je      value_end_ok
        br      s_error

value_end_ok:
        pop     dx
        pop     ax
        ret
        .byte   0xff                    ; fill up to the next paragraph

;------------------------------------------------------------------------------
; Command D[type] range[,] - display memory
; Types: none = bytes and characters, W = words, X = disassembler, coprocessor
; types as in S.
;------------------------------------------------------------------------------
cmd_d:
        call    cur_char                ; DL = current character
        cmp     dl,#'X                  ; X
        jne     d_no_x
        br      d_code

d_no_x:
        cmp     dl,#'W
        je      d_words
        call    d_npx                   ; coprocessor types
        jnb     d_exit
        call    get_d_range
        cmp     cx,#1                   ; no range: repeat factor = number of bytes
        jne     d_count
        mov     cx,[rep_count]

d_count:
        mov     [rep_count],cx

d_line:
        mov     dh,#0                   ; DH = column
        push    bx
        call    put_address             ; print ES:BX as segment:offset

d_byte:
        seg     es
        mov     al,[bx]
        call    put_hex8                ; print AL hexadecimal
        mov     al,#0x20                ; blank
        call    put_char
        add     dh,#3
        inc     bx
        dec     cx
        je      d_fill
        test    bl,#0x0f                ; end of the line at a multiple of 16
        jne     d_byte

d_fill:
        mov     al,#0x20                ; blanks up to the character column
        call    put_char
        inc     dh
        cmp     dh,#0x31
        jne     d_fill
        mov     al,#0x2a                ; "*"
        call    put_char
        pop     si

d_char:
        seg     es
        mov     al,[si]
        cmp     al,#0x20                ; only printable characters
        jb      d_dot
        cmp     al,#0x7e
        jb      d_char_put

d_dot:
        mov     al,#0x2e                ; '.'

d_char_put:
        call    put_char
        inc     si
        cmp     si,bx
        jne     d_char
        mov     al,#0x2a                ; '*'
        call    put_char
        cmp     cx,#0
        je      d_more
        call    new_line
        jmp     d_line

d_more:
        call    ask_more                ; with a comma: next block?
        jnb     d_exit
        call    new_line
        jmp     d_line

d_exit:
        ret

        ; Display words
d_words:
        call    next_char               ; go to the next character (DL)
        call    get_d_range
        cmp     cx,#1
        jne     d_word_count
        mov     cx,[rep_count]
        add     cx,cx                   ; repeat factor counts words

d_word_count:
        mov     [rep_count],cx

d_word_line:
        call    put_address             ; print ES:BX as segment:offset

d_word:
        seg     es
        mov     ax,[bx]
        call    put_hex16               ; print AX hexadecimal
        mov     al,#0x20                ; blank
        call    put_char
        add     bx,#2
        sub     cx,#2
        jb      d_word_more
        je      d_word_more
        test    bl,#0x0e
        jne     d_word
        call    new_line
        jmp     d_word_line

d_word_more:
        call    ask_more                ; CF = 1: continue
        jnb     d_exit
        call    new_line
        jmp     d_word_line

        ; Disassemble. DI = 0: CX = end address, DI = 1: CX = number of instructions
d_code:
        call    next_char               ; go to the next character (DL)
        call    get_d_range
        cmp     cx,#1
        je      d_code_count
        mov     [rep_count],cx
        mov     di,#0
        jmp     d_code_block
        nop                             ; padding: the assembler had reserved a long jump

d_code_count:
        mov     cx,[rep_count]
        mov     di,#1

d_code_block:
        cmp     di,#1
        je      d_code_loop
        add     cx,bx

d_code_loop:
        push    dx
        push    cx
        push    di
        call    show_instr              ; print one instruction, BX = next one
        pop     di
        pop     cx
        pop     dx
        cmp     di,#1
        je      d_code_next
        cmp     bx,cx
        jb      d_code_loop
        jmp     d_code_more
        nop                             ; padding: the assembler had reserved a long jump

d_code_next:
        loop    d_code_loop

d_code_more:
        call    ask_more                ; CF = 1: continue
        jb      d_code_block
        ret

;------------------------------------------------------------------------------
; Read the range of D and a comma behind it
;------------------------------------------------------------------------------
get_d_range:
        push    dx
        mov     byte ptr [d_comma],#0
        call    get_range               ; ES:BX = start, CX = length
        call    skip_blanks             ; DL = first character that is not a blank
        cmp     dl,#',
        jne     d_range_end
        mov     byte ptr [d_comma],#0xff
        call    next_char               ; go to the next character (DL)

d_range_end:
        call    at_end                  ; CF = 1: end of the command
        ja      d_error
        pop     dx
        ret

;------------------------------------------------------------------------------
; If D was entered with a comma: ask whether to go on. CF = 1: continue
;------------------------------------------------------------------------------
ask_more:
        push    dx
        cmp     byte ptr [d_comma],#0
        je      ask_no
        mov     al,#0x20                ; blank
        call    put_char
        mov     al,#0x2d                ; '-'
        call    put_char
        call    read_answer             ; read a line into the second buffer
        call    skip_blanks             ; DL = first character that is not a blank
        call    restore_line            ; back to the command line
        cmp     dl,#',                  ; a comma continues
        jne     ask_end
        mov     cx,[rep_count]
        stc
        jmp     ask_exit
        nop                             ; padding: the assembler had reserved a long jump

ask_no:
        call    new_line

ask_end:
        clc

ask_exit:
        pop     dx
        ret

d_error:
        br      err_syntax

d_types:
        .byte   0x49,0                  ; coprocessor data types of D
        .asciz  "SI"
        .asciz  "LI"
        .asciz  "SR"
        .asciz  "LR"
        .asciz  "TR"
        .byte   0x54,0,0

d_type_info:
        .byte   0,2,1,4,2,8,3,4         ; 2 bytes per type: size in bytes, elements per line
        .byte   4,8,5,0x0a,6,0x0a

;------------------------------------------------------------------------------
; D with a coprocessor type; CF = 1: no such type
;------------------------------------------------------------------------------
d_npx:
        push    cs
        pop     es
        mov     di,#d_types             ; "I"
        call    find_word
        jnb     d_npx_found
        ret

d_npx_found:
        test    byte ptr [npx_flags],#1 ; 8087 present?
        je      d_npx_missing
        seg     cs                      ; and commands generated?
        cmp     byte ptr [cfg_npx_cmds],#0
        je      d_npx_missing
        mov     bx,ax
        shl     bx,#1
        seg     cs
        mov     dx,[bx+d_type_info]
        mov     bp,dx
        call    get_d_range
        mov     al,dh
        mov     ah,#0
        mov     dh,#0
        xchg    dx,cx
        cmp     dx,#1
        je      d_npx_2
        mov     ax,dx
        cmp     cx,dx
        jb      d_npx_1
        mov     cx,dx

d_npx_1:
        mov     dh,#1

d_npx_2:
        push    dx
        mul     word ptr [rep_count]
        pop     dx
        mov     [rep_count],ax
        xchg    ax,di
        mov     byte ptr [column],#1

d_npx_line:
        call    npx_display
        mov     di,[rep_count]
        call    ask_more                ; CF = 1: continue
        jnb     d_npx_exit
        call    new_line
        jmp     d_npx_line

d_npx_exit:
        ret

d_npx_missing:
        br      err_npx
        .byte   0xff,0xff,0xff,0xff,0xff,0xff

baud_codes:
        .ascii  "Ufx"                   ; "U" (55H) sent with 9600, 4800, 2400 baud and received with 9600 baud
