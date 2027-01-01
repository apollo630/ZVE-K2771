; Nested interrupts of timer and keyboard: real keys and keys from the browser arrive at the same time. A ROM of 32 KByte.
; The timer interrupts about every 0.5 ms, the handler of the keyboard takes longer and allows interrupts, the handler of the timer as well.
; Results in the RAM: 1000:0 characters, 3000:0 words: see below. -DSPECIFIC: specific EOI
        cpu 8086
        org 0
ticks   equ 0                           ; results, in segment 3000
chars   equ 2
nested  equ 4                           ; timer interrupts during a keyboard interrupt
errors  equ 6                           ; a handler was entered twice, or a wrong register of the PIC
isr_or  equ 8
breaks  equ 10
in_key  equ 12
in_tick equ 14
polled  equ 16
good    equ 18

start:  cli
        cld
        xor ax, ax
        mov ss, ax
        mov ds, ax
        mov sp, 0x800
        mov word [0x21 * 4], on_break
        mov [0x21 * 4 + 2], cs
        mov word [0x22 * 4], on_tick
        mov [0x22 * 4 + 2], cs
        mov word [0x26 * 4], on_key
        mov [0x26 * 4 + 2], cs
        mov ax, 0x3000
        mov ds, ax
        mov es, ax
        xor di, di
        xor ax, ax
        mov cx, 16
        rep stosw
        mov al, 0x94
        out 0xCE, al
        mov al, 0x17                    ; PIC
        out 0xC0, al
        mov al, 0x20
        out 0xC2, al
        mov al, 0x0D                    ; no automatic EOI
        out 0xC2, al
        mov al, 0xB9                    ; IR1, 2, 6
        out 0xC2, al
        mov al, 0xB6                    ; 9600 baud
        out 0xD6, al
        mov al, 8
        out 0xD4, al
        mov al, 0
        out 0xD4, al
        mov cx, 4                       ; USART
.sync:  mov al, 0
        out 0xDA, al
        loop .sync
        mov al, 0x40
        out 0xDA, al
        mov al, 0x4E
        out 0xDA, al
        mov al, 0x15
        out 0xDA, al
        in al, 0xD8
        in al, 0xD8
        mov al, 0x34                    ; timer: 1.2288 MHz / 614
        out 0xD6, al
        mov ax, 614
        out 0xD0, al
        mov al, ah
        out 0xD0, al
        sti
.wait:  cmp word [ticks], 6000          ; 3 s
        jb .wait
        cli
        in al, 0xC2                     ; the mask of the program
        cmp al, 0xB9
        je .p
        inc word [errors]
.p:     mov al, 0xF9                    ; now polling, the keyboard masked
        out 0xC2, al
        sti
.poll:  in al, 0xDA
        test al, 2
        jz .no
        in al, 0xD8
        call store
        inc word [polled]
.no:    cmp word [ticks], 8000
        jb .poll
        cli
        mov al, 0x0B                    ; nothing in service any more
        out 0xC0, al
        in al, 0xC0
        or [isr_or + 1], al
        mov word [good], 0x600D
        mov al, 0x0B
        out 0xCE, al
        jmp $

store:  push es
        push di
        push bx
        mov bx, 0x1000
        mov es, bx
        mov di, [chars]
        mov [es:di], al
        inc word [chars]
        pop bx
        pop di
        pop es
        ret

on_tick:
        push ax
        inc word [in_tick]
        cmp word [in_tick], 1
        je .1
        inc word [errors]
.1:     inc word [ticks]
        cmp word [in_key], 0
        je .2
        inc word [nested]
.2:     sti
        mov cx, cx
        push cx
        mov cx, 20
        loop $
        pop cx
        cli
        dec word [in_tick]
%ifdef SPECIFIC
        mov al, 0x62
%else
        mov al, 0x20
%endif
        out 0xC0, al
        pop ax
        iret

on_key: push ax
        inc word [in_key]
        cmp word [in_key], 1
        je .1
        inc word [errors]
.1:     mov al, 0x0B                    ; ISR
        out 0xC0, al
        in al, 0xC0
        or [isr_or], al
        test al, 0x40
        jnz .2
        inc word [errors]
.2:     in al, 0xC2
        cmp al, 0xB9
        je .3
        inc word [errors]
.3:     sti
        in al, 0xDA
        test al, 2
        jnz .4
        inc word [errors]
.4:     in al, 0xD8
        call store
        push cx
        mov cx, 400                     ; longer than the time between two timer interrupts
        loop $
        pop cx
        cli
        dec word [in_key]
%ifdef SPECIFIC
        mov al, 0x66
%else
        mov al, 0x20
%endif
        out 0xC0, al
        pop ax
        iret

on_break:
        push ax
        in al, 0xDA
        test al, 0x40
        jnz .1
        inc word [errors]
.1:     inc word [breaks]
        mov al, 0x20
        out 0xC0, al
        pop ax
        iret

        times 0x7FF0 - ($ - $$) db 0xFF
        jmp 0xF800:start
        times 0x8000 - ($ - $$) db 0xFF
