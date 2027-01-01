; Reads all ports of interfaces.md (F10) and checks the rules of the observed ones. A ROM of 32 KByte; the results are in the RAM for
; test/check.py:  1000:0000 ports 0000 to 07FF, 2000:0000 ports E000 to EFFF, 3000:0000 the single results below, in this order
        cpu 8086
        org 0
start:  cli
        cld
        xor ax, ax
        mov ss, ax
        mov sp, 0x800
        mov ax, 0x1000
        mov es, ax
        xor dx, dx
        xor di, di
all1:   in al, dx
        stosb
        inc dx
        cmp dx, 0x800
        jne all1
        mov ax, 0x2000
        mov es, ax
        mov dx, 0xE000
        xor di, di
all2:   in al, dx
        stosb
        inc dx
        cmp dx, 0xF000
        jne all2

        mov ax, 0x3000
        mov es, ax
        xor di, di
%macro rd 1                             ; one word with the result of a word access
        mov dx, %1
        in ax, dx
        stosw
%endmacro
%macro wr 2
        mov dx, %1
        mov al, %2
        out dx, al
%endmacro
        rd 0x00C2                       ; 0 local bus: high byte FF
        rd 0x0200                       ; 1 system bus: 00
        rd 0x0500                       ; 2 nobody: 00
        rd 0xE130                       ; 3 FFA7
        rd 0xE132                       ; 4 FF5A
        rd 0xE134                       ; 5 FF01
        rd 0xE010                       ; 6 IDE data
        wr 0xE136, 0
        rd 0xE136                       ; 7 to 11: time 23-16, 31-24, 7-0, 15-8, and the first byte again
        rd 0xE136
        rd 0xE136
        rd 0xE136
        rd 0xE136
        wr 0xE136, 0
        rd 0xE136                       ; 12 first byte
        wr 0x00CE, 0x94
        rd 0x00C8                       ; 13 input, slow clock: PA4 = 1, PA5 = 0
        wr 0x00CE, 0x84
        rd 0x00C8                       ; 14 output, 00 = fast
        wr 0x00C8, 0x13
        rd 0x00C8                       ; 15 the written value
        wr 0x00CE, 0x94
        rd 0x00C8                       ; 16 slow
        wr 0x00CE, 0x84
        wr 0x00CE, 0x94
        rd 0x00C8                       ; 17 fast
        wr 0x00CC, 0x80
        rd 0x00CC                       ; 18 port C
        wr 0x00CE, 0x0D
        rd 0x00CC                       ; 19 bit 6 set
        wr 0xE130, 0x55
        rd 0xE130                       ; 20 no effect
        mov ax, 0x1234                  ; an odd word address: two bytes
        mov dx, 0x00C1
        out dx, ax                      ; C1 is not passed on, C2 = 12
        rd 0x00C2                       ; 21 mask 12
        mov word [es:di], 0x600D
        mov dx, 0x00CE                  ; OFF
        mov al, 0x0B
        out dx, al
        in al, 0xCC                     ; PC5 is 1 until the end
        mov [es:di + 2], al
        jmp $

        times 0x7FF0 - ($ - $$) db 0xFF
        jmp 0xF800:start
        times 0x8000 - ($ - $$) db 0xFF
