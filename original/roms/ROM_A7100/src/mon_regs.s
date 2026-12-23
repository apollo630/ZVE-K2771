;==============================================================================
; mon_regs.s - saving and restoring the registers of the user program
;
; A7100 monitor/ACT ROM V1.1 (ZVE K2771.10), offset 0x06d0 of segment F800
;==============================================================================

;------------------------------------------------------------------------------
; Common start of all exceptions and services
; Called with a far CALL right after an interrupt or INT/far CALL of the user
; program. The registers are pushed into the SAVE area (sav_ax to sav_fl), so
; that the monitor commands can show and change them. Uses 8 words of the user
; stack. NMI is masked (PPI PC7 = 0) while the monitor runs.
; Stack of the user on entry: ret IP, ret CS (into the monitor), IP, CS,
; flags.
;------------------------------------------------------------------------------
save_regs:
        push    ds
        seg     cs
        mov     ds,[mon_dseg]           ; DS = 0000
        mov     [sav_es],es
        mov     [sav_bx],bx
        mov     bx,ss                   ; ES:BX = user stack
        mov     es,bx
        mov     bx,sp
        pushf                           ; not needed any more
        cli
        seg     cs                      ; monitor stack = top of the SAVE area
        mov     ss,[mon_dseg]
        mov     sp,#sav_end
        seg     es
        push    word ptr [bx-2]         ; value of the PUSHF
        push    ax
        seg     es
        mov     ax,[bx+2]               ; return address into the monitor
        mov     [ret_ip],ax
        seg     es
        mov     ax,[bx+4]
        mov     [ret_cs],ax
        pop     ax
        seg     es
        push    word ptr [bx+6]         ; sav_ip = IP of the user (offset 6 with DS on the stack)
        sub     sp,#2                   ; room for sav_es, it is stored directly
        push    es                      ; sav_ss
        seg     es
        push    word ptr [bx]           ; sav_ds
        seg     es
        push    word ptr [bx+8]         ; sav_cs
        push    di                      ; sav_di
        push    si                      ; sav_si
        push    bp                      ; sav_bp
        add     bx,#0x0a                ; user SP before the interrupt, flags still on the stack
        push    bx                      ; sav_sp
        push    dx                      ; sav_dx
        push    cx                      ; sav_cx
        sub     sp,#2                   ; room for sav_bx, it is stored directly
        push    ax                      ; sav_ax
        seg     cs
        mov     dx,[cfg_ppi_ctl]        ; PPI control port
        mov     al,#0x0e                ; PC7 = 0: mask NMI
        out     dx,al
        lea     sp,[mon_stack]          ; work stack of the monitor
        jmpf    [ret_ip]                ; back into the exception routine

;------------------------------------------------------------------------------
; Return to the user program with the registers of the SAVE area
;------------------------------------------------------------------------------
resume:
        seg     cs
        mov     dx,[cfg_ppi_ctl]
        mov     al,#0x0f                ; PC7 = 1: enable NMI
        out     dx,al
        mov     sp,#sav_ax              ; pop the registers from the SAVE area
        mov     es,[sav_ss]             ; user stack
        sub     word ptr [sav_sp],#8    ; room for DS, IP, CS and flags
        mov     bx,[sav_sp]
        mov     ax,[sav_ds]
        seg     es
        mov     [bx],ax
        mov     ax,[sav_ip]
        seg     es
        mov     [bx+2],ax
        mov     ax,[sav_cs]
        seg     es
        mov     [bx+4],ax
        mov     ax,[sav_fl]
        seg     es
        mov     [bx+6],ax
        pop     ax                      ; now all registers
        pop     bx
        pop     cx
        pop     dx
        pop     bp                      ; value of SP, not used here
        pop     bp
        pop     si
        pop     di
        pop     es                      ; CS, DS and SS are skipped, the last one is ES
        pop     es
        pop     es
        pop     es
        mov     sp,[sav_sp]
        mov     ss,[sav_ss]
        pop     ds                      ; the four words prepared above
        iret
        .byte   0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff,0xff  ; fill up to the next paragraph
