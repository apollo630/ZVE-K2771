;==============================================================================
; loader.s - loads the kernel of MUTOS 1700 from an IDE device
;
; Does the same as the boot floppy (floppy-images/src/boot/v30ideboot.asm), without its five known faults. The kernel is a file in
; the root directory of a V7 file system with blocks of 1024 bytes. The file system is in the first partition of a
; MBR, or it fills the whole device. If there is an MBR, but no file system in the partition, the whole device is tried. Numbers with 32 bits are stored with the high word first.
;
; Kernel file: header with 16 bytes (magic number 0411 octal, length of text, data, bss, symbols, start address), text,
; data. The text goes to 0D000, the data to 00000. The first 1006H bytes of the data are not copied: there are the
; interrupt vectors, the variables of the ROM and the wake-up block of the KES.
;
; Buffers in the highest 6 KByte of the RAM (ide_buffer): 0000 one block of a file, 0400 the block with the numbers of
; the blocks from 10 on. Variables: ldr_... in vars.s.
;==============================================================================
FS_BLOCK = 1024
FS_DIRECT = 10                  ; blocks of a file whose numbers are in the i-node
FS_BLOCKS = FS_DIRECT+256       ; longest file: 266 KByte
KERNEL_MAGIC = 0x0109           ; 0411 octal: text and data in different segments
KERNEL_TEXT = 0x0d00            ; segment of the text
KERNEL_SKIP = 0x1006            ; bytes of the data that are not copied
KERNEL_SP = 0x006c              ; stack pointer as with the loader on a floppy, SS = BOOT_STACK

;------------------------------------------------------------------------------
; Load and start the kernel [boot_name] from the IDE device AL (4 or 5). Comes back only after an error, which has been
; printed
;------------------------------------------------------------------------------
kernel_boot:
        push    ax
        sub     al,#DEV_FLOPPIES
        mov     [ide_unit],al
        pop     ax
        call    act_print
        .asciz  "BOOTING FROM "
        call    dev_print
        call    act_print
        .asciz  " /"
        call    kernel_print_name
        call    act_print
        .asciz  " ... "
        call    kernel_load             ; SI = message if CF = 1
        jb      kernel_error
        call    act_print
        .ascii  "OK"
        .byte   0x0d,0
        call    nmi_enable
        mov     ax,#BOOT_STACK
        mov     ss,ax
        mov     sp,#KERNEL_SP
        xor     ax,ax
        mov     es,ax
        sti
        jmpf    [ldr_start]

kernel_error:
        call    act_text
        br      act_newline

;------------------------------------------------------------------------------
; Load the kernel. Out: [ldr_start] = start address. CF = 1: error, SI = message
;------------------------------------------------------------------------------
kernel_load:
        xor     ax,ax                   ; read the MBR
        mov     [ldr_base],ax
        mov     [ldr_base+2],ax
        xor     dx,dx
        xor     bx,bx
        call    fs_read
        mov     si,#txt_read_error
        jb      kernel_load_end
        call    ide_buffer
        seg     es
        cmp     word ptr [0x01fe],#0xaa55
        jne     kernel_root
        seg     es
        mov     ax,[0x01be+8]           ; first sector of the first partition
        mov     [ldr_base],ax
        seg     es
        mov     ax,[0x01be+10]
        mov     [ldr_base+2],ax

kernel_root:
        call    root_open
        jnb     kernel_search
        mov     ax,[ldr_base]
        or      ax,[ldr_base+2]
        je      kernel_load_error
        push    si                      ; not in the partition: the whole device? AA55 can be a rest of an old MBR
        xor     ax,ax
        mov     [ldr_base],ax
        mov     [ldr_base+2],ax
        call    root_open
        pop     bx
        jnb     kernel_search
        mov     si,bx                   ; no: print the first message
        ret

        ; Search the name
kernel_search:
        call    file_entry              ; next entry: number of the i-node, 14 characters
        mov     si,#txt_not_found
        jb      kernel_load_end
        cmp     word ptr [ldr_entry],#0 ; free entry
        je      kernel_search
        push    ds
        pop     es
        mov     si,#ldr_entry+2
        mov     di,#boot_name
        mov     cx,#7
        repe
        cmpsw
        jne     kernel_search
        mov     ax,[ldr_entry]
        call    file_open
        jnb     kernel_header
        ret

kernel_load_error:
        stc

kernel_load_end:
        ret

        ; Open the root directory, i-node 2. CF = 1: error, SI = message
root_open:
        mov     ax,#2
        call    file_open
        jb      root_open_end
        mov     ax,[ldr_inode]
        and     ax,#0xf000
        cmp     ax,#0x4000              ; directory; CF = 0 if equal
        mov     si,#txt_no_fs
        jne     kernel_load_error

root_open_end:
        ret

        ; Header
kernel_header:
        call    file_entry
        mov     si,#txt_no_kernel
        jb      kernel_load_end
        cmp     word ptr [ldr_entry],#KERNEL_MAGIC
        jne     kernel_load_error
        mov     ax,[ldr_entry+10]
        mov     [ldr_start],ax
        mov     ax,#KERNEL_TEXT
        mov     [ldr_start+2],ax

        ; Text
        mov     es,ax
        xor     di,di
        mov     cx,[ldr_entry+2]
        call    file_read
        jb      kernel_short
        xor     di,di                   ; data: first forget KERNEL_SKIP bytes
        mov     es,di
        mov     ax,[ldr_entry+4]
        cmp     ax,#16*KERNEL_TEXT      ; longer: it would overwrite the text
        ja      kernel_load_error
        mov     cx,#KERNEL_SKIP
        cmp     ax,cx
        jnb     kernel_skip
        mov     cx,ax

kernel_skip:
        sub     ax,cx
        push    ax
        mov     byte ptr [ldr_skip],#1
        call    file_read
        mov     byte ptr [ldr_skip],#0
        pop     cx
        jb      kernel_short
        call    file_read

kernel_short:                           ; CF = 1: error, or the file is too short
        mov     si,#txt_read_error
        ret

txt_read_error:
        .asciz  "READ ERROR"

txt_no_fs:
        .asciz  "NO FILE SYSTEM"

txt_not_found:
        .asciz  "FILE NOT FOUND"

txt_no_kernel:
        .asciz  "FILE IS NOT A KERNEL"

;------------------------------------------------------------------------------
; Open the file with the i-node AX. CF = 1: error, SI = message
; There are 16 i-nodes with 64 bytes in each block, the first one is number 1 in block 2.
;------------------------------------------------------------------------------
file_open:
        dec     ax
        push    ax
        mov     cl,#4
        shr     ax,cl
        add     ax,#2
        xor     dx,dx
        xor     bx,bx
        call    fs_read
        pop     bx
        mov     si,#txt_read_error
        jb      file_open_end
        and     bx,#15
        mov     cl,#6
        shl     bx,cl
        push    ds
        call    ide_buffer
        push    es
        push    ds
        pop     es
        pop     ds
        mov     ax,[bx]                 ; mode
        lea     si,[bx+8]               ; size and numbers of the blocks
        mov     di,#ldr_inode
        stosw
        mov     cx,#22
        rep
        movsw
        pop     ds
        mov     [ldr_next],cx           ; 0
        mov     [ldr_left],cx
        mov     [ldr_indirect],cl
        mov     [ldr_skip],cl
        mov     dx,[ldr_size]           ; number of blocks = (size + 1023) / 1024
        mov     ax,[ldr_size+2]
        add     ax,#FS_BLOCK-1
        adc     dx,#0
        mov     cl,#10

file_open_shift:
        shr     dx,#1
        rcr     ax,#1
        dec     cl
        jne     file_open_shift
        mov     [ldr_blocks],ax
        mov     si,#txt_no_fs
        or      dx,dx
        jne     file_open_bad
        or      ax,ax                   ; empty file
        je      file_open_bad
        cmp     ax,#FS_BLOCKS+1
        cmc
        ret

file_open_bad:
        stc

file_open_end:
        ret

;------------------------------------------------------------------------------
; Read the next 16 bytes of the file to ldr_entry. CF = 1: end of the file or error
;------------------------------------------------------------------------------
file_entry:
        push    ds
        pop     es
        mov     di,#ldr_entry
        mov     cx,#16

;------------------------------------------------------------------------------
; Read the next CX bytes of the file to ES:DI. Out: DI behind them, CF = 1: end of the file or error
; [ldr_skip] = 1: do not copy them
;------------------------------------------------------------------------------
file_read:
        jcxz    file_read_ready
        mov     ax,[ldr_left]
        or      ax,ax
        jne     file_read_part
        push    cx
        push    di
        push    es
        call    file_block
        pop     es
        pop     di
        pop     cx
        jb      file_read_end
        mov     ax,#FS_BLOCK
        mov     [ldr_left],ax

file_read_part:
        mov     si,#FS_BLOCK            ; position in the buffer
        sub     si,[ldr_left]
        cmp     ax,cx
        jb      file_read_length
        mov     ax,cx

file_read_length:                       ; AX = number of bytes from this block
        sub     [ldr_left],ax
        sub     cx,ax
        cmp     byte ptr [ldr_skip],#0
        je      file_read_copy
        add     di,ax
        jmp     file_read

file_read_copy:
        push    cx
        mov     cx,ax
        push    ds
        push    es
        call    ide_buffer
        push    es
        pop     ds
        pop     es
        rep
        movsb
        pop     ds
        pop     cx
        jmp     file_read

file_read_ready:
        clc

file_read_end:
        ret

;------------------------------------------------------------------------------
; Read the next block of the file to the buffer. CF = 1: end of the file or error
;------------------------------------------------------------------------------
file_block:
        mov     bx,[ldr_next]
        cmp     bx,[ldr_blocks]
        cmc
        jb      file_block_end
        inc     word ptr [ldr_next]
        sub     bx,#FS_DIRECT
        jnb     file_block_indirect
        add     bx,#FS_DIRECT
        call    file_number
        jmp     file_block_read

file_block_indirect:
        cmp     byte ptr [ldr_indirect],#0
        jne     file_block_number
        push    bx                      ; read the block with the numbers
        mov     bx,#FS_DIRECT
        call    file_number
        mov     bx,#FS_BLOCK
        call    fs_read
        pop     bx
        jb      file_block_end
        mov     byte ptr [ldr_indirect],#1

file_block_number:
        call    ide_buffer
        shl     bx,#1
        shl     bx,#1
        seg     es
        mov     dx,[bx+FS_BLOCK]
        seg     es
        mov     ax,[bx+FS_BLOCK+2]

file_block_read:
        xor     bx,bx
        mov     cx,ax
        or      cx,dx
        jne     fs_read
        call    ide_buffer              ; number 0: this block was never written, it contains zeros
        xor     di,di
        xor     ax,ax
        mov     cx,#FS_BLOCK/2
        rep
        stosw

file_block_end:
        ret

file_number:                            ; DX:AX = number BX of the i-node: 3 bytes, bits 16-23, 0-7, 8-15
        mov     si,bx
        shl     si,#1
        add     si,bx
        mov     dl,[si+ldr_addr]
        mov     dh,#0
        mov     ax,[si+ldr_addr+1]
        ret

;------------------------------------------------------------------------------
; Read the block DX:AX of the file system to the offset BX of the buffer. CF = 1: error. Changes all registers except
; for SI, BP, DS
;------------------------------------------------------------------------------
fs_read:
        shl     ax,#1                   ; 2 sectors
        rcl     dx,#1
        add     ax,[ldr_base]
        adc     dx,[ldr_base+2]
        push    ax
        call    ide_buffer
        pop     ax
        mov     di,bx
        mov     cx,#2
        br      ide_read

;------------------------------------------------------------------------------
; Name of the kernel: from the parameter [boot_param] in small letters, up to a blank or the end of the command, at most
; 14 characters. No name: mutos
;------------------------------------------------------------------------------
kernel_name:
        push    ds
        pop     es
        mov     di,#boot_name
        mov     cx,#7
        xor     ax,ax
        rep
        stosw
        mov     di,#boot_name
        les     si,[boot_param]
        mov     ax,es
        or      ax,si
        je      kernel_name_default
        mov     cx,#14
        seg     es
        cmp     byte ptr [si],#'/       ; the root directory is meant always
        jne     kernel_name_next
        inc     si

kernel_name_next:
        seg     es
        lodsb
        cmp     al,#0x21
        jb      kernel_name_end
        cmp     al,#';
        je      kernel_name_end
        cmp     al,#'>
        je      kernel_name_end
        cmp     al,#'A
        jb      kernel_name_store
        cmp     al,#'Z
        ja      kernel_name_store
        add     al,#0x20

kernel_name_store:
        mov     [di],al
        inc     di
        loop    kernel_name_next

kernel_name_end:
        cmp     di,#boot_name
        jne     kernel_name_ready

kernel_name_default:
        mov     word ptr [boot_name],#0x756d  ; "mutos"
        mov     word ptr [boot_name+2],#0x6f74
        mov     byte ptr [boot_name+4],#'s

kernel_name_ready:
        ret

kernel_print_name:
        mov     si,#boot_name
        mov     cx,#14

kernel_print_next:
        lodsb
        call    act_putc_safe           ; skips the zeros behind the name
        loop    kernel_print_next
        ret
