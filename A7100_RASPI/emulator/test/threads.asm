; Program for threads.c. Port 0300: marks for the time, port 0100: start of the "KES". A ROM of 32 KByte
        cpu 8086
        org 0
start:  cli
        xor ax, ax
        mov ss, ax
        mov sp, 0x800
        mov bp, 2
        mov dx, 0x300
time:   mov si, 20                      ; 20 delays with the slow clock, then 20 with the fast one
.1:     mov al, 1
        out dx, al
        mov cx, 2000
        loop $
        mov al, 2
        out dx, al
        dec si
        jnz .1
        mov al, 0x84
        out 0xCE, al
        mov al, 0x94
        out 0xCE, al
        dec bp
        jnz time

        mov ax, 0x2000                  ; 2000 blocks: the CPU writes, the KES reads and answers
        mov ds, ax
        xor bx, bx                      ; number
        xor bp, bp                      ; errors
block:  inc bx
        xor si, si
        mov ax, bx
.fill:  mov [si], ax
        add ax, 7
        add si, 2
        cmp si, 128
        jne .fill
        mov dx, 0x100
        mov al, 1
        out dx, al
.wait:  cmp [0x200], bx                 ; semaphore, written after the data
        jne .wait
        xor si, si
        mov ax, bx
        not ax
.look:  cmp [si + 0x101], ax            ; an odd address: the KES writes bytes
        je .ok
        inc bp
.ok:    sub ax, 7
        add si, 2
        cmp si, 128
        jne .look
        cmp bx, 2000
        jne block
        mov [0x300], bp
        mov word [0x302], 0x600D
        mov al, 3
        mov dx, 0x300
        out dx, al
count:  inc word [0x304]                ; for the debugger
        nop
        jmp count

        times 0x7FF0 - ($ - $$) db 0xFF
        jmp 0xF800:start
        times 0x8000 - ($ - $$) db 0xFF
