; Interrupts during REP with a segment prefix, in both orders, with a string in the memory and with a port as the MUTOS driver of the IDE device
; does it. The V30 goes on with all prefixes, the 8086 only with the last one. A ROM of 32 KByte, results in segment 3000:
; 0, 2: blocks copied completely (200 of each order), 4: ticks, 6: words written by OUTSW, in 20 blocks of 256, 8: 600D at the end
        cpu 186
        org 0
start:  cli
        cld
        xor ax, ax
        mov ss, ax
        mov ds, ax
        mov sp, 0x800
        mov word [0x22 * 4], tick
        mov [0x22 * 4 + 2], cs
        mov ax, 0x3000
        mov ds, ax
        xor ax, ax
        mov [0], ax
        mov [2], ax
        mov [4], ax
        mov [6], ax
        mov [8], ax
        mov al, 0x94
        out 0xCE, al
        mov al, 0x17                    ; PIC, only the timer, automatic EOI
        out 0xC0, al
        mov al, 0x20
        out 0xC2, al
        mov al, 0x0F
        out 0xC2, al
        mov al, 0xFB
        out 0xC2, al
        mov al, 0x34                    ; about every 0.1 ms
        out 0xD6, al
        mov al, 123
        out 0xD0, al
        mov al, 0
        out 0xD0, al
        mov ax, 0x4000
        mov es, ax
        sti
        mov bp, 200
.copy:  xor si, si
        mov di, 0x8000
        mov cx, 300
        db 0xF3, 0x26, 0xA4             ; REP, ES:, MOVSB
        or cx, cx
        jnz .1
        inc word [0]
.1:     xor si, si
        mov di, 0x8000
        mov cx, 300
        db 0x26, 0xF3, 0xA4             ; ES:, REP, MOVSB. The 8086 copies all, from the wrong segment
        or cx, cx
        jnz .2
        inc word [2]
.2:     dec bp
        jnz .copy
        mov bp, 20
        mov dx, 0xE132                  ; a port without effect
.out:   xor si, si
        mov cx, 256
        cmp byte [cs:cpu_v30], 0        ; no OUTSW with an 8086
        je .3
        db 0xF3, 0x26, 0x6F             ; REP, ES:, OUTSW
        shr si, 1
        add [6], si
.3:     dec bp
        jnz .out
        cli
        mov word [8], 0x600D
        mov al, 0x0B
        out 0xCE, al
        jmp $

tick:   inc word [4]
        iret

%ifdef V30
cpu_v30 db 1
%else
cpu_v30 db 0
%endif
        times 0x7FF0 - ($ - $$) db 0xFF
        jmp 0xF800:start
        times 0x8000 - ($ - $$) db 0xFF
