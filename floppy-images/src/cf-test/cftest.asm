; Test floppy for CF cards at the IDE interface of the A7100_V30IDE
;
; Description:
; - Starts from a floppy drive like an operating system. Shows all the time what both IDE devices answer, also while a
;   CF card is inserted or removed, and tests both devices when a key is pressed.
; - Purpose: find out why some CF cards (Cisco, no-name) are not recognised as slave beside the DOM.
;   What each line means: README.md in this folder.
; - Nothing is written to a floppy or to an IDE device. The commands are IDENTIFY DEVICE, READ SECTORS and
;   EXECUTE DEVICE DIAGNOSTIC.
; - "Blind": if device 0 covers the status of the card with 00, the program sends the command, waits 200 ms and reads the
;   data without looking at the status.
;
; Rules of this program:
; - The screen is only used with the slow clock (3.6864 MHz). "FAST" = 15 MHz.
; - No interrupts, the interrupt of the IDE devices is switched off.
; - Works with the ROM V1.1 (original or patched) and with the new ROM V2: it uses KES_READ at its fixed address, the
;   character output of the monitor, and the vector of INT 3 for the way back.
;
; Assembler: as86 (Ubuntu package bin86). Build: ./build.sh
; ---------------------------------------------------------------------------------------------------------------------

PROGSEG     =   0x1000              ; program, its variables and its stack: 10000-1FFFF

KESSEG      =   0xfd0d              ; segment of the KES driver in the ROM
KES_READ    =   0x0381              ; kes_read (far): unit, record (2 words), address of the buffer (2 words)
CO_SEG      =   0xfffb              ; character output of the monitor (far): character on the stack
CO_OFF      =   0x0020

; Ports of the ZVE
PIC1        =   0xc2                ; mask
PPIA        =   0xc8                ; bit 4 = clock (0 fast, 1 slow), bit 5 = soft reset
PPICTL      =   0xce
CNT1        =   0xd2                ; 153.6 kHz
PITCTL      =   0xd6
USARTD      =   0xd8                ; keyboard
USARTS      =   0xda                ; status
KESPORT     =   0x0100

; IDE registers
IDATA       =   0xe010
IERR        =   0xe012              ; read: error, write: features
ISCNT       =   0xe014
ISECT       =   0xe016
ICYLL       =   0xe018
ICYLH       =   0xe01a
IDHEAD      =   0xe01c
ICMD        =   0xe01e              ; write: command, read: status
ICTL        =   0xe02c              ; device control: 4 = reset, 2 = no interrupts

BSY         =   0x80                ; status
DF          =   0x20
DRQ         =   0x08
ERR         =   0x01

DEV0        =   0xa0                ; values for the device/head register
DEV1        =   0xb0

ROUNDS      =   256                 ; register test: rounds with 4 registers each
IDREADS     =   20                  ; IDENTIFY at 15 MHz

; ---------------------------------------------------------------------------------------------------------------------
; First record (256 bytes). The ROM calls it with the unit (8 to 11 = F0 to F3) on the stack.
; It loads the complete program to PROGSEG:0
; ---------------------------------------------------------------------------------------------------------------------
org 0
        mov     bp,sp
        mov     di,6[bp]            ; unit: behind the return address and the record size
        xor     si,si               ; record
load:
        push    si                  ; the routine of the ROM changes SI and DI
        push    di
        push    di                  ; unit
        xor     ax,ax               ; record, high and low word
        push    ax
        push    si
        mov     ax,#PROGSEG         ; buffer: record * 256
        push    ax
        mov     ax,si
        xchg    al,ah
        push    ax
        call    #KESSEG:#KES_READ   ; takes the five words from the stack
        pop     di
        pop     si
        inc     si
        cmp     si,#(progend+255)/256
        jb      load
        jmp     #PROGSEG:#main

; ---------------------------------------------------------------------------------------------------------------------
; Volume label: tells the ROM the format of the floppy, as on a MUTOS floppy
; ---------------------------------------------------------------------------------------------------------------------
IF * > 0x180
FAIL
ENDIF
org 0x180
        .ascii  "V30CFTEST "
        .byte   0x0f                ; valid label, 5.25 inch, MFM, two sides. Track 0 side 0 is always FM
        .byte   5,0,1,0,0,0x0a,0,0,0,0,0,0,0,0,0,0,0
        .word   256                 ; bytes per record
        .byte   0,0,0,0,0x30,0,0,0,0,0,0,0,0,0,0,0,0,0
        .byte   0x50,0,0,2,0x10,0,1,1   ; drive parameters: 80 cylinders, 2 heads, 16 sectors of 256 bytes, MFM
IF * > 0x1c0
FAIL
ENDIF
org 0x1c0

; ---------------------------------------------------------------------------------------------------------------------
; Main program: live line until a key is pressed
; ---------------------------------------------------------------------------------------------------------------------
main:
        pushf
        pop     ax
        cli
        cld
        mov     bx,cs
        mov     ds,bx
        mov     es,bx
        mov     oldfl,ax            ; keep the state for the way back to the monitor
        mov     oldss,ss
        mov     oldsp,sp
        mov     ss,bx
        mov     sp,#0xfffe
        call    slow
        in      al,#PIC1
        mov     oldmask,al

        mov     ax,#txt_title
        call    puts
        xor     al,al               ; test for the V30, as in the IDE boot loader: its MUL does not change the zero flag
        mov     al,#0x40
        mul     al,al
        jz      is_v30
        mov     ax,#txt_8086
        call    puts
        br      exit

is_v30:
        mov     word ptr testno,#0
        mov     dx,#ICTL            ; no interrupts
        mov     al,#2
        out     dx,al

menu:
        mov     ax,#txt_menu
        call    puts
        mov     di,#shown           ; print the first values in any case
        mov     cx,#8
        xor     ax,ax
        rep
        stosw

live:
        mov     byte ptr device,#DEV1
        mov     di,#regs+8
        call    readregs
        mov     byte ptr device,#DEV0
        mov     di,#regs
        call    readregs
        mov     si,#regs
        mov     di,#shown
        mov     cx,#8
        repe
        cmpsw
        je      live_key
        mov     si,#regs
        mov     di,#shown
        mov     cx,#8
        rep
        movsw
        mov     al,#13              ; write over the same line
        call    putc
        mov     si,#regs
        mov     al,#0x30
        call    prregs
        mov     ax,#txt_gap
        call    puts
        mov     si,#regs+8
        mov     al,#0x31
        call    prregs
        mov     ax,#200             ; at most 5 changes per second
        call    waitms

live_key:
        in      al,#USARTS
        test    al,#2
        je      live
        in      al,#USARTD
        and     al,#0x7f
        cmp     al,#0x61            ; small letters: the same as capitals
        jb      live_upper
        and     al,#0x5f
live_upper:
        cmp     al,#0x45            ; E
        je      exit
        cmp     al,#0x52            ; R
        je      restart
        mov     si,#cards
live_card:
        cmp     byte ptr [si],#0    ; unknown key
        je      live
        cmp     al,[si]
        je      live_test
        add     si,#4
        j       live_card
live_test:
        mov     ax,2[si]
        call    testcard
        br      menu

; ---------------------------------------------------------------------------------------------------------------------
; Restart of the computer with the soft reset (bit 5 of port A of the PPI), as MUTOS does it. It has the same effect as the
; RESET key: also /IDERESET becomes active, so the master looks again if there is a slave, while the card has been
; under power for a long time
; ---------------------------------------------------------------------------------------------------------------------
restart:
        mov     ax,#txt_restart
        call    puts
        mov     ax,#200
        call    waitms
        mov     al,#0x84
        out     #PPICTL,al
        call    pause
        mov     al,#0x30            ; slow clock, reset
        out     #PPIA,al
restart1:
        j       restart1

; ---------------------------------------------------------------------------------------------------------------------
; Back to the monitor through the vector of INT 3, as the IDE boot loader does it
; ---------------------------------------------------------------------------------------------------------------------
exit:
        cli
        call    slow
        call    newline
        mov     dx,#KESPORT         ; clear the interrupt request of the KES
        xor     al,al
        out     dx,al
        mov     al,#0x70            ; stop timer 1
        out     #PITCTL,al
        mov     al,oldmask
        out     #PIC1,al
        mov     ss,oldss
        mov     sp,oldsp
        push    oldfl               ; stack frame of the interrupt: the monitor shows the address of "exit"
        push    cs
        mov     ax,#exit
        push    ax
        xor     ax,ax
        mov     ds,ax
        push    [0x0e]
        push    [0x0c]
        retf

; ---------------------------------------------------------------------------------------------------------------------
; Complete test of both devices. AX = name of the card
; ---------------------------------------------------------------------------------------------------------------------
testcard:
        push    ax
        call    newline
        call    newline
        mov     ax,#txt_test
        call    puts
        inc     word ptr testno
        mov     ax,testno
        mov     cx,#0x0100
        call    prword
        mov     ax,#txt_colon
        call    puts
        pop     ax
        call    puts
        mov     ax,#txt_head
        call    puts

        mov     byte ptr device,#DEV0       ; both devices as they are now, without a reset
        call    before
        mov     byte ptr device,#DEV1
        call    before

        mov     dx,#ICTL            ; software reset of both devices
        mov     al,#6
        out     dx,al
        mov     ax,#2
        call    waitms
        mov     dx,#ICTL
        mov     al,#2
        out     dx,al
        mov     ax,#2               ; the status is valid after 2 ms
        call    waitms
        call    tstart
        mov     word ptr since,#308
        mov     byte ptr device,#DEV0
        call    after
        mov     al,ready
        mov     ready0,al
        mov     byte ptr device,#DEV1
        call    after

        mov     di,#idsave          ; nothing known about device 0
        mov     cx,#256
        xor     ax,ax
        rep
        stosw
        mov     al,ready            ; device 0 first
        push    ax
        mov     al,ready0
        mov     ready,al
        mov     byte ptr device,#DEV0
        call    testdev
        mov     ax,result
        mov     result0,ax
        mov     si,#idbuf
        mov     di,#idsave
        mov     cx,#256
        rep
        movsw
        pop     ax
        mov     ready,al
        mov     byte ptr device,#DEV1
        call    testdev

        call    diag

        mov     ax,#txt_res0
        call    puts
        mov     ax,result0
        call    puts
        mov     ax,#txt_res1
        call    puts
        mov     ax,result
        call    puts
        call    newline

        mov     byte ptr device,#DEV0       ; leave device 0 selected
        br      select

; ---------------------------------------------------------------------------------------------------------------------
; Line "BEFORE RESET": registers and IDENTIFY of [device]
; ---------------------------------------------------------------------------------------------------------------------
before:
        mov     ax,#txt_before
        call    puts
        mov     di,#regs
        call    readregs
        mov     si,#regs
        call    devdigit
        call    prregs
        mov     ax,#txt_ident
        call    puts
        mov     di,#idbuf
        call    identify
        jb      before1
        call    prname
        br      newline
before1:
        call    prstatus
        br      newline

; ---------------------------------------------------------------------------------------------------------------------
; Line "AFTER RESET": wait until [device] is ready, then its registers.
; Out: [ready] = 0 ready, 1 busy for 10 s, 2 the status is always FF (1 s)
; ---------------------------------------------------------------------------------------------------------------------
after:
        mov     ax,#txt_after
        call    puts
        call    select
        mov     byte ptr ready,#0
        mov     bl,#0xff            ; AND of all values
after1:
        call    elapsed
        mov     dx,#ICMD
        in      al,dx
        and     bl,al
        test    al,#BSY
        je      after3
        cmp     bl,#0xff
        jne     after2
        cmp     word ptr since+2,#3
        jb      after1
        mov     byte ptr ready,#2
        j       after3
after2:
        cmp     word ptr since+2,#24
        jb      after1
        mov     byte ptr ready,#1
after3:
        mov     di,#regs
        call    readregs
        mov     si,#regs
        call    devdigit
        call    prregs
        mov     al,ready
        cmp     al,#0
        jne     after4
        mov     ax,#txt_ready
        call    puts
        call    prsince
        br      newline
after4:
        cmp     al,#1
        mov     ax,#txt_busy
        je      after5
        mov     ax,#txt_ff
after5:
        call    puts
        br      newline

; ---------------------------------------------------------------------------------------------------------------------
; All tests of [device] after the reset. Out: [result] = text
; ---------------------------------------------------------------------------------------------------------------------
testdev:
        mov     word ptr result,#0
        mov     di,#idbuf
        mov     cx,#256
        xor     ax,ax
        rep
        stosw
        mov     ax,#txt_device
        call    puts
        call    devdigit
        call    putc

; Does the device drive the data lines? If not, a read gives what was on the lines before: the value of the last write
        call    select
        xor     al,al
        call    follow
        mov     bus0,al
        mov     al,#0xff
        call    follow
        mov     busff,al
        mov     ax,#txt_bus0
        call    puts
        mov     al,bus0
        call    prbyte
        mov     ax,#txt_busff
        call    puts
        mov     al,busff
        call    prbyte

; Does the sector count register keep its value, while other values are written to another register?
        mov     dx,#ISCNT
        mov     al,#0xa5
        out     dx,al
        mov     dx,#ICYLH
        xor     al,al
        out     dx,al
        mov     dx,#ISCNT
        in      al,dx
        mov     keep0,al
        mov     dx,#ICYLH
        mov     al,#0xff
        out     dx,al
        mov     dx,#ISCNT
        in      al,dx
        mov     keepff,al

; Registers
        mov     ax,#txt_regs
        call    puts
        mov     word ptr clk,#0
        call    regtest
        mov     eslow,bp
        mov     ax,bad
        mov     badslow,ax
        mov     word ptr clk,#2
        call    regtest
        mov     efast,bp
        mov     ax,eslow
        mov     cx,#0x0100
        call    prword
        mov     ax,#txt_fast
        call    puts
        mov     ax,efast
        mov     cx,#0x0100
        call    prword
        call    newline
        mov     bx,badslow
        cmp     word ptr eslow,#0
        jne     testdev1
        mov     bx,bad
        cmp     word ptr efast,#0
        je      testdev2
testdev1:                             ; BL = first wrong value, BH = the value that was written
        push    bx
        mov     ax,#txt_wrote
        call    puts
        pop     ax
        push    ax
        xchg    al,ah
        call    prbyte
        mov     ax,#txt_read
        call    puts
        pop     ax
        call    prbyte
        call    newline
testdev2:

; IDENTIFY with the slow clock, then again and again with the fast clock
        mov     word ptr clk,#0
        mov     byte ptr idok,#0
        mov     byte ptr idfast,#0
        mov     byte ptr blind,#0
        mov     word ptr wrong,#0
        mov     ax,#txt_idslow
        call    puts
        mov     di,#idbuf
        call    identify
        jb      testdev3
        mov     byte ptr idok,#1
        mov     ax,#txt_ok
        call    puts
        j       testdev4
testdev3:
        call    prstatus
testdev4:
        mov     al,cmdst            ; for the result
        mov     idst,al
        mov     ax,#txt_after2
        call    puts
        call    prsince
        cmp     byte ptr idok,#0
        jne     testdev42
        cmp     byte ptr idst,#0
        jne     testdev42
        cmp     word ptr eslow,#0
        jne     testdev42
        mov     byte ptr blind,#1   ; the registers work, but the status is 00: try it without the status
        mov     ax,#txt_blind
        call    puts
        mov     di,#idbuf
        call    identify
        call    sensible
        mov     ax,#txt_nodata
        jb      testdev41
        mov     byte ptr idok,#1
        mov     ax,#txt_ok
testdev41:
        call    puts
testdev42:

        mov     ax,#txt_fast
        call    puts
        mov     word ptr clk,#2
        mov     cx,#IDREADS
testdev5:
        push    cx
        mov     di,#idbuf2
        call    go
        call    identify
        call    slow
        pop     cx
        jb      testdev8
        cmp     byte ptr idok,#0    ; blind and no data: there is nothing to compare
        je      testdev8
        push    cx
        mov     si,#idbuf
        mov     di,#idbuf2
        mov     cx,#256
testdev6:
        repe
        cmpsw
        je      testdev7
        inc     word ptr wrong
        or      cx,cx
        jne     testdev6
testdev7:
        pop     cx
        loop    testdev5
        mov     byte ptr idfast,#1
        mov     ax,wrong
        mov     cx,#0x0100
        call    prword
        mov     ax,#txt_wrong
        call    puts
        j       testdev9
testdev8:
        call    prstatus
testdev9:
        call    newline
        mov     word ptr clk,#0
        cmp     byte ptr idok,#0
        jne     testdev10
        br      judge

; Name and important words
testdev10:
        mov     ax,#txt_blanks
        call    puts
        call    prname
        mov     ax,#txt_fw
        call    puts
        mov     si,#idbuf+46
        mov     cx,#4
        call    prtext
        mov     ax,#txt_comma
        call    puts
        mov     ax,idbuf+120        ; words 60 and 61: number of sectors. 2048 are 1 MiB
        mov     dx,idbuf+122
        mov     bx,#2048
        call    div32
        mov     cx,#0x0100
        call    prnum
        mov     ax,#txt_mib
        call    puts
        mov     si,#words
testdev11:
        lodsw
        or      ax,ax
        je      testdev12
        call    puts                ; "W49="
        lodsw
        mov     bx,ax
        mov     ax,[bx]
        call    prhex
        j       testdev11
testdev12:
        call    newline

; Sector 0 with LBA (slow, fast) and with cylinder 0, head 0, sector 1. Printed: sum of the words
        mov     ax,#txt_sector
        call    puts
        mov     byte ptr lba,#0x40
        call    sector
        mov     al,secok
        mov     lbaok,al
        mov     ax,sum
        mov     lbasum,ax
        mov     ax,#txt_fast
        call    puts
        mov     word ptr clk,#2
        call    sector
        mov     al,secok
        mov     fastok,al
        mov     ax,sum
        mov     fastsum,ax
        mov     word ptr clk,#0
        mov     ax,#txt_chs
        call    puts
        mov     byte ptr lba,#0
        call    sector
        call    newline

; ---------------------------------------------------------------------------------------------------------------------
; Result: the first of these points that is true
; ---------------------------------------------------------------------------------------------------------------------
judge:
        mov     bx,#res_ff
        cmp     byte ptr ready,#2
        je      judged
        mov     bx,#res_float       ; the lines keep the last value
        mov     al,bus0
        or      al,al
        jne     judge1
        cmp     byte ptr busff,#0xff
        je      judged
judge1:
        mov     bx,#res_busy
        cmp     byte ptr ready,#1
        je      judged
        cmp     byte ptr idok,#0
        jne     judge4
        cmp     byte ptr idst,#0    ; device 0 answers with 00 for a device 1 that it does not know
        jne     judge3
        mov     bx,#res_noid
        cmp     word ptr eslow,#0
        je      judged
        mov     bx,#res_none
        mov     al,keep0
        cmp     al,keepff
        jne     judged
        or      al,al
        je      judged
        mov     bx,#res_hangs
        cmp     al,#0x80
        je      judged
judge3:
        mov     bx,#res_ignored
        cmp     word ptr eslow,#ROUNDS*3
        jnb     judged
        mov     bx,#res_regslow
        cmp     word ptr eslow,#0
        jne     judged
        mov     bx,#res_error
        mov     al,idst
        test    al,#ERR+DF
        jne     judged
        mov     bx,#res_nodata
judged:
        mov     result,bx
        ret

judge4:
        mov     bx,#res_hidden
        cmp     byte ptr blind,#0
        jne     judge4x
        mov     bx,#res_regslow
        cmp     word ptr eslow,#0
        jne     judge4x
        mov     bx,#res_regfast
        cmp     word ptr efast,#0
        jne     judge9
        mov     bx,#res_idfast
        cmp     byte ptr idfast,#0
        je      judge9
        cmp     word ptr wrong,#0
        jne     judge9
        mov     si,#idbuf           ; is it the same device as device 0?
        mov     di,#idsave
        mov     cx,#256
        repe
        cmpsw
        mov     bx,#res_same
        je      judge9
        mov     bx,#res_nolba
        test    byte ptr idbuf+99,#2
        je      judge9
        mov     bx,#res_sector
        cmp     byte ptr lbaok,#0
        je      judge9
        mov     bx,#res_secfast
        cmp     byte ptr fastok,#0
        je      judge9
        mov     ax,lbasum
        cmp     ax,fastsum
        jne     judge9
        mov     bx,#res_ok
judge4x:
judge9:
        mov     result,bx
        ret

; ---------------------------------------------------------------------------------------------------------------------
; EXECUTE DEVICE DIAGNOSTIC: both devices test themselves. Device 0 waits up to 6 s for the answer of device 1 (on a
; line of its own, PDIAG). Error register: 01 = good, 81 from device 0 = no answer from device 1
; ---------------------------------------------------------------------------------------------------------------------
diag:
        mov     ax,#txt_diag
        call    puts
        mov     byte ptr device,#DEV0
        call    select
        mov     dx,#ICMD
        mov     al,#0x90
        out     dx,al
        mov     ax,#2
        call    waitms
        mov     ax,#17
        call    waitbsy
        call    prdiag
        mov     ax,#txt_diag1
        call    puts
        mov     byte ptr device,#DEV1
        call    select
        mov     ax,#2
        call    waitbsy
        call    prdiag
        br      newline

prdiag:
        mov     cmdst,al
        mov     dx,#IERR
        in      al,dx
        mov     cmder,al
        br      prstatus

; ---------------------------------------------------------------------------------------------------------------------
; Accesses to the devices
; ---------------------------------------------------------------------------------------------------------------------
select:                             ; select [device]
        mov     dx,#IDHEAD
        mov     al,device
        out     dx,al
wait400:                            ; at least 400 ns, for registers after a command or a selection. Keeps all registers
        push    ax
        push    cx
        mov     cl,#50
        shr     ah,cl
        pop     cx
        pop     ax
        ret

readregs:                           ; read 8 registers of [device] to DI: status, alternate status, error ... head
        call    select
        mov     dx,#ICMD
        in      al,dx
        stosb
        mov     dx,#ICTL            ; alternate status
        in      al,dx
        stosb
        mov     dx,#IERR
        mov     cx,#6
readregs1:
        in      al,dx
        stosb
        inc     dx
        inc     dx
        loop    readregs1
        ret

follow:                             ; write AL to the sector register, then read the status
        mov     dx,#ISECT
        out     dx,al
        mov     dx,#ICMD
        in      al,dx
        ret

; Register test with the clock [clk]: write 4 registers, read them. Out: BP = errors, [bad] = first wrong value and the
; right value. Afterwards the clock is slow
regtest:
        call    select
        xor     bp,bp
        mov     cx,#ROUNDS
        call    go
regtest1:
        push    cx
        mov     al,cl               ; four values with many changes between them
        mov     ah,al
        not     ah
        mov     bx,ax
        xor     bx,#0x5555
        mov     dx,#ISCNT
        out     dx,al
        mov     dx,#ISECT
        mov     al,ah
        out     dx,al
        mov     dx,#ICYLL
        mov     al,bl
        out     dx,al
        mov     dx,#ICYLH
        mov     al,bh
        out     dx,al
        mov     dx,#ISCNT
        in      al,dx
        mov     ah,cl
        call    regcheck
        mov     dx,#ISECT
        in      al,dx
        mov     ah,cl
        not     ah
        call    regcheck
        mov     dx,#ICYLL
        in      al,dx
        mov     ah,bl
        call    regcheck
        mov     dx,#ICYLH
        in      al,dx
        mov     ah,bh
        call    regcheck
        pop     cx
        loop    regtest1
        br      slow

regcheck:                           ; AL = value, AH = right value
        cmp     al,ah
        je      regcheck9
        inc     bp
        cmp     bp,#1
        jne     regcheck9
        mov     bad,ax
regcheck9:
        ret

; IDENTIFY DEVICE for [device], 256 words to DI. CF = 1: no data. Out: [cmdst], [cmder] = status and error,
; [since] = time until the answer. Like in the ROM, but without a condition before it
identify:
        push    di
        call    select
        mov     ax,#2
        call    waitbsy
        mov     al,#0xec
        call    command
        pop     di
        jb      identify9
        call    data
identify9:
        ret

; Sector 0 with [clk] and [lba] to idbuf2, prints the result. Out: [secok] = 1 good, [sum]
sector:
        mov     byte ptr secok,#0
        call    go
        call    select
        mov     al,device
        or      al,lba
        mov     dx,#IDHEAD
        out     dx,al
        call    wait400
        mov     dx,#ISCNT
        mov     al,#1
        out     dx,al
        mov     dx,#ISECT
        mov     al,lba              ; 40: sector number 0, 00: sector 1
        cmp     al,#1
        mov     al,#0
        adc     al,#0
        out     dx,al
        mov     dx,#ICYLL
        xor     al,al
        out     dx,al
        mov     dx,#ICYLH
        out     dx,al
        mov     al,#0x20
        call    command
        jb      sector3
        mov     di,#idbuf2
        call    data
        call    slow
        mov     si,#idbuf2
        mov     cx,#256
        xor     bx,bx
sector2:
        lodsw
        add     bx,ax
        loop    sector2
        mov     sum,bx
        mov     byte ptr secok,#1
        mov     ax,#txt_ok
        call    puts
        mov     al,#0x20
        call    putc
        mov     ax,sum
        br      prhex
sector3:
        call    slow
        br      prstatus

; Command AL, wait for data. CF = 1: no data. Out: [cmdst], [cmder], [since]
command:
        push    ax
        mov     dx,#IERR            ; features: none
        xor     al,al
        out     dx,al
        pop     ax
        mov     dx,#ICMD
        out     dx,al
        call    wait400
        cmp     byte ptr blind,#0
        je      command0
        mov     ax,#200
        call    waitms
        mov     dx,#ICMD
        in      al,dx
        mov     cmdst,al
        mov     dx,#IERR
        in      al,dx
        mov     cmder,al
        clc
        ret
command0:
        mov     ax,#12              ; at most 5 s
        call    waitbsy
command1:                           ; some devices could show DRQ a little later than the end of BSY: up to 0.4 s more
        mov     dx,#ICMD
        in      al,dx
        mov     cmdst,al
        test    al,#DRQ+ERR+DF
        jne     command2
        test    al,#BSY
        jne     command2
        push    ax
        mov     ax,since+2
        call    elapsed
        cmp     ax,since+2          ; until the high word changes
        pop     ax
        je      command1
command2:
        mov     dx,#IERR
        in      al,dx
        mov     cmder,al
        mov     al,cmdst
        and     al,#BSY+DF+DRQ+ERR
        cmp     al,#DRQ
        je      command3
        stc
command3:
        ret

sensible:                           ; CF = 1: the name in idbuf (20 words from word 27 on) is no text
        mov     si,#idbuf+54
        mov     cx,#40
        xor     bx,bx               ; BH: number of characters that are no blanks
sensible1:
        lodsb
        cmp     al,#0x20
        jb      sensible9
        je      sensible2
        cmp     al,#0x7f
        cmc
        jb      sensible9
        cmp     al,[si]             ; a name has different characters, open lines give the same again and again
        je      sensible2
        inc     bh
sensible2:
        loop    sensible1
        cmp     bh,#4
sensible9:
        ret

data:                               ; read 256 words to DI
        mov     dx,#IDATA
        mov     cx,#256
        rep
        .byte   0x6d                ; INSW, an instruction of the V30 that the assembler does not know for the 8086
        clc
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Time: counter 1 with 153.6 kHz, also read at 15 MHz (the measuring floppy found no errors)
; tstart: [since] = 0. elapsed: update [since], in 1/153.6 ms, has to be called more often than every 426 ms
; waitbsy: wait for BSY = 0, at most AX * 0.43 s. Out: AL = status, CF = 1 still busy
; ---------------------------------------------------------------------------------------------------------------------
waitbsy:
        mov     limit,ax
        call    tstart
waitbsy1:
        call    elapsed
        mov     dx,#ICMD
        in      al,dx
        test    al,#BSY             ; CF = 0
        je      waitbsy9
        mov     dx,since+2
        cmp     dx,limit
        jb      waitbsy1
        stc
waitbsy9:
        ret

tstart:
        call    t1start
        mov     word ptr since,#0
        mov     word ptr since+2,#0
        mov     word ptr lasttime,#0
        ret

elapsed:                            ; keeps all registers
        push    ax
        push    bx
        call    t1get
        mov     bx,ax
        sub     ax,lasttime
        mov     lasttime,bx
        add     since,ax
        adc     word ptr since+2,#0
        pop     bx
        pop     ax
        ret

t1start:
        mov     al,#0x70
        out     #PITCTL,al
        xor     al,al
        call    pause
        out     #CNT1,al
        call    pause
        out     #CNT1,al
        ret

t1get:
        mov     al,#0x40
        out     #PITCTL,al
        call    pause
        in      al,#CNT1
        mov     ah,al
        call    pause
        in      al,#CNT1
        xchg    al,ah
        neg     ax
        ret

waitms:                             ; wait AX milliseconds (at most 400)
        push    bx
        push    dx
        mov     bx,#154
        mul     bx
        mov     bx,ax
        call    t1start
waitms1:
        call    t1get
        cmp     ax,bx
        jb      waitms1
        pop     dx
        pop     bx
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Output of results
; ---------------------------------------------------------------------------------------------------------------------
devdigit:                           ; AL = "0" or "1" for [device]
        mov     al,device
        and     al,#0x10
        mov     cl,#4
        shr     al,cl
        add     al,#0x30
        ret

prregs:                             ; print the character AL and the 8 registers from SI on
        call    putc
        mov     al,#0x3a
        call    putc
        mov     cx,#8
prregs1:
        push    cx
        mov     al,#0x20
        call    putc
        lodsb
        call    prbyte
        pop     cx
        loop    prregs1
        ret

prstatus:                           ; print the status and the error register of the last command
        mov     ax,#txt_st
        call    puts
        mov     al,cmdst
        call    prbyte
        mov     ax,#txt_er
        call    puts
        mov     al,cmder

prbyte:                             ; print AL as 2 hexadecimal digits. Changes AX, CX
        mov     ah,al
        mov     cx,#2
        br      prhex1

prsince:                            ; print the time [since] in ms
        mov     ax,since            ; 1/153.6 ms = 10/1536 ms
        mov     dx,since+2
        mov     bx,#10
        call    mul32
        mov     bx,#1536
        call    div32
        mov     cx,#0x0100
        call    prnum
        mov     ax,#txt_ms
        br      puts

prname:                             ; print the name of the device from idbuf: words 27 to 46, at most 28 characters
        mov     si,#idbuf+54
        mov     cx,#14

prtext:                             ; print CX words from SI on, high byte first, without blanks at the end
        mov     di,cx
        add     di,di
        add     di,si
prtext1:
        dec     di
        dec     di
        cmp     word ptr [di],#0x2020
        jne     prtext2
        loop    prtext1
        ret
prtext2:
        lodsw
        xchg    al,ah
        call    putprint
        mov     al,ah
        cmp     cx,#1               ; the very last character can be a blank
        jne     prtext3
        cmp     al,#0x20
        je      prtext9
prtext3:
        call    putprint
        loop    prtext2
prtext9:
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Clock switch: bit 4 of port A of the PPI
; The mode word 84H makes port A an output and clears it, this selects the fast clock at once. 94H makes it an input
; again, and a resistor on the V30IDE board keeps the level. Bit 5 has to stay 0 (soft reset).
; go: clock under test. slow: slow clock. Both keep all registers and flags.
; ---------------------------------------------------------------------------------------------------------------------
go:
        pushf
        seg     cs
        cmp     byte ptr clk,#0
        je      go9
        push    ax
        seg     cs
        mov     byte ptr isfast,#1
        mov     al,#0x84
        out     #PPICTL,al
        call    pause
        mov     al,#0x94
        out     #PPICTL,al
        pop     ax
go9:
        popf
        ret

slow:
        pushf
        seg     cs
        cmp     byte ptr isfast,#0
        je      slow9
        push    ax
        mov     al,#0x84
        out     #PPICTL,al
        call    pause
        mov     al,#0x10
        out     #PPIA,al
        call    pause
        mov     al,#0x94
        out     #PPICTL,al
        call    pause
        mov     al,#9               ; PC4 = 1 as in the monitor; every mode word clears port C
        out     #PPICTL,al
        seg     cs
        mov     byte ptr isfast,#0
        pop     ax
slow9:
        popf
pause:                              ; pause between two accesses to a chip: CALL and RET take about 3 us at 15 MHz
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Arithmetic with 32 bits
; div32: DX:AX = DX:AX / BX, remainder in CX. divround: the same, rounded. mul32: DX:AX = DX:AX * BX, changes CX
; ---------------------------------------------------------------------------------------------------------------------
divround:
        mov     cx,bx
        shr     cx,#1
        add     ax,cx
        adc     dx,#0
div32:
        mov     cx,ax
        mov     ax,dx
        xor     dx,dx
        div     bx
        xchg    ax,cx
        div     bx
        xchg    cx,dx
        ret

mul32:
        mov     cx,dx
        mul     bx
        xchg    ax,cx
        push    dx
        mul     bx
        pop     dx
        add     dx,ax
        mov     ax,cx
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Output, only with the slow clock. putc and tab keep all registers except for AX, the others also SI, DI and BP
; ---------------------------------------------------------------------------------------------------------------------
putprint:                           ; print AL if it is a printable character
        cmp     al,#0x20
        jb      putc9
        cmp     al,#0x7f
        jnb     putc9
putc:
        push    ax
        call    #CO_SEG:#CO_OFF     ; takes the character from the stack, keeps all registers
        inc     byte ptr col
putc9:
        ret

newline:
        mov     al,#13
        call    putc
        mov     al,#10
        call    putc
        mov     byte ptr col,#0
        ret

puts:                               ; print the text AX, its end is 0. 10 = new line
        push    si
        mov     si,ax
puts1:
        lodsb
        or      al,al
        je      puts9
        cmp     al,#10
        je      puts2
        call    putc
        j       puts1
puts2:
        call    newline
        j       puts1
puts9:
        pop     si
        ret

tab:                                ; print blanks, at least one, up to column AL
        push    ax
        mov     al,#0x20
        call    putc
        pop     ax
        cmp     col,al
        jb      tab
        ret

prword:                             ; print AX, CX as for prnum
        xor     dx,dx

prnum:                              ; print DX:AX. CH = width, filled with blanks. CL = digits behind the point
        push    si
        push    di
        mov     width,ch
        mov     digits,cl
        mov     di,#numend
        mov     bx,#10
prnum1:
        call    div32
        add     cl,#0x30
        dec     di
        mov     [di],cl
        dec     byte ptr width
        dec     byte ptr digits
        jne     prnum2
        dec     di
        mov     byte ptr [di],#0x2e
        dec     byte ptr width
        j       prnum1              ; a digit has to stand before the point
prnum2:
        jns     prnum1              ; the point comes later
        mov     cx,ax
        or      cx,dx
        jne     prnum1
        j       prnum4
prnum3:
        mov     al,#0x20
        call    putc
        dec     byte ptr width
prnum4:
        cmp     byte ptr width,#0
        jg      prnum3
prnum5:
        mov     al,[di]
        call    putc
        inc     di
        cmp     di,#numend
        jne     prnum5
        pop     di
        pop     si
        ret

prhex:                              ; print AX as 4 hexadecimal digits
        mov     cx,#4
prhex1:
        push    cx
        mov     cl,#4
        rol     ax,cl
        push    ax
        and     al,#15
        add     al,#0x30
        cmp     al,#0x3a
        jb      prhex2
        add     al,#7
prhex2:
        call    putc
        pop     ax
        pop     cx
        loop    prhex1
        ret

; ---------------------------------------------------------------------------------------------------------------------
; Texts
; ---------------------------------------------------------------------------------------------------------------------
txt_title:
        .byte   10
        .ascii  "CF CARD TEST 1.1 FOR THE A7100_V30IDE, 2026-12-24. READS ONLY, WRITES NOTHING"
        .byte   10,0
txt_8086:
        .ascii  "THIS PROGRAM NEEDS A V30"
        .byte   10,0
txt_menu:
        .byte   10
        .ascii  "KEY = TEST: C CISCO, N NO-NAME, M MEDION, S SANDISK, 0 NO CARD, RETURN OTHER"
        .byte   10
        .ascii  "R = RESTART (HARDWARE RESET), E = END. CHANGE CARDS ONLY NOW. BOTH DEVICES:"
        .byte   10
        .ascii  "   ST AS ER SC SN CL CH DH      ST AS ER SC SN CL CH DH"
        .byte   10,0
txt_gap:
        .asciz  "   "
txt_test:
        .asciz  "=== TEST "
txt_colon:
        .asciz  ": "
txt_head:
        .ascii  " ==="
        .byte   10
        .ascii  "                ST AS ER SC SN CL CH DH"
        .byte   10,0
txt_before:
        .asciz  "BEFORE RESET "
txt_after:
        .asciz  "AFTER RESET  "
txt_ident:
        .asciz  "  ID: "
txt_ready:
        .asciz  "  READY AFTER "
txt_busy:
        .asciz  "  BUSY FOR 10 S"
txt_ff:
        .asciz  "  ALWAYS FF"
txt_device:
        .asciz  "DEVICE "
txt_bus0:
        .asciz  ": BUS 00>"
txt_busff:
        .asciz  " FF>"
txt_regs:
        .asciz  ", REGISTER ERRORS OF 1024: SLOW "
txt_fast:
        .asciz  ", FAST "
txt_wrote:
        .asciz  "  FIRST ERROR: WROTE "
txt_read:
        .asciz  ", READ "
txt_idslow:
        .asciz  "  IDENTIFY: SLOW "
txt_ok:
        .asciz  "OK"
txt_blind:
        .asciz  ", BLIND "
txt_nodata:
        .asciz  "NO DATA"
txt_restart:
        .byte   10
        .ascii  "RESTART"
        .byte   10,0
txt_after2:
        .asciz  " AFTER "
txt_wrong:
        .asciz  " WRONG OF 5120"
txt_blanks:
        .asciz  "  "
txt_fw:
        .asciz  ", FW "
txt_comma:
        .asciz  ", "
txt_mib:
        .asciz  " MIB"
txt_sector:
        .asciz  "  SECTOR 0: LBA SLOW "
txt_chs:
        .asciz  ", CHS SLOW "
txt_diag:
        .asciz  "DIAGNOSTIC (ER 01 = GOOD): 0: "
txt_diag1:
        .asciz  ", 1: "
txt_st:
        .asciz  "ST "
txt_er:
        .asciz  " ER "
txt_ms:
        .asciz  " MS"
txt_res0:
        .asciz  ">>> 0: "
txt_res1:
        .byte   10
        .asciz  ">>> 1: "

res_ff:
        .asciz  "NO ANSWER, THE STATUS IS ALWAYS FF"
res_float:
        .asciz  "NO ANSWER, THE DATA LINES ARE OPEN"
res_busy:
        .asciz  "STAYS BUSY AFTER THE RESET"
res_ignored:
        .asciz  "ANSWERS READS, IGNORES WRITES: NOT IN IDE MODE?"
res_regslow:
        .asciz  "REGISTER ERRORS ALSO WITH THE SLOW CLOCK: TWO DEVICES ANSWER?"
res_none:
        .asciz  "NO CARD, OR IT DOES NOT ANSWER"
res_noid:
        .asciz  "STATUS 00: REGISTERS WORK, BUT NO DATA AFTER IDENTIFY"
res_hangs:
        .asciz  "ALL REGISTERS 80 (BUSY): THE CARD IS IN RESET OR HANGS"
res_hidden:
        .asciz  "CARD WORKS, BUT DEVICE 0 COVERS ITS STATUS: NOT SEEN AT RESET"
res_error:
        .asciz  "PRESENT, BUT IDENTIFY ENDS WITH AN ERROR"
res_nodata:
        .asciz  "PRESENT, BUT NO DATA AFTER IDENTIFY"
res_regfast:
        .asciz  "WORKS WITH THE SLOW CLOCK, REGISTER ERRORS AT 15 MHZ"
res_idfast:
        .asciz  "WORKS WITH THE SLOW CLOCK, IDENTIFY FAILS AT 15 MHZ"
res_same:
        .asciz  "THE SAME DEVICE AS DEVICE 0"
res_nolba:
        .asciz  "WORKS, BUT DOES NOT KNOW LBA"
res_sector:
        .asciz  "IDENTIFY WORKS, SECTOR 0 WITH LBA DOES NOT"
res_secfast:
        .asciz  "WORKS WITH THE SLOW CLOCK, READING FAILS AT 15 MHZ"
res_ok:
        .asciz  "WORKS"

name_cisco:
        .asciz  "CISCO"
name_noname:
        .asciz  "NO-NAME (MEMORYPARTNER)"
name_medion:
        .asciz  "MEDION"
name_sandisk:
        .asciz  "SANDISK"
name_none:
        .asciz  "NO CARD"
name_other:
        .asciz  "OTHER CARD"

wrd0:   .asciz  ", W0="
wrd49:  .asciz  " W49="
wrd53:  .asciz  " W53="

; ---------------------------------------------------------------------------------------------------------------------
; Data
; ---------------------------------------------------------------------------------------------------------------------
        .even
cards:                              ; key, name of the card
        .word   0x43,name_cisco
        .word   0x4e,name_noname
        .word   0x4d,name_medion
        .word   0x53,name_sandisk
        .word   0x30,name_none
        .word   0x0d,name_other
        .word   0
words:                              ; text, address of the word
        .word   wrd0,idbuf
        .word   wrd49,idbuf+98      ; capabilities: 0200 = LBA
        .word   wrd53,idbuf+106
        .word   0

clk:    .word   0                   ; clock for the next test: 0 slow, 2 fast
testno: .word   0
isfast: .byte   1                   ; 1: the fast clock may be on
device: .byte   DEV0                ; value for the device/head register
col:    .byte   0                   ; column on the screen
width:  .byte   0
digits: .byte   0
        .blkb   12                  ; digits of a number
numend:
progend:

; ---------------------------------------------------------------------------------------------------------------------
; Variables without a value at the start, behind the end of the file
; ---------------------------------------------------------------------------------------------------------------------
vars        =   (progend+15)/16*16
oldss       =   vars
oldsp       =   vars+2
oldfl       =   vars+4
oldmask     =   vars+6
since       =   vars+8              ; 2 words
lasttime    =   vars+12
limit       =   vars+14
regs        =   vars+16             ; registers of both devices, 8 bytes each
shown       =   vars+32
bad         =   vars+48             ; register test: first error
badslow     =   vars+50
eslow       =   vars+52             ; number of errors
efast       =   vars+54
wrong       =   vars+56
sum         =   vars+58
lbasum      =   vars+60
fastsum     =   vars+62
result      =   vars+64             ; text
result0     =   vars+66
ready       =   vars+68
ready0      =   vars+69
bus0        =   vars+70
busff       =   vars+71
cmdst       =   vars+72             ; status and error after a command
cmder       =   vars+73
idst        =   vars+74
idok        =   vars+75
idfast      =   vars+76
lba         =   vars+77
secok       =   vars+78
lbaok       =   vars+79
fastok      =   vars+80
blind       =   vars+81             ; 1: do not look at the status
keep0       =   vars+82             ; sector count register after 00 and FF were written to another one
keepff      =   vars+83
idbuf       =   vars+96             ; identification of the device under test
idbuf2      =   idbuf+512
idsave      =   idbuf+1024          ; identification of device 0
