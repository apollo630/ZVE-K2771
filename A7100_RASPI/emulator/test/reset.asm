; Soft reset over PA5: the RAM keeps its contents, the clock is slow again. HALT with the timer. A ROM of 32 KByte, results in segment 3000
        cpu 8086
        org 0
start:  cli
        xor ax, ax
        mov ss, ax
        mov sp, 0x800
        mov ax, 0x3000
        mov ds, ax
        mov al, 0x94
        out 0xCE, al
        cmp word [0], 0x1234
        je second
        mov word [0], 0x1234
        mov al, 0x84                    ; fast clock, then the reset
        out 0xCE, al
        mov al, 0x20
        out 0xC8, al
        mov word [2], 0xBAD             ; never reached
        jmp $

second: mov word [6], 0
        in al, 0xC8
        mov [4], al                     ; DF: slow
        in al, 0xC2
        mov [5], al                     ; 00: the PIC has been reset
        push ds
        xor ax, ax
        mov ds, ax
        mov word [0x22 * 4], tick
        mov [0x22 * 4 + 2], cs
        mov word [0x21 * 4], brk
        mov [0x21 * 4 + 2], cs
        pop ds
        mov al, 0x17
        out 0xC0, al
        mov al, 0x20
        out 0xC2, al
        mov al, 0x0F                    ; automatic EOI
        out 0xC2, al
        mov al, 0xFB
        out 0xC2, al
        mov al, 0x34
        out 0xD6, al
        mov al, 0
        out 0xD0, al
        mov al, 0x10
        out 0xD0, al
        sti
        mov cx, 10
.1:     hlt                             ; each tick ends one HLT, the instructions after it make no bus cycle
        mov dx, 200
.2:     dec dx
        jnz .2
        loop .1
        mov al, 0xFD                    ; BREAK from the browser ends HLT without any bus cycle: the emulator has to make a fetch
        out 0xC2, al
        mov cx, 4
.3:     mov al, 0
        out 0xDA, al
        loop .3
        mov al, 0x40
        out 0xDA, al
        mov al, 0x4E
        out 0xDA, al
        mov al, 0x15
        out 0xDA, al
        hlt
        mov cx, 1000
        loop $
        mov word [8], 0x600D
        mov al, 0x0B
        out 0xCE, al
        jmp $

tick:   inc word [6]
brk:    iret

        times 0x7FF0 - ($ - $$) db 0xFF
        jmp 0xF800:start
        times 0x8000 - ($ - $$) db 0xFF
