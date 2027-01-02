; Work for bench.c: seven programs, each between two marks at port 0300 (number, then 0). Runs for ever. A ROM of 32 KByte
        cpu 8086
        org 0
start:  cli
        cld
        xor ax, ax
        mov ss, ax
        mov sp, 0x800
        mov al, 0x84                    ; fast clock
        out 0xCE, al
        mov al, 0x94
        out 0xCE, al
        mov ax, 0x1000                  ; 512 KByte of data from 10000
        mov dx, 1
fill:   mov es, ax
        xor di, di
.1:     mov ax, dx                      ; simple random numbers
        shl ax, 1
        jnc .2
        xor ax, 0x1021
.2:     mov dx, ax
        stosw
        test di, di
        jnz .1
        mov ax, es
        add ax, 0x1000
        cmp ax, 0x9000
        jne fill

%macro mark 1
        mov al, %1
        mov dx, 0x300
        out dx, al
%endmacro

again:  mark 1                          ; 1 copy: 64 KByte as words, 16 times
        mov ax, 0x1000
        mov bx, 16
.1:     mov ds, ax
        mov ax, 0x5000
        mov es, ax
        xor si, si
        xor di, di
        mov cx, 0x8000
        rep movsw
        mov ax, ds
        dec bx
        jnz .1
        mark 0

        mark 2                          ; 2 arithmetic in registers
        mov cx, 30000
        mov ax, 0x1234
        mov bx, 0x5678
.2:     add ax, bx
        adc bx, cx
        xor ax, 0x55AA
        ror bx, 1
        sub ax, cx
        and si, ax
        or si, bx
        inc di
        loop .2
        mark 0

        mark 3                          ; 3 multiply and divide
        mov cx, 10000
.3:     mov ax, cx
        mov bx, 1234
        mul bx
        add ax, 77
        adc dx, 0
        mov bx, 0x2000
        div bx
        add si, ax
        loop .3
        mark 0

        mark 4                          ; 4 calls with a stack frame, as a C compiler makes them
        mov cx, 10000
.4:     push cx
        mov ax, 5
        push ax
        call sub1
        add sp, 4
        loop .4
        mark 0

        mark 5                          ; 5 words all over 512 KByte
        mov cx, 20000
        mov bx, 0x1357
        mov dx, 1
.5:     mov ax, bx
        and ax, 0x7000
        add ax, 0x1000
        mov ds, ax
        add dx, [bx]
        mov [bx + 2], dx
        add bx, 0x6B2D
        loop .5
        mark 0

        mark 6                          ; 6 sort 200 words
        mov ax, 0x1000
        mov ds, ax
        mov ax, 0x9000
        mov es, ax
        xor si, si
        xor di, di
        mov cx, 200
        rep movsw
        mov ds, ax
        mov dx, 199
.6:     xor si, si
        mov cx, dx
.7:     mov ax, [si]
        cmp ax, [si + 2]
        jbe .8
        xchg ax, [si + 2]
        mov [si], ax
.8:     add si, 2
        loop .7
        dec dx
        jnz .6
        mark 0

        mark 7                          ; 7 checksum of 32 KByte with a table
        mov ax, 0x1000
        mov ds, ax
        mov ax, 0x2000
        mov es, ax
        xor si, si
        xor dx, dx
        mov cx, 0x8000
.9:     lodsb
        xor al, dl
        mov bl, al
        xor bh, bh
        shl bx, 1
        mov dl, dh
        xor dh, dh
        xor dx, [es:bx]
        loop .9
        mark 0
        jmp again

sub1:   push bp
        mov bp, sp
        sub sp, 4
        mov ax, [bp + 4]
        mov [bp - 2], ax
        add ax, [bp + 6]
        mov [bp - 4], ax
        cmp ax, 100
        jl .1
        mov ax, [bp - 2]
.1:     mov sp, bp
        pop bp
        ret

        times 0x7FF0 - ($ - $$) db 0xFF
        jmp 0xF800:start
        times 0x8000 - ($ - $$) db 0xFF
