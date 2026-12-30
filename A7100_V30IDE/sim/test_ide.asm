; Test program for writing to the IDE devices in emu.c, started from a floppy by test_ide.py. Overwrites sectors of device 1,
; so it is only for the simulation: never start it on a machine.
;
; Writes 3 sectors from sector 1000 on in one command, sends FLUSH CACHE, reads them back and compares them. Then it writes
; sectors 1999 and 2000 (2000 is a bad sector) and one sector behind the end of the device.
; Assembler: as86 (Ubuntu package bin86)

PROGSEG     =   0x1000
KESSEG      =   0xfd0d              ; kes_read of the ROM (far), as in ../../floppy-images/src/cf-test/cftest.asm
KES_READ    =   0x0381
CO_SEG      =   0xfffb              ; character output of the monitor (far)
CO_OFF      =   0x0020
IDATA       =   0xe010
IERR        =   0xe012
ISCNT       =   0xe014
ISECT       =   0xe016
ICYLL       =   0xe018
ICYLH       =   0xe01a
IDHEAD      =   0xe01c
ICMD        =   0xe01e

org 0
        mov     bp,sp
        mov     di,6[bp]            ; unit
        xor     si,si
load:
        push    si
        push    di
        push    di
        xor     ax,ax
        push    ax
        push    si
        mov     ax,#PROGSEG
        push    ax
        mov     ax,si
        xchg    al,ah
        push    ax
        call    #KESSEG:#KES_READ
        pop     di
        pop     si
        inc     si
        cmp     si,#(progend+255)/256
        jb      load
        jmp     #PROGSEG:#main
org 0x180
        .ascii  "IDEWRITE  "        ; volume label, format as in ../../floppy-images/src/cf-test/cftest.asm
        .byte   0x0f,5,0,1,0,0,0x0a,0,0,0,0,0,0,0,0,0,0,0
        .word   256
        .byte   0,0,0,0,0x30,0,0,0,0,0,0,0,0,0,0,0,0,0
        .byte   0x50,0,0,2,0x10,0,1,1
org 0x1c0
main:
        cld
        mov     ax,cs
        mov     ds,ax
        mov     es,ax
        mov     di,#outbuf          ; pattern: 0, 0101H * 3, ... different in every word
        mov     cx,#768
        xor     ax,ax
fill:
        stosw
        add     ax,#0x5a37
        loop    fill

        mov     word ptr lba,#1000
        mov     byte ptr count,#3
        mov     al,#0x30
        call    command
        call    write3
        mov     ax,#t_write
        call    result
        mov     al,#0xe7
        call    command
        call    ready
        mov     ax,#t_flush
        call    result
        mov     al,#0x20
        call    command
        mov     di,#inbuf
        mov     bl,#3
read1:
        call    ready
        test    al,#8
        jz      read2
        mov     dx,#IDATA
        mov     cx,#256
        .byte   0xf3,0x6d           ; rep insw
        dec     bl
        jnz     read1
read2:
        call    ready
        mov     ax,#t_read
        call    result
        mov     si,#outbuf
        mov     di,#inbuf
        mov     cx,#768
        repe
        cmpsw
        mov     ax,#t_same
        je      same
        mov     ax,#t_wrong
same:
        call    puts

        mov     word ptr lba,#1999  ; the second sector is bad
        mov     byte ptr count,#3
        mov     al,#0x30
        call    command
        call    write3
        mov     ax,#t_bad
        call    result
        mov     word ptr lba,#4096  ; behind the end
        mov     byte ptr count,#1
        mov     al,#0x30
        call    command
        call    write3
        mov     ax,#t_end
        call    result
        mov     ax,#t_done
        call    puts
stop:   j       stop

command:                            ; send command AL for device 1, sector [lba], [count] sectors
        push    ax
        mov     al,#0xf0
        mov     dx,#IDHEAD
        out     dx,al
        call    ready
        mov     al,count
        mov     dx,#ISCNT
        out     dx,al
        mov     al,lba
        mov     dx,#ISECT
        out     dx,al
        mov     al,lba+1
        mov     dx,#ICYLL
        out     dx,al
        xor     al,al
        mov     dx,#ICYLH
        out     dx,al
        pop     ax
        mov     dx,#ICMD
        out     dx,al
        ret
ready:                              ; wait for BSY = 0. AL = status
        mov     dx,#ICMD
ready1: in      al,dx
        test    al,#0x80
        jnz     ready1
        ret
write3:                             ; give sectors as long as the device asks for them. AL = last status
        mov     si,#outbuf
write4: call    ready
        test    al,#8
        jz      write5
        mov     dx,#IDATA
        mov     cx,#256
        .byte   0xf3,0x6f           ; rep outsw
        j       write4
write5: ret
result:                             ; print the text AX, status and error register
        call    puts
        call    ready
        call    prbyte
        mov     dx,#IERR
        in      al,dx
        call    prbyte
        mov     ax,#t_nl
        j       puts
prbyte: push    ax
        mov     cl,#4
        shr     al,cl
        call    digit
        pop     ax
digit:  and     al,#15
        add     al,#0x30
        cmp     al,#0x3a
        jb      putc
        add     al,#7
putc:   push    si
        push    bx
        xor     ah,ah
        push    ax
        call    #CO_SEG:#CO_OFF
        pop     bx
        pop     si
        ret
puts:   mov     si,ax
puts1:  lodsb
        or      al,al
        jz      puts2
        call    putc
        j       puts1
puts2:  ret
t_write: .ascii "WRITE "
        .byte 0
t_flush: .ascii "FLUSH "
        .byte 0
t_read: .ascii "READ "
        .byte 0
t_same: .ascii "SAME DATA"
t_nl:   .byte 13,10,0
t_wrong: .ascii "WRONG DATA"
        .byte 13,10,0
t_bad:  .ascii "BAD SECTOR "
        .byte 0
t_end:  .ascii "BEHIND THE END "
        .byte 0
t_done: .ascii "IDE TEST DONE"
        .byte 13,10,0
lba:    .word 0
count:  .byte 0
progend:
outbuf  =   0x1000
inbuf   =   0x1800
