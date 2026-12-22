;==============================================================================
; mon_cmd.s - command loop, exceptions, single step, load protocol
;
; A7100 monitor/ACT ROM V1.1 (ZVE K2771.10), offset 0x0000 of segment F800
;==============================================================================

;------------------------------------------------------------------------------
; Constants at the start of the segment
;------------------------------------------------------------------------------
rom_start:
        .byte   0,0xff,0xff,0           ; meaning unknown, not referenced

mon_dseg:
        .word   0x0000                  ; segment of the monitor data and stack: 0000

reg_names:
        .ascii  "AXBXCXDXSPBPSIDICSDSSSESIPFL"  ; two letters per register, same order as sav_ax ff.

        ; Command letters. The position of the letter selects the routine in
        ; cmd_table.
cmd_letters:
        .asciz  "CDFGIMNOPSTXUVWB<>*"

cmd_table:
        .word   cmd_c                   ; C compare memory
        .word   cmd_d                   ; D display memory
        .word   cmd_f                   ; F find
        .word   cmd_g                   ; G go
        .word   cmd_i                   ; I input from port
        .word   cmd_m                   ; M move memory
        .word   cmd_n                   ; N single step
        .word   cmd_o                   ; O output to port
        .word   cmd_p                   ; P print
        .word   cmd_s                   ; S substitute memory
        .word   cmd_t                   ; T transmit memory to the host
        .word   cmd_x                   ; X examine/change registers
        .word   cmd_u                   ; U user command
        .word   cmd_v                   ; V user command
        .word   cmd_w                   ; W user command
        .word   cmd_b                   ; B boot
        .word   cmd_loop_begin          ; < start of a repeat loop
        .word   cmd_loop_end            ; > end of a repeat loop
        .word   cmd_comment             ; * comment, ignores the rest of the line

;------------------------------------------------------------------------------
; Interrupt type 0: division error
; All exception entries first call save_regs (far). It moves the registers of
; the interrupted program to the SAVE area sav_ax ... sav_fl, switches to the
; monitor stack and returns here with DS = SS = monitor data segment.
;------------------------------------------------------------------------------
int0_divide:
        callf   save_regs,ROMSEG
        call    get_flags               ; fetch the flags from the user stack
        mov     di,#msg_divide          ; "*Division by 0 attempted*"
        call    put_text
        br      show_break              ; print CS:IP and go to the command loop

;------------------------------------------------------------------------------
; Interrupt type 1: trap flag, single step of the commands N and G
; Reached after every instruction while the trap flag is set. Depending on
; mon_flags the step belongs to the start of G (step over a breakpoint), to a
; memory watch of G or to N.
;------------------------------------------------------------------------------
int1_step:
        callf   save_regs,ROMSEG
        mov     es,[sav_ss]             ; user stack: SS
        mov     bx,[sav_sp]             ; user stack: SP, points to the pushed flags
        seg     es
        mov     ax,[bx]
        and     ah,#0xfe                ; clear the trap flag in the saved flags
        mov     [sav_fl],ax
        add     word ptr [sav_sp],#2    ; drop the flags from the user stack
        test    byte ptr [mon_flags],#2 ; was the instruction replaced by INT 1 (patch_step)?
        je      step_own
        mov     ax,[patch_word]         ; yes: restore the original word
        sub     word ptr [sav_ip],#2    ; IP was behind the INT 1
        mov     bx,[sav_ip]
        mov     es,[sav_cs]
        seg     es
        mov     [bx],ax
        and     byte ptr [mon_flags],#0xfd  ; patch is removed

        ; A trap directly at an entry of an exception routine (pointers 0 to 4) or
        ; in save_regs belongs to the monitor itself: continue at once.
step_own:
        mov     ax,[sav_cs]
        cmp     ax,[0x000e]             ; segment of the type 3 vector
        jne     step_dispatch
        mov     ax,[sav_ip]
        cmp     ax,[0]                  ; INT 0
        je      step_resume
        cmp     ax,[0x0008]             ; NMI
        je      step_resume
        cmp     ax,[0x000c]             ; INT 3
        je      step_resume
        cmp     ax,[0x0010]             ; INTO
        je      step_resume
        cmp     ax,#save_regs           ; save_regs
        jne     step_dispatch

step_resume:
        jmpf    resume,ROMSEG

step_dispatch:
        test    byte ptr [mon_flags],#0x30  ; G active?
        jne     step_go
        test    byte ptr [mon_flags],#8 ; N active?
        jne     step_n
        jmpf    resume,ROMSEG

step_go:
        test    byte ptr [mon_flags],#0x10  ; first step of G, over a breakpoint at the start address?
        je      watch_check
        and     byte ptr [mon_flags],#0xef  ; that is done now: set the breakpoints and run
        br      go_set

        ; G with memory watch: compare every watched area with its copy
watch_check:
        mov     bx,#0

watch_next:
        cmp     byte ptr [bx+bp_type],#1  ; type of the entry: 0 = end, 1 = breakpoint, 2 = memory watch
        ja      watch_compare
        je      watch_skip
        br      step_exec               ; no change: execute the next instruction

watch_compare:
        mov     es,[bx+bp_seg]
        mov     di,[bx+bp_ofs]
        lea     si,[bx+bp_data]         ; copy taken when G was entered
        mov     cl,[bx+bp_len]          ; length of the area, 1 ... 16
        mov     ch,#0
        cld
        rep
        cmpsb
        je      watch_skip
        mov     di,#msg_break_with      ; "*Break* with"
        call    put_text
        mov     cl,[bx+bp_len]          ; print the address and the new contents of the area
        mov     bx,[bx+bp_ofs]
        call    put_address             ; print ES:BX as segment:offset
        mov     di,#msg_equal           ; "="
        call    put_text

watch_print:
        seg     es
        mov     al,[bx]
        call    put_hex8                ; print AL hexadecimal
        inc     bx
        loop    watch_print
        call    new_line
        call    bp_remove               ; remove the breakpoints
        jmp     step_leave
        nop                             ; padding: the assembler had reserved a long jump

watch_skip:
        add     bx,#0x16                ; one table entry has 22 bytes
        jmp     watch_next

;------------------------------------------------------------------------------
; N: one instruction has been executed, show the next one
;------------------------------------------------------------------------------
step_n:
        test    byte ptr [mon_flags],#2
        je      step_check_if           ; patch still set: let the program run on
        jmpf    resume,ROMSEG

step_check_if:
        test    byte ptr [step_flags],#4  ; Q given: keep interrupts disabled while stepping
        je      step_show
        test    byte ptr [sav_fl+1],#2  ; did the program enable interrupts?
        je      step_show
        or      byte ptr [step_flags],#8  ; remember this and clear IF for the next step
        and     byte ptr [sav_fl+1],#0xfd

step_show:
        mov     es,[sav_cs]
        mov     bx,[sav_ip]
        call    show_instr              ; disassemble the instruction at CS:IP
        test    al,#0x18                ; prefix or change of a segment register: no trap follows, show the next
                                        ; one, too
        jne     step_show_next
        test    al,#4                   ; NOP in front of a coprocessor instruction (form without WAIT, FNxxx)
        je      step_count
        inc     word ptr [sav_ip]       ; skip the NOP

step_count:
        dec     word ptr [rep_count]    ; repeat count of N
        jne     step_exec
        test    byte ptr [mon_flags],#4 ; N was entered with a comma: ask before going on
        je      step_end
        mov     al,#0x20                ; prompt " -"
        call    put_char
        mov     al,#0x2d                ; '-'
        call    put_char
        call    read_answer             ; read a line
        call    skip_blanks             ; DL = first character that is not a blank
        call    restore_line            ; restore the pointer of the command line
        cmp     dl,#',                  ; a comma continues with N
        je      step_again

step_end:
        call    new_line
        and     byte ptr [mon_flags],#1 ; all step modes off

step_leave:
        test    byte ptr [step_flags],#8  ; restore the interrupt flag if Q had cleared it
        je      to_cmd_next
        or      byte ptr [sav_fl+1],#2
        and     byte ptr [step_flags],#0xf0

to_cmd_next:
        br      cmd_next

step_show_next:
        call    show_instr
        test    al,#0x18
        jne     step_show_next
        jmp     step_count

step_again:
        mov     ax,[step_repeat]        ; comma: same number of steps again
        mov     [rep_count],ax

;------------------------------------------------------------------------------
; Prepare the execution of one instruction in step mode
; Normally the trap flag is enough. Calls (option P) and INT instructions
; (option O) are executed as one step, and the 8086 does not trap after a load
; of a segment register. In these cases an INT 1 (CD 01) is written behind the
; instruction.
;------------------------------------------------------------------------------
step_exec:
        mov     bx,[sav_ip]
        mov     es,[sav_cs]             ; ES:BX = CS:IP of the program
        seg     es
        mov     ax,[bx]
        cmp     al,#0xfa                ; CLI: the program wants interrupts disabled
        jne     step_prefix
        and     byte ptr [step_flags],#0xf7

step_prefix:
        and     al,#0xe7                ; segment override prefix 26, 2E, 36, 3E?
        cmp     al,#0x26
        jne     step_opcode
        inc     bx

step_opcode:
        seg     es
        mov     ax,[bx]
        test    byte ptr [step_flags],#1  ; option P: procedure calls as one step
        je      step_int
        cmp     al,#0xff                ; FF /2 or FF /3 = indirect CALL?
        jne     step_call_near
        mov     al,ah
        and     al,#0x30
        cmp     al,#0x10
        jne     step_call_near
        and     ah,#0xc7                ; mod and r/m
        cmp     ah,#6                   ; direct address: 16-bit displacement
        je      call_len4
        and     ah,#0xc0                ; mod = 0: no displacement
        je      patch_step
        cmp     ah,#0xc0                ; mod = 3: register
        je      patch_step
        cmp     ah,#0x40                ; mod = 1: 8-bit displacement
        je      call_len3

call_len4:
        inc     bx

call_len3:
        inc     bx
        jmp     patch_step
        nop                             ; padding: the assembler had reserved a long jump

step_call_near:
        seg     es
        mov     ax,[bx]
        cmp     al,#0xe8                ; CALL near, 3 bytes
        jne     step_call_far
        inc     bx
        jmp     patch_step
        nop                             ; padding: the assembler had reserved a long jump

step_call_far:
        cmp     al,#0x9a                ; CALL far, 5 bytes
        jne     step_int
        add     bx,#3
        jmp     patch_step
        nop                             ; padding: the assembler had reserved a long jump

step_int:
        test    byte ptr [step_flags],#2  ; option O: INT as one step
        je      step_rep
        cmp     al,#0xcd                ; INT n, 2 bytes
        je      patch_step

step_rep:
        cmp     al,#0xf2                ; REPNE and REP with a one byte string instruction, 2 bytes
        je      patch_step
        cmp     al,#0xf3
        je      patch_step
        cmp     ax,#0x168e              ; MOV SS,[addr] followed by MOV SP,imm
        jne     step_ss_sp
        seg     es
        cmp     byte ptr [bx+4],#0xbc
        jne     step_ss_sp
        add     bx,#5                   ; both instructions as one step
        jmp     patch_step

step_ss_sp:
        cmp     ax,#0x168e              ; MOV SS,[addr] followed by MOV SP,ES:[addr]
        jne     step_trap
        seg     es
        cmp     word ptr [bx+4],#0x8b26
        jne     step_trap
        seg     es
        cmp     byte ptr [bx+6],#0x26
        jne     step_trap
        add     bx,#7
        jmp     patch_step

step_trap:
        or      byte ptr [sav_fl+1],#1  ; set the trap flag and return to the program
        jmpf    resume,ROMSEG

patch_step:
        add     bx,#2                   ; length 2 + BX
        seg     es
        mov     ax,[bx]
        mov     [patch_word],ax         ; save the original word
        mov     ax,#0x01cd              ; bytes CD 01 = INT 1
        call    write_word              ; write AX to ES:BX and check it
        je      patch_done
        br      err_write               ; "Cannot write in Location": program in ROM

patch_done:
        mov     [patch_ofs],bx
        mov     [patch_seg],es
        or      byte ptr [mon_flags],#2
        jmpf    resume,ROMSEG

;------------------------------------------------------------------------------
; Interrupt type 2: NMI, for example a parity error of the memory
;------------------------------------------------------------------------------
int2_nmi:
        callf   save_regs,ROMSEG
        call    get_flags               ; fetch the flags from the user stack
        mov     di,#msg_nmi             ; "*NMI occurred*"
        call    put_text
        jmp     show_break

;------------------------------------------------------------------------------
; Interrupt type 3: breakpoint or INT 3 in the program
; If the address is a breakpoint of G, IP is set back to the replaced
; instruction. After a programmed INT 3, IP stays behind the INT 3.
;------------------------------------------------------------------------------
int3_break:
        callf   save_regs,ROMSEG
        call    get_flags               ; fetch the flags from the user stack
        mov     di,#0                   ; index in the breakpoint table

int3_search:
        cmp     byte ptr [di+bp_type],#1
        jb      show_break
        jne     int3_next
        mov     ax,[sav_ip]
        dec     ax
        cmp     ax,[di+bp_ofs]
        jne     int3_next
        mov     ax,[sav_cs]
        cmp     ax,[di+bp_seg]
        jne     int3_next
        dec     word ptr [sav_ip]
        jmp     show_break
        nop                             ; padding: the assembler had reserved a long jump

int3_next:
        add     di,#0x16
        jmp     int3_search

;------------------------------------------------------------------------------
; Common end of the exceptions: message, CS:IP, remove breakpoints, prompt
;------------------------------------------------------------------------------
show_break:
        mov     di,#msg_break_at        ; "*Break* at"
        call    put_text
        mov     es,[sav_cs]
        mov     bx,[sav_ip]
        call    put_address             ; print ES:BX as segment:offset
        call    new_line
        call    bp_remove
        br      step_leave

;------------------------------------------------------------------------------
; Interrupt type 4: INTO
;------------------------------------------------------------------------------
int4_overflow:
        callf   save_regs,ROMSEG
        call    get_flags               ; fetch the flags from the user stack
        mov     di,#msg_overflow        ; "*Overflow occurred*"
        call    put_text
        jmp     show_break

;------------------------------------------------------------------------------
; Interrupts of the PIC, types 20H to 27H
;------------------------------------------------------------------------------
pic_int:
        callf   save_regs,ROMSEG
        call    get_flags               ; fetch the flags from the user stack
        seg     cs
        mov     dx,[cfg_usart_ctl]      ; USART status port
        in      al,dx
        test    al,#0x40                ; BREAK received?
        je      pic_level

wait_break_end:
        in      al,dx                   ; wait until the BREAK key is released
        test    al,#0x40
        jne     wait_break_end
        seg     cs                      ; USART data
        mov     dx,[cfg_usart_data]
        in      al,dx                   ; discard the character
        seg     cs
        mov     dx,[cfg_usart_ctl]
        mov     al,#0x14                ; reset the error flags
        out     dx,al

pic_level:
        seg     cs
        mov     dx,[cfg_pic_cmd]        ; PIC command port
        mov     al,#0x0b                ; OCW3: read the in-service register
        out     dx,al
        in      al,dx
        xor     cx,cx                   ; CX = level
        mov     bl,#1

pic_level_loop:
        test    bl,al
        jne     pic_level_print
        shl     bl,#1
        inc     cl
        cmp     cl,#7
        jna     pic_level_loop          ; only levels 0 to 6 are searched
        mov     cx,#0x3f3f              ; "??" in hex digits + 30H

pic_level_print:
        mov     di,#msg_pic_level       ; "*INT on PIC Level"
        call    put_text
        mov     ax,cx
        call    put_hex8                ; print AL hexadecimal
        seg     cs
        mov     dx,[cfg_pic_cmd]
        mov     al,#0x20                ; non-specific end of interrupt
        out     dx,al
        br      show_break

;------------------------------------------------------------------------------
; Remove all breakpoints from the memory and clear the table
;------------------------------------------------------------------------------
bp_remove:
        mov     di,#0

bp_remove_loop:
        cmp     byte ptr [di+bp_type],#1
        jb      bp_remove_end
        jne     bp_remove_next          ; memory watch, nothing to restore
        mov     bx,[di+bp_ofs]
        mov     es,[di+bp_seg]
        mov     al,[di+bp_len]
        seg     es                      ; INT 3 still there?
        cmp     byte ptr [bx],#0xcc
        jne     bp_remove_next
        seg     es                      ; yes: put the original byte back
        mov     [bx],al

bp_remove_next:
        add     di,#0x16
        jmp     bp_remove_loop

bp_remove_end:
        and     byte ptr [mon_flags],#1 ; all G and N modes off
        mov     byte ptr [bp_type],#0
        ret

;------------------------------------------------------------------------------
; Fetch the flags from the user stack and remove a pending INT 1 patch
;------------------------------------------------------------------------------
get_flags:
        mov     es,[sav_ss]
        mov     bx,[sav_sp]
        seg     es
        mov     ax,[bx]
        and     ah,#0xfe                ; without trap flag
        mov     [sav_fl],ax
        add     word ptr [sav_sp],#2
        test    byte ptr [mon_flags],#2 ; patch of patch_step still in the memory?
        je      get_flags_end
        mov     ax,[patch_word]
        mov     bx,[patch_ofs]
        mov     es,[patch_seg]
        seg     es
        mov     [bx+2],ax               ; restore the original word
        and     byte ptr [mon_flags],#0xfd

get_flags_end:
        ret

;------------------------------------------------------------------------------
; Start of the monitor (ACT has finished)
;------------------------------------------------------------------------------
mon_start:
        cli
        seg     cs
        mov     ds,[mon_dseg]
        seg     cs
        mov     ss,[mon_dseg]
        lea     sp,[mon_stack]          ; monitor stack
        callf   save_regs,ROMSEG        ; only to fill the SAVE area
        mov     word ptr [sav_cs],#0    ; default CS:IP = 0000:0000
        mov     word ptr [sav_ip],#0
        mov     word ptr [sav_ds],#0    ; DS
        mov     word ptr [sav_fl],#0    ; flags
        mov     [sav_ss],ss             ; user stack in the monitor data area
        mov     word ptr [sav_sp],#mon_flags
        call    init_hw                 ; initialise the hardware and look for the console
        mov     di,#msg_monitor         ; "MONITOR  A 7100, V1.1"
        call    put_text
        call    new_line

;------------------------------------------------------------------------------
; Main loop: prompt, read a line, execute the commands in it
; Commands in one line are separated by ";". A number in front of a command is
; its repeat factor.
;------------------------------------------------------------------------------
cmd_line:
        mov     byte ptr [loop_level],#0
        test    byte ptr [mon_flags],#1 ; host connected to the parallel port?
        jne     cmd_prompt_host
        cmp     byte ptr [con_serial],#0xff  ; FF = console is on the serial port
        je      cmd_prompt_host
        mov     al,#0x2e                ; prompt "."
        call    put_char
        jmp     cmd_read

cmd_prompt_host:
        mov     al,#0xb7                ; prompt for the host computer
        call    put_raw

cmd_read:
        call    read_line

cmd_next:
        mov     word ptr [rep_count],#1
        call    get_decimal             ; decimal repeat factor
        or      ax,ax
        je      cmd_letter
        mov     [rep_count],ax

cmd_letter:
        call    skip_blanks             ; DL = first character that is not a blank
        mov     al,dl
        call    next_char               ; go to the next character (DL)
        cmp     al,#0x0d                ; CR = end of the line
        je      cmd_line
        cmp     al,#';
        je      cmd_next
        xor     bx,bx                   ; search the letter

cmd_search:
        seg     cs
        cmp     al,[bx+w_cmd_letters]
        je      cmd_call
        inc     bx
        seg     cs
        cmp     byte ptr [bx+w_cmd_letters],#0  ; 0 = end of the list
        je      err_command
        jmp     cmd_search

cmd_call:
        shl     bx,#1
        seg     cs
        call    word ptr [bx+w_cmd_table]
        jmp     cmd_next                ; next command in the line

;------------------------------------------------------------------------------
; Control-C: abort everything
;------------------------------------------------------------------------------
control_c:
        call    bp_remove
        mov     di,#msg_control_c       ; "*Control C*"
        jmp     error_exit

err_command:
        mov     di,#msg_bad_cmd         ; "Bad Command"
        jmp     error_exit

err_syntax:
        mov     di,#msg_syntax          ; "Syntax Error"
        jmp     error_exit

err_npx:
        mov     di,#msg_no_npx          ; "NPX unavailable"
        jmp     error_exit
        nop                             ; padding: the assembler had reserved a long jump

err_nesting:
        mov     di,#msg_nesting         ; "Improper nesting of repeat factors"
        jmp     error_exit

err_no_lp:
        mov     di,#msg_no_lp           ; ":LP: not available"
        jmp     error_exit

err_no_device:
        mov     di,#msg_no_device       ; "No device ready"
        seg     cs                      ; the boot routine uses its own stack
        mov     ss,[mon_dseg]
        jmp     error_exit

err_emds:
        mov     di,#msg_bad_emds        ; "Bad EMDS Connection"
        jmp     error_exit

err_expression:
        mov     di,#msg_bad_expr        ; "Invalid Expression"

;------------------------------------------------------------------------------
; Print the message DI and return to the prompt
;------------------------------------------------------------------------------
error_exit:
        lea     sp,[mon_stack]
        call    new_line
        call    put_text
        call    new_line
        br      cmd_line

;------------------------------------------------------------------------------
; Memory cannot be written: print the address ES:BX
;------------------------------------------------------------------------------
err_write:
        mov     di,#msg_no_write        ; "Cannot write in Location"
        lea     sp,[mon_stack]
        call    put_text
        call    put_address             ; print ES:BX as segment:offset
        call    new_line
        br      cmd_line

;------------------------------------------------------------------------------
; Wrong character AL in the load protocol
;------------------------------------------------------------------------------
err_patch_byte:
        lea     sp,[mon_stack]
        push    ax
        mov     di,#msg_bad_patch       ; "Bad Patch Byte ="
        call    put_text
        pop     ax
        call    put_hex8                ; print AL hexadecimal
        call    new_line
        br      cmd_line

;------------------------------------------------------------------------------
; Command N[P][O][Q] [start address][,] - single step
;------------------------------------------------------------------------------
cmd_n:
        xor     al,al

n_options:
        call    skip_blanks             ; DL = first character that is not a blank
        cmp     dl,#'P                  ; P: calls as one step
        jne     n_opt_o
        or      al,#1

n_option_next:
        call    next_char               ; go to the next character (DL)
        jmp     n_options

n_opt_o:
        cmp     dl,#'O                  ; O: INT as one step
        jne     n_opt_q
        or      al,#2
        jmp     n_option_next

n_opt_q:
        cmp     dl,#'Q                  ; Q: interrupts disabled while stepping
        jne     n_start
        or      al,#4
        jmp     n_option_next

n_start:
        mov     [step_flags],al
        mov     byte ptr [bp_type],#0   ; no breakpoints
        mov     ax,[rep_count]
        mov     [step_repeat],ax        ; number of steps for the comma prompt
        mov     es,[sav_cs]
        mov     bx,[sav_ip]
        call    get_address             ; start address, default CS:IP
        mov     [sav_cs],es
        mov     [sav_ip],bx
        call    cur_char                ; DL = current character
        mov     dh,#8                   ; mode bit 3: N active
        cmp     dl,#',
        jne     n_check_end
        or      dh,#4                   ; mode bit 2: continue after a comma
        call    next_char               ; go to the next character (DL)

n_check_end:
        call    at_end                  ; CF = 1: end of the command
        jb      n_options_ok
        br      err_syntax

n_options_ok:
        or      [mon_flags],dh
        test    byte ptr [step_flags],#4  ; option Q: clear IF and remember that it was set
        je      n_go
        mov     ax,[sav_fl]
        test    ah,#2
        je      n_go
        or      byte ptr [step_flags],#8
        and     ah,#0xfd
        mov     [sav_fl],ax

n_go:
        br      step_n

;------------------------------------------------------------------------------
; "<" : start of a repeat loop, up to 3 levels
;------------------------------------------------------------------------------
cmd_loop_begin:
        mov     al,[loop_level]
        cmp     al,#3
        jne     loop_push

loop_error:
        br      err_nesting

loop_push:
        mov     [loop_level],al
        inc     byte ptr [loop_level]
        add     al,al                   ; word index
        mov     bl,al
        mov     bh,#0
        mov     ax,[rep_count]          ; repeat factor in front of "<"
        mov     [bx+loop_count],ax
        mov     ax,[line_ptr]           ; position in the line
        mov     [bx+loop_pos],ax
        ret

;------------------------------------------------------------------------------
; ">" : end of a repeat loop
;------------------------------------------------------------------------------
cmd_loop_end:
        mov     al,[loop_level]
        or      al,al
        je      loop_error
        dec     al
        add     al,al
        mov     bl,al
        mov     bh,#0
        dec     word ptr [bx+loop_count]  ; one pass less
        je      loop_done
        mov     ax,[bx+loop_pos]        ; repeat: go back to the text behind "<"
        mov     [line_ptr],ax
        ret

loop_done:
        dec     byte ptr [loop_level]
        ret

;------------------------------------------------------------------------------
; "*" : comment line
;------------------------------------------------------------------------------
cmd_comment:
        pop     ax                      ; drop the return address
        br      cmd_line

;------------------------------------------------------------------------------
; Service: load a program from the host computer
;------------------------------------------------------------------------------
svc_load:
        callf   save_regs,ROMSEG
        mov     al,#0xdd                ; DD = request for a load file
        call    put_raw
        call    load_loop
        test    byte ptr [mon_flags],#0x28  ; called while stepping?
        jne     load_step
        jmpf    resume,ROMSEG

load_step:
        br      step_dispatch

;------------------------------------------------------------------------------
; Service: console status, result in AX of the caller
; Bit 0: host at the parallel port, bit 1: console at the serial port
;------------------------------------------------------------------------------
svc_csts:
        callf   save_regs,ROMSEG
        xor     ah,ah
        mov     al,[mon_flags]
        and     al,#1
        cmp     byte ptr [con_serial],#0xff  ; console at the serial port?
        jne     csts_store
        or      al,#2

csts_store:
        mov     [sav_ax],ax
        test    byte ptr [mon_flags],#0x28
        jne     csts_step
        jmpf    resume,ROMSEG

csts_step:
        br      step_dispatch

;------------------------------------------------------------------------------
; Load protocol of the host computer
; DE = data record follows, C9 = end, 03 = abort. The answer is 96 (ready) or
; 97 (error). Record: length, offset, segment as words, then the data. Segment
; FFFF marks register records: offset FFFF = CS:IP, FFFE = SS:SP, FFFD = DS.
;------------------------------------------------------------------------------
load_next:
        call    load_record

load_loop:
        call    host_byte               ; AL = byte from the host
        cmp     al,#0xde                ; data record
        je      load_next
        cmp     al,#0xc9                ; end of file
        je      load_end
        cmp     al,#3                   ; Control-C from the host
        jne     load_bad_byte
        call    host_byte               ; AL = byte from the host
        mov     al,#0x97
        call    put_raw
        br      control_c

load_end:
        mov     al,#0x96
        call    put_raw
        ret

;------------------------------------------------------------------------------
; Receive one data record
;------------------------------------------------------------------------------
load_record:
        call    host_word               ; AX = word from the host
        mov     cx,ax                   ; length
        call    host_word               ; AX = word from the host
        mov     bx,ax                   ; offset
        call    host_word               ; AX = word from the host
        mov     es,ax                   ; segment
        cmp     ax,#0xffff
        jne     load_data
        cmp     bx,#-1                  ; FFFF: start address
        je      load_start
        cmp     bx,#-2                  ; FFFE: stack
        je      load_stack
        cmp     bx,#-3                  ; FFFD: data segment
        jne     load_data
        call    host_word               ; AX = word from the host
        mov     [sav_ds],ax
        ret

load_stack:
        call    host_word               ; AX = word from the host
        mov     [sav_sp],ax
        call    host_word               ; AX = word from the host
        mov     [sav_ss],ax
        ret

load_start:
        call    host_word               ; AX = word from the host
        mov     [sav_ip],ax
        call    host_word               ; AX = word from the host
        mov     [sav_cs],ax
        seg     cs
        mov     ax,[mon_dseg]
        mov     [sav_ss],ax             ; reset the user stack, too
        mov     word ptr [sav_sp],#mon_flags
        ret

load_bad_byte:
        br      err_patch_byte

load_data:
        call    host_byte               ; AL = byte from the host
        call    write_verify            ; write and verify
        jne     load_write_error
        inc     bx
        loop    load_data
        ret

load_write_error:
        call    flush_input             ; ignore the rest of the transmission
        mov     al,#0x97
        call    put_raw
        br      err_write

;------------------------------------------------------------------------------
; Receive a word (low byte first) in AX
;------------------------------------------------------------------------------
host_word:
        call    host_byte               ; AL = byte from the host
        mov     ah,al
        call    host_byte               ; AL = byte from the host
        xchg    ah,al
        ret

;------------------------------------------------------------------------------
; Receive a byte in AL
;------------------------------------------------------------------------------
host_byte:
        call    char_ready
        je      host_byte
        call    get_raw
        ret

;------------------------------------------------------------------------------
; Write AL to ES:[BX] and verify it, ZF = 1 if correct
; If bits have to change from 0 to 1, FF is written first ; all writes are
; done twice. The reason is not visible in the ROM, RAM does not need it.
;------------------------------------------------------------------------------
write_verify:
        push    ax
        seg     es
        mov     ah,[bx]
        not     ah                      ; bits that are 0 now
        test    ah,al                   ; 1 where they have to become 1
        je      write_data
        seg     es
        mov     byte ptr [bx],#0xff
        seg     es
        mov     byte ptr [bx],#0xff
        seg     es
        cmp     byte ptr [bx],#0xff
        jne     write_exit
        xor     ah,ah

write_data:
        not     ah
        cmp     ah,al
        je      write_exit
        seg     es
        mov     [bx],al
        seg     es
        mov     [bx],al
        seg     es
        cmp     [bx],al

write_exit:
        pop     ax
        ret

;------------------------------------------------------------------------------
; Write the word AX to ES:[BX] and verify it, ZF = 1 if correct
;------------------------------------------------------------------------------
write_word:
        push    ax
        push    bx
        call    write_verify            ; write AL to ES:BX and check it
        jne     write_word_exit
        inc     bx
        mov     al,ah
        call    write_verify            ; write AL to ES:BX and check it

write_word_exit:
        pop     bx
        pop     ax
        ret
        .byte   0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff  ; fill up to the next paragraph
