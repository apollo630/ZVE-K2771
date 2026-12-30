; Description:
; - This is a kernel boot loader for MUTOS 1700 on the Robotron A7100
;   office computer from the former GDR. MUTOS 1700 is a V7 Unix clone
;   which uses a block size of 1024 bytes. The boot loader loads
;   a kernel from a V7 file system on IDE device into memory and
;   starts the same. It requires the presence of the 'V30IDE' hardware
;   extension.
; - The boot loader has a size of 2 KiB and is loaded from floppy disk.
;   This diskette does not have to contain any data other than
;   the boot loader itself (especially no file system).
; - The name of the kernel to be loaded can be specified as a parameter
;   for the ROM monitor command 'boot'. If this is not done, 'mutos'
;   is used as the default kernel name.
; - The boot loader supports loading the kernel from the first MBR partition
;   or directly from the file system if no MBR exists. IDE unit 0 is tried
;   first, followed by IDE unit 1.
;
; Motivation:
; - The A7100 is equipped with an 5 MHz 8086 CPU and up to 4 floppy disk
;   drives. The 'V30IDE' hardware expands it by a 15 MHz NEC V30 CPU and a
;   simple IDE adapter.
; - In order to use the 'V30IDE' hardware, an IDE driver has been added to
;   MUTOS 1700.
; - Without the IDE boot loader, the customized kernel must be loaded from
;   floppy disk, which takes quite a long time. In addition, the kernel must
;   also be copied to floppy disk when recompiling, and both kernels must be
;   kept in-sync.
;
; Limitations:
; - boot syntax with specification of floppy drive number Fx (x=0..3)
;   like 'B:Fx:MYKERNEL' is not supported, in that case 'mutos' is loaded
; - supports only Unix V7 file system with a block size of 1024 bytes
; - double and triple indirect i-node blocks are not supported
; - kernel must reside in the root directory, subdirectories are not supported
; - the code uses undocumented ROM function calls to read the boot block
;   as well as to print characters to the console. The entry points of these
;   ROM functions are hardcoded and might only work with ACT v1.1 (ACT stands
;   for 'A7100 Confidence Test' and is a comprehensive POR hardware self test)
; - plausibility and error checks are only carried out to a limited extent
;
; Cross-assemble instructions:
; - assembler used: 'as86' (assembler for 8086..80386 processors)
; - Ubuntu package: 'bin86' (16-bit x86 assembler and loader)
; - usage: 'as86 -w- -0 -b v30ideboot.bin v30ideboot.asm'
; - assemble warning for 'insw' can be ignored since we expect a NEC V30
;
; -----------------------------------------------------------------------------
; Memory layout
;
; The ACT ROM code loads the floppy boot block into the highest 6 KiB of
; available memory; e.g. for 768 KiB memory, the first sector is loaded
; to be80:0000, @762 KiB.
; Available max. space for boot block and data: 6 KiB
; from base:0000 to base:17ff
;
; Offset from base:
; -----------------
; 0000..07ff: 2 KiB boot block (including space for variables)
; 0800..0bff: 1 KiB buffer memory for loading one 1024-byte block from harddisk
; 0c00..1027: 1064 byte for storing 266 (=MAXBLKS) 4-byte i-node block numbers
; -----------------------------------------------------------------------------

; interrupt vector 3, pointing to ROM code, used for soft-irq ("break")
INT3VEC     =   0xc                 ; address of 3rd interrupt vector

; destination memory segments and offsets for the kernel text and data segments
SEG_TEXT    =   0x0d00              ; load text segment to 0xd000
OFF_TEXT    =   0
SKP_TEXT    =   0
SEG_DATA    =   0                   ; load data segment to 0, but skip first
OFF_DATA    =   0
SKP_DATA    =   0x1006              ; 4102 bytes due to IRQ vectors & ACT data

; definitions for reading the floppy disk boot block into memory
BBSIZE      =   2048                ; size of boot block in bytes
BBSECTSZ    =   128                 ; boot block sector size in bytes
RDSECTSG    =   0xfd0d              ; segment address of 'read sector' function
RDSECTOF    =   0x0381              ; offset of 'read sector' function (in ROM)

; address of 'putchar' function in ROM code
PUTCSG      =   0xfffb              ; segment address of 'putchar' function
PUTCOF      =   0x0020              ; offset of 'putchar' function (in ROM)

; memory offset of monitor command string, segment address is 0
MEMCMDOF    =   0x04f4

; file system definitions
HDRSIZE     =   16                  ; size of file header in bytes
BLKSIZE     =   1024                ; file system block size used for MUTOS1700
INODESZ     =   64                  ; size of an i-node in bytes
IPB         =   (BLKSIZE/INODESZ)   ; number of i-nodes per block
SPB         =   (BLKSIZE/512)       ; number of sectors per block
MAXBLKS     =   (10+BLKSIZE/4)      ; max. size w/ direct & single ind. blocks
DIRENTSZ    =   16                  ; size of a directory entry in bytes
NUMDIRENT   =   (BLKSIZE/DIRENTSZ)  ; number of directory entries per block
DISKBLK     =   0x0800              ; memory offset of disk block
FILBLKS     =   0x0c00              ; memory offset of i-node block number list

; IDE registers
DATA        =   0xe010              ; data register
ERROR       =   0xe012              ; error register
FR          =   0xe012              ; feature register
SCNT        =   0xe014              ; sector count register
SNUM        =   0xe016              ; sector number register
CLOW        =   0xe018              ; cylinder low register
CHIGH       =   0xe01a              ; cylinder high register
DHEAD       =   0xe01c              ; device head register
STAT        =   0xe01e              ; primary status register (read)
CMD         =   0xe01e              ; command register (write)

ASTAT       =   0xe02c              ; alternate status register (read)
DCTL        =   0xe02c              ; device control register (write)

; IDE status flags
BSY         =   0x80                ; busy
DF          =   0x20                ; device fault
DRQ         =   0x08                ; data request
ERR         =   0x01                ; error

; used IDE commands
RD_SECT     =   0x20                ; read sector(s)

; IDE misc bits & stuff
LBA         =   0x40                ; LBA mode
RSTON       =   0x4                 ; device control: set SRST
RSTOFF      =   0x2                 ; device control: clear SRST
IRQOFF      =   0x2                 ; device control: set nIEN
TIMEOUT     =   65535               ; timeout for waiting on port

; MBR definitions
PTMAGIC     =   0xaa55              ; last two (magic) bytes of an MBR
PTOFF       =   0x1be               ; partition table offset in MBR

; -----------------------------------------------------------------------------
;
org 0
start:
        j       main                ; jump to main function

; -----------------------------------------------------------------------------
; Read remaing floppy disk boot block into memory
;
; Parameters:   none
; Returns:      nothing
; -----------------------------------------------------------------------------
;
; Notes:
; - THIS FUNCTION MUST RESIDE INSIDE THE FIRST 128 BYTES OF THE BOOT BLOCK!
; - Boot block: side 0, track 0, 16x128 bytes, fm encoding, size: 2 KiB
; - The ROMs 'boot' command  only reads the very first sector and executes it,
;   so we need to read the remaining 15 sectors ourselves
; - Destination memory address = highest 6 KiB of available memory
;   e.g. for 768 KiB memory, the first sector is loaded to be80:0000 @762 KiB
; - The calling address and stack parameters of the ROMs 'read sector' routine
;   are undocumented and stemming from an analysis of the MUTOS 1700 'ROOT1_G'
;   floppy disk boot block. They are most likely only valid for ACT v1.1
;
rdFloppyBootBlk:
        mov     cx, #1              ; desired sector number
        mov     bx, #BBSECTSZ       ; destination memory offset

.sectLoopFloppy:
        push    cx                  ; save sector number
        push    bx                  ; and memory offset
        mov     bp, sp              ; save current stack pointer

        xor     ax, ax              ; cylinder 0
        push    ax
        push    cx                  ; head 0, sector number
        push    cs                  ; destination memory base
        push    bx                  ; destination memory offset
        call    #RDSECTSG:#RDSECTOF ; ROM 'read sector' routine

        mov     sp, bp              ; restore stack pointer
        pop     bx                  ; restore memory offset
        pop     cx                  ; and sector number

        add     bx, #BBSECTSZ       ; increase destination memory offset
        cmp     bx, #BBSIZE         ; done?
        je      .rdFloppyDone

        inc     cx                  ; next sector
        j       .sectLoopFloppy     ; read next sector

.rdFloppyDone:
        ret

; -----------------------------------------------------------------------------
; "main" routine
; -----------------------------------------------------------------------------
;
main:
        call    rdFloppyBootBlk     ; read remainder of boot block from floppy

; make sure that code above fits into the first 128 bytes of the boot block
.endRdFloppyBootBlk:
IF .endRdFloppyBootBlk > BBSECTSZ
FAIL
ENDIF

        lea     ax, msgIntro
        push    ax
        call    putString           ; print intro message

        call    isNEC               ; check for V30 CPU (needed for insw)
        cmp     ax, #0
        jne     ret2Monitor         ; exit if not V30

        call    getKernelName       ; get name of the kernel to load
        call    IDEReset            ; perform a software reset of the IDE bus

        ; loop through both IDE units and try to boot kernel
        ; begin with unit 0, try unit 1 next
        mov     cx, #2              ; cx: number of IDE units
        xor     dl, dl              ; dl: IDE unit number (0 or 1)
.unitLoop:
        seg     cs                  ; use code segment for accessing 'unit'
        add     unit, dl            ; 'unit' is part of 'msgUnit' string
        lea     ax, msgUnit
        push    ax
        call    putString           ; print current IDE unit

        call    getPart0Base        ; determine base sector of first partition
        cmp     ax, #0
        jne     .nextUnit           ; next unit in case of error

        mov     ax, #2              ; i-node 2 = root-directory
        call    getInodeBlks        ; determine block numbers of root-directory
        cmp     ax, #0
        jne     .nextUnit           ; next unit in case of error

        call    lookupKernelInode   ; determine i-node number of the kernel
        cmp     ax, #0
        jne     .nextUnit           ; next unit in case of error

        mov     ax, bx              ; kernel i-node number
        call    getInodeBlks        ; determine kernel block numbers
        cmp     ax, #0
        jne     .nextUnit           ; next unit in case of error

        call    readKernel          ; read kernel into memory
        cmp     ax, #0
        jne     .nextUnit           ; next unit in case of error

        ; now we are ready to jump into the loaded kernel
        lea     ax, msgKrnStart
        push    ax
        call    putString           ; print info message
        push    cs
        pop     ds                  ; set ds = cs
        add     entryPnt, #OFF_TEXT ; add text offset to entry point
        mov     krnSegm, #SEG_TEXT  ; set kernel segment
        lea     bx, entryPnt
        jmpf    [bx]                ; (long) jump into kernel

.nextUnit:
        inc     dl                  ; increase unit number
        call    swtchIDEUnit        ; switch to next IDE unit
        loop    .unitLoop

        j       ret2Monitor         ; return to ACT monitor (in case of error)

; -----------------------------------------------------------------------------
; Return to ACT monitor by calling the ROMs soft-irq handler
;
; Parameters:   none
; -----------------------------------------------------------------------------
;
ret2Monitor:
        lea     ax, msgExit
        push    ax
        call    putString           ; print exit message

        xor     ax, ax
        mov     ds, ax              ; set data segment to 0 for pushing INT3VEC
        pushf
        ; ROM soft-irq handler will print the "break"-address as follows:
        ; "*Break* at segment:offset" - both can be pushed onto the stack
        push    cs                  ; push segment of break address
        lea     ax, ret2Monitor
        push    ax                  ; push offset of break address
        push    INT3VEC+2           ; segment of ROM sort-irq handler
        push    INT3VEC             ; offset of ROM  soft-irq handler
        reti                        ; jump to ROM handler and
                                    ; return to ACT monitor

; -----------------------------------------------------------------------------
; print one single character to console using a ROM routine
;
; Parameters:   al: ASCII code of character to print
; Returns:      nothing
; -----------------------------------------------------------------------------
;
putChar:
        push    ax                  ; al: ASCII code of character to print
        push    cs                  ; segment of return address
        lea     ax, .putCharExit
        push    ax                  ; offset of return address
        jmp     #PUTCSG:#PUTCOF     ; (long) jump to 'putchar' ROM function
.putCharExit:
        ret

; -----------------------------------------------------------------------------
; print string to console
;
; Parameters:   stack: ptr to zero terminated ASCII string
; Returns:      nothing
; Preserves:    ax, bx, cx, dx, bp, si, di, ds, es
; -----------------------------------------------------------------------------
;
putString:
        push    bp
        mov     bp, sp
        mov     bp, 4[bp]           ; fetch ptr to string from stack

        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    ds
        push    es

.putStrLoop:
        seg     cs
        mov     al, [bp]            ; get next character (from code segment)
        cmp     al, #0              ; end of string?
        je      .putStrExit         ; yes -> done
        call    putChar             ; print character
        inc     bp                  ; next character
        j       .putStrLoop
.putStrExit:
        pop     es
        pop     ds
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax

        pop     bp
        ret     2                   ; remove ptr to string from stack

; -----------------------------------------------------------------------------
; Check if CPU is a NEC V20 or V30
;
; Parameters:   none
; Returns:      ax = 0: CPU is a NEC V20 or V30
;               ax = 1: CPU is an Intel 8086 or 8088
; -----------------------------------------------------------------------------
;
; Notes:
; - Taken from: Processor Identification by Chris Dragan & Chili
; - NEC processors differ from Intel's with respect to the handling of the zero
;   flag during a MUL operation. While a NEC V20/V30 does not clear ZF after a
;   non-zero multiplication result, but only according to it, an Intel 8086/88
;   will always clear it
;
isNEC:
        xor     al, al              ; set zero flag
        mov     al, #0x40
        mul     al, al
        jz      .isV20_30           ; check if zero flag is set

        lea     ax, msg8086
        push    ax
        call    putString           ; print error message

        mov     ax, #1              ; CPU is an Intel 8086 or 8088
        j       .isNECExit

.isV20_30:
        lea     ax, msgV30
        push    ax
        call    putString           ; print info message

        xor     ax, ax              ; CPU is a NEC V20 or V30
.isNECExit:
        ret

; -----------------------------------------------------------------------------
; get kernel name from the monitor 'boot' command and convert it to lower case
;
; Parameters:   none
; Returns:      lower-case 'd_name[14]'-compatible string in 'krnName'
;               in case no name was provided, 'mutos' will be returned
; -----------------------------------------------------------------------------
;
; Notes:
; - command string is all upper-case (even when is was entered lower-case)
; - a filename is at most 14 characters in size, name is NOT zero terminated,
;   but unused characters must be zero
;
; Supported 'boot' command flavors:
;   a) "B" 0x0d
;   b) "B MYKERNEL" 0x0d
; Unsupported 'boot' command flavor:
;   c) "B:Fx:MYKERNEL" 0xd, x=0..3
;       In that case the default name 'mutos' will be returned
;
getKernelName:
        xor     ax, ax
        mov     ds, ax
        mov     ax, #MEMCMDOF
        mov     si, ax              ; ds:si = ptr to (source) command string

        mov     ax, cs
        mov     es, ax
        lea     ax, krnName
        mov     di, ax              ; es:di = ptr to (destination) krnName

        lodsb                       ; get first character of command sring
        cmp     al, #0x42           ; check for 'B' = 'boot' command
        jne     .nameDone           ; was auto-boot (CR) or not 'boot' command

        lodsb                       ; get 2nd character of command sring
        cmp     al, #0x0d           ; CR?
        je      .nameDone           ; yes -> case a)
        cmp     al, #0x20           ; exit if character is not 'space'
        jne     .nameDone           ; this includes unsupported case c)

        xor     ah, ah              ; ah: CR flag: 0 = CR not read, 1 = CR read
        mov     cx, #14             ; filename has 14 characters
        cld

.nameLoop:
        lodsb                       ; get next character
        cmp     al, #0x0d           ; CR?
        jne     .testA              ; no
        mov     ah, #1              ; yes -> set CR flag

.testA:
        cmp     al, #0x41           ; 'A'
        jb      .crFlag             ; al < 'A'
.testZ:
        cmp     al, #0x5a           ; 'Z'
        ja      .crFlag             ; al > 'Z'

        or      al, #0x20           ; otherwise: convert to lower case

.crFlag:
        cmp     ah, #1              ; CR flag set?
        jne     .storeByte
        xor     al, al              ; yes -> store null byte

.storeByte:
        stosb                       ; store character in krnName
        loop    .nameLoop

.nameDone:
        lea     ax, msgKrnName      ; print name of kernel to load
        push    ax
        call    putString
        lea     ax, krnName
        push    ax
        call    putString
        lea     ax, msgCRLF
        push    ax
        call    putString
        ret

; -----------------------------------------------------------------------------
; There are some "magic" bytes required beginning at bootblock offset 0x180.
; These are evaluated by the ROM boot code to decide how to read subsequent
; sectors from floppy disk.
;
endText1:
; ensure that previous text does not overlap with boot block magic
IF endText1 > bbMagic
FAIL
ENDIF

ORG 0x180
bbMagic:
; 10 bytes for the name of the bootblock
        .ascii  "v30ideboot"
; offset 0x18a: if Bit 0 == 1 then word at offset 0x19c acts as byte count for
; reading subsequent blocks. Bits 2 and 3 have a special meaning too (which I
; do not understand yet)
        .byte   1
; add 17 filler bytes
        .blkb   17
; offset 0x19c: byte count for subsequent floppy read-sector function calls
        .word   BBSECTSZ
; two more filler bytes for a total of 32 bytes
        .blkb   2
; -----------------------------------------------------------------------------

startText2:
; -----------------------------------------------------------------------------
; Retrieve a list of blocks for a given i-node number
; within the first partition (or whole disk in case of no MBR) of an IDE device
; - sets variables 'fileSize' (4 bytes) and 'numBlks' (2 bytes)
; - block list is saved to offset #FILBLKS in cs
;
; Parameters:   ax: i-node number
;               dl: IDE unit: 0 = unit 0, 1 = unit 1
; Returns:      ax =  0: ok
;               ax != 0: error
; Preserves:    cx, dx
; -----------------------------------------------------------------------------
;
getInodeBlks:
        push    cx
        push    dx

        ; determine the block number in which the given i-node can be found
        ; blk = int((inode - 1) / IPB) + 2
        dec     ax                  ; ax: inode - 1 (16-Bit number)
        mov     bl, #IPB            ; bl: number of inodes per block
        div     bl                  ; al: quotient, ah: remainder
        mov     cl, ah              ; save remainder in cl
        inc     al
        inc     al
        cbw                         ; ax: i-node block number
        xor     bx, bx              ; bx: high word of block number
        call    hdReadBlk
        cmp     ax, #0
        bne     .getInodeBlksDone   ; error
        
        ; determine i-node offset within block
        ; offs = mod((inode - 1) / IPB) * INODESZ
        mov     al, cl              ; al: remainder = mod((inode - 1) / IPB)
        mov     bl, #INODESZ
        mul     bl                  ; ax: i-node offset within block

        ; get file size (4 bytes) from i-node
        add     ax, #DISKBLK+8
        push    ax                  ; save ptr within i-node
        mov     bx, ax              ; bx: ptr to file-size in i-node
        mov     dx, [bx]            ; dx: high word of file size
        mov     ax, 2[bx]           ; ax: low word of file size
        lea     bx, fileSize
        mov     [bx], dx            ; save high word of file size
        mov     2[bx], ax           ; save low word of file size

        ; convert file size into number of blocks
        ; numBlks = fileSize / BLKSIZE
        ; if mod(fileSize / BLKSIZE) !=0 then numBlks++
        mov     bx, #BLKSIZE        ; bx: divisor
        div     bx                  ; divident: ax/dx = file size
        cmp     dx, #0              ; dx: remainder, test if zero
        je      .saveNumBlks
        inc     ax                  ; ax: quotient, add one if remainder != 0
.saveNumBlks:
        cmp     ax, #MAXBLKS        ; file size too big? (ax > #MAXBLKS?)
        ja      .getInodeBlksDone   ; yes -> error (ax !=0)
        lea     bx, numBlks
        mov     [bx], ax            ; save number of blocks

        ; retrieve the first 10 (direct) block numbers:
        ; those are only 3-byte values that need to be extended to 4 bytes
        ; Byte 1: LSB of high word
        ; Byte 2: LSB of low word
        ; Byte 3: MSB of low word
        xor     bx, bx              ; bx: number of indirect block numbers
        cmp     ax, #10             ; do we have more than 10 blocks in total?
        jle     .copyDirectBlks     ; no
        ; we have more than 10 blocks
        sub     ax, #10             ; save number of indirect blocks left
        mov     bx, ax              ; to copy (after the direct ones) in bx
        mov     ax, #10
.copyDirectBlks:
        mov     cx, ax              ; cx: counter for number of direct blocks
        pop     si                  ; retrieve ptr within i-node
        add     si, #4              ; si: ptr to first direct block number
        mov     di, #FILBLKS        ; di: dest. ptr to store block numbers
        cld
        mov     ax, cs
        mov     ds, ax              ; ds = cs
        mov     es, ax              ; es = cs
.directBlkLoop:
        movsb                       ; copy LSB of high word
        mov     [di], #0            ; set MSB of high word to zero
        inc     di
        movsw                       ; copy low word
        loop    .directBlkLoop

        ; now retrieve single indirect block numbers
        cmp     bx, #0              ; do we have indirect block numbers?
        jne     .copyIndBlocks      ; yes
        xor     ax, ax
        j       .getInodeBlksDone   ; otherwise we are done (rc = 0)
.copyIndBlocks:
        mov     cx, bx              ; number of indirect blocks
        ; read single indirect block containing more block numbers
        mov     al, [si]            ; LSB of high word
        cbw                         ; set MSB of high word to zero
        mov     bx, ax              ; bx: high word of block number
        inc     si
        mov     ax, [si]            ; ax: low word of block number
        mov     bp, sp              ; get unit number from top of stack
        mov     dx, [bp]            ; dl: unit number
        call    hdReadBlk
        cmp     ax, #0              ; check hdReadBlk() return code
        jne     .getInodeBlksDone   ; error
        mov     si, #DISKBLK
        shl     cx, #1              ; double number of indirect blocks since
        rep                         ; we copy 2 words for each block number
        movsw                       ; copy indirect block numbers

.getInodeBlksDone:
        cmp     ax, #0
        je      .getInodeBlksExit
        lea     bx, msgInodeBlkErr
        push    bx
        call    putString           ; print message in case of error

.getInodeBlksExit:
        pop     dx
        pop     cx
        ret

; -----------------------------------------------------------------------------
; Lookup kernel i-node number from root-directory
;
; Prerequisits: 1. size of root-directory set in 'numBlks'
;               2. root-dir block list available at offset #FILBLKS in cs
;               3. name of kernel to load in 'krnName' (14 characters in size)
; Parameters:   dl: IDE unit: 0 = unit 0, 1 = unit 1
; Returns:      ax = 0: ok
;               ax = 1: error
;               bx: kernel i-node number
; Preserves:    cx, dx
; -----------------------------------------------------------------------------
;
lookupKernelInode:
        push    cx
        push    dx

        cld
        push    cs
        pop     ds                  ; ds = cs

        mov     si, #FILBLKS        ; si: ptr to root-dir block list
        mov     cx, numBlks         ; cx: number of root-dir blocks
.rootDirBlkLoop:
        lodsw                       ; get high word of block number
        mov     bx, ax
        lodsw                       ; get low word of block number
        call    hdReadBlk           ; load next root-dir block
        cmp     ax, #0              ; check hdReadBlk() return code
        jne     .krnInodeDone       ; error

        ; lookup kernel name in current root-dir block
        ; each entry has 16 bytes:
        ; - first 2 bytes are the i-node number
        ; - remaining 14 bytes are used for the file name
        push    cx                  ; save root-dir block counter
        push    dx                  ; save IDE unit
        push    si                  ; save root-dir block list ptr

        mov     si, #DISKBLK        ; si: ptr to root-directory
        mov     cx, #NUMDIRENT      ; cx: number of directory entries per block
.rootDirEntryLoop:
        lodsw
        mov     bx, ax              ; bx: i-node number
        push    cx                  ; save directory entry counter
                                    ; assumption: name match
        xor     ah, ah              ; ah flag register: 0 = match, 1 = mismatch
        lea     di, krnName         ; di: ptr to desired file name
        mov     cx, #14             ; 14 bytes per file name
.rootEntryNameLoop:
        lodsb                       ; load next character into al
        cmp     al, [di]            ; match?
        je     .charMatch           ; yes
        mov     ah, #1              ; flag: mismatch!
.charMatch:
        inc     di
        xor     al, al              ; clear al (low part of rc = 0)
        loop    .rootEntryNameLoop  ; next character

.nextRootEntry:
        pop     cx                  ; restore directory entry counter
        cmp     ah, #0              ; did we have a matching name?
        je      .exitDirEntryLoop   ; yes
        loop    .rootDirEntryLoop   ; try next directory entry otherwise

.exitDirEntryLoop:
        pop     si                  ; restore root-dir block list ptr
        pop     dx                  ; restore IDE unit
        pop     cx                  ; restore root-dir block counter
        cmp     ah, #0              ; did we have a matching name?
        je      .chkInodeZero       ; yes -> make sure i-node is not zero
        loop    .rootDirBlkLoop     ; next root-dir block

        mov     ax, #1              ; rc = 1 (name not found)
        j       .krnInodeDone

.chkInodeZero:
        cmp     bx, #0              ; is kernel i-node zero?
        jne     .krnInodeDone       ; no -> good
        mov     ax, #1              ; otherwise: rc = 1 (name not found)

.krnInodeDone:
        cmp     ax, #0
        je      .infoKrnFound
        lea     cx, msgKrnNotFound
        push    cx
        call    putString           ; print kernel not found message
        j       .krnInodeExit

.infoKrnFound:
        lea     cx, msgKrnFound
        push    cx
        call    putString           ; print kernel found message

.krnInodeExit:
        pop     dx
        pop     cx
        ret

; -----------------------------------------------------------------------------
; Read kernel into memory
; - text segment is read to SEG_TEXT:OFF_TEXT
; - (initialized) data segment is read to SEG_DATA:OFF_DATA
; - first SKP_TEXT/SKP_DATA segment bytes are skipped
;
; Prerequisits: 1. size of kernel set in numBlks and fileSize
;               2. kernel block list available at offset #FILBLKS in cs
; Parameters:   dl: IDE unit: 0 = unit 0, 1 = unit 1
; Returns:      ax = 0: ok
;               ax = 1: error
; Preserves:    cx, dx
; -----------------------------------------------------------------------------
;
readKernel:
        push    cx
        push    dx

        lea     ax, msgKrnLoad
        push    ax
        call    putString           ; print info message

        ; initialize destination memory segments
        ; start with kernel text segment
        ; used by .copyMemoryBlk()
        mov     currSegm, #SEG_TEXT
        mov     currOffs, #OFF_TEXT
        mov     currSkip, #SKP_TEXT

        cld
        push    cs
        pop     ds                  ; ds = cs
        mov     si, #FILBLKS        ; si: ptr to kernel block list
        mov     cx, numBlks         ; cx: number of blocks to read

.rdBlkLoop:
        ; read next block
        lodsw                       ; get high word of next block number
        mov     bx, ax
        lodsw                       ; get low word of next block number
        call    hdReadBlk           ; load next block
        cmp     ax, #0              ; check hdReadBlk() return code
        jne     .rdKrnDone          ; error

        ; process file header in case of first block
        cmp     cx, numBlks         ; first block?
        jne     .memCopy            ; no
        mov     di, #DISKBLK
        mov     ax, 2[di]           ; kernel text size
        mov     textSize, ax
        mov     segmBytesLeft, ax   ; set bytes left to copy
                                    ; used by .copyMemoryBlk()
        mov     ax, 4[di]           ; kernel data size
        mov     dataSize, ax
        mov     ax, 10[di]          ; kernel entry point
        mov     entryPnt, ax
        mov     ax, #HDRSIZE        ; skip header for data copy

.memCopy:
        call    .copyMemoryBlk      ; ax: bytes to skip in current block

        loop    .rdBlkLoop
        xor     ax, ax              ; rc = 0

.rdKrnDone:
        cmp     ax, #0
        je      .infoKrnLoaded
        lea     bx, msgLoadErr
        push    bx
        call    putString           ; print load error message
        j       .rdKrnExit

.infoKrnLoaded:
        lea     bx, msgLoadDone
        push    bx
        call    putString           ; print success message

.rdKrnExit:
        pop     dx
        pop     cx
        ret

; -----------------------------------------------------------------------------
; Internal function of readKernel()
; Copies text/data segments from block buffer to destination memory
; Parameters:   ax: number of bytes to skip in current block
; -----------------------------------------------------------------------------
;
.copyMemoryBlk:
        push    cx                  ; save number of blocks to read
        push    dx                  ; save IDE unit
        push    si                  ; save ptr to kernel block list

        ; prepare data copy from block buffer to destination memory
        ; easy part
        ; set source offset and number of bytes to copy
        mov     si, #DISKBLK
        add     si, ax              ; si: source offset
        mov     cx, #BLKSIZE
        sub     cx, ax              ; cx: number of bytes to copy

        ; tricky part
        ; determine destination segment and offset
        ; data is directly following text and both need to be copied
        ; to different locations, so we need to catch end of text
        cmp     segmBytesLeft, cx   ; segmBytesLeft >= cx (bytes to copy)?
        jae     .chkBytesLeft       ; yes

        ; otherwise: segmBytesLeft < cx
        ; end of current segment is reached
        ; copy remaining bytes of current segment
        push    cx                  ; save number of bytes to copy
        mov     cx, segmBytesLeft   ; bytes left to copy in current segment
        mov     di, currOffs        ; set offset
        rep                         ; copy memory block (cx = byte count)
        movsb                       ; ds:si -> es:di
        ; setup data segment as the new current segment
        pop     cx                  ; restore number of bytes to copy
        sub     cx, segmBytesLeft   ; subtract number of bytes in prev. segm.
        mov     currSegm, #SEG_DATA
        mov     currOffs, #OFF_DATA
        mov     currSkip, #SKP_DATA
        mov     ax, dataSize
        mov     segmBytesLeft, ax   ; set segmBytesLeft to dataSize
        ; set dataSize to zero to prevent copying beyond end of data segment
        ; e.g. do NOT copy the symbol table
        mov     dataSize, #0

.chkBytesLeft:
        cmp     segmBytesLeft, #0   ; segmBytesLeft > 0?
        ja      .updBytesLeft       ; yes
        xor     cx, cx              ; set byte count to zero otherwise

.updBytesLeft:
        sub     segmBytesLeft, cx   ; decrement segment bytes left
                                    ; for the next iteration
        mov     es, currSegm        ; set destination segment
        mov     di, currOffs        ; and offset

        ; check whether we need to skip bytes in the current segment
        cmp     currSkip, #0        ; currSkip > 0?
        jna     .copyBytes          ; no -> let's just copy cx bytes

        ; We need to skip currSkip bytes at the beginning of current segment
        ; cx:       number of bytes to copy
        ; currSkip: number of bytes to skip
        cmp     currSkip, cx        ; currSkip < cx?
        jb      .skipFewBytes       ; yes -> only skip a few bytes

        ; Case 1: currSkip >= cx
        ; skip all cx bytes and copy nothing
        sub     currSkip, cx        ; decrement currSkip by cx
        add     di, cx              ; increment di by cx
        j       .updDestOffset

.skipFewBytes:
        ; Case 2: currSkip < cx
        ; skip currSkip bytes and copy cx-currSkip bytes
        sub     cx, currSkip        ; decrement cx by currSkip
        add     si, currSkip        ; increment si by currSkip
        add     di, currSkip        ; increment di by currSkip
        mov     currSkip, #0        ; no more bytes to skip

.copyBytes:
        ; no (more) bytes to skip - so we can copy cx bytes
        rep                         ; copy memory block (cx = byte count)
        movsb                       ; ds:si -> es:di

.updDestOffset:
        mov     currOffs, di        ; save updated destination offset

        pop     si                  ; restore ptr to kernel block list
        pop     dx                  ; restore IDE unit
        pop     cx                  ; restore number of blocks to read
        ret

; -----------------------------------------------------------------------------
; Test IDE device for an MBR and store the sector number of the first partition
; in part0Base, store 0 in case no MBR was detected
;
; Parameters:   dl: IDE unit: 0 = unit 0, 1 = unit 1
; Returns:      ax = 0: ok
;               ax = 1: error
; Preserves:    cx, dx
; -----------------------------------------------------------------------------
;
getPart0Base:
        push    cx
        push    dx

        mov     ax, #0              ; low word of sector number
        mov     bx, #0              ; high word of sector number
        call    hdReadSects
        cmp     ax, #0
        jne     .part0BaseErr

        push    cs
        pop     ds                  ; set ds = cs
        mov     si, #DISKBLK        ; offset of disk block
        lea     bx, part0Base
        xor     cx, cx              ; cx: low word of part0Base
        xor     dx, dx              ; dx: high word of part0Base
        cmp     510[si], #PTMAGIC   ; MBR?
        jne     .noMbr              ; no
        mov     cx, #PTOFF+8[si]    ; offset to first sector of first partition
        mov     dx, #PTOFF+10[si]

        lea     ax, msgMBR
        push    ax
        call    putString           ; print MBR detection info

.noMbr:
        mov     [bx], cx            ; save low word to part0Base
        mov     2[bx], dx           ; save high word to part0Base

        lea     ax, msgFound
        push    ax
        call    putString           ; print unit found info

        xor     ax, ax              ; return code: no error
        j       .part0BaseDone

.part0BaseErr:
        lea     ax, msgNotFound
        push    ax
        call    putString           ; print unit not found info
        mov     ax, #1              ; return code: error

.part0BaseDone:
        pop     dx
        pop     cx
        ret

; -----------------------------------------------------------------------------
; Read one 1024-byte block from the first partition (or from whole disk in
; case there is no MBR) of an IDE device into memory @ cs:#DISKBLK
;
; Parameters:   ax: low word of block number inside first partition
;               bx: high word of block number inside first partition
;               dl: IDE unit: 0 = unit 0, 1 = unit 1
; Returns:      ax = 0: ok
;               ax = 1: error
; Preserves:    bx, cx, dx, bp, si, di, ds, es
; -----------------------------------------------------------------------------
;
hdReadBlk:
        push    bx
        push    cx
        push    dx
        push    di
        push    ds
        push    es

        ; multiply block number by two to get sector number
        ; FIXME: this only works for a block size of 1024 bytes!
        ;        number of bits to shift left would be LOG2(SPB)
        shl     ax, #1              ; low word * 2, will set carry
        rcl     bx, #1              ; high word * 2, involve carry

        ; add sector number to 'part0Base' (base sector of first partition)
        add     ax, part0Base       ; add low word of sector to part0Base
        mov     cx, ax              ; cx: low word sum
        mov     ax, bx              ; get high word of sector
        adc     ax, part0Base+2     ; add high word of sector to part0Base
        mov     bx, ax              ; bx: high word of absolute sector number
        mov     ax, cx              ; ax: low word of absolute sector number
        call    hdReadSects

        pop     es
        pop     ds
        pop     di
        pop     dx
        pop     cx
        pop     bx
        ret

; -----------------------------------------------------------------------------
; Read two 512-byte sectors (one 1024-byte block)
; from IDE device into memory @ cs:#DISKBLK
;
; Parameters:   ax: low word of sector number
;               bx: high word of sector number
;               dl: IDE unit: 0 = unit 0, 1 = unit 1
; Returns:      ax = 0: ok
;               ax = 1: error
; -----------------------------------------------------------------------------
hdReadSects:
        push    dx
        push    ax
        mov     dx, #DCTL
        mov     al, #IRQOFF
        out     dx, al              ; stop device from sending interrupts
        mov     dx, #FR
        xor     al, al
        out     dx, al              ; clear feature register

        mov     dx, #SCNT
        mov     al, #SPB            ; number of sectors to read one block
        out     dx, al

        pop     ax                  ; pop low word of sector number
        mov     dx, #SNUM
        out     dx, al              ; sector number Bits 7..0
        mov     dx, #CLOW
        mov     al, ah
        out     dx, al              ; sector number Bits 15..8
        mov     dx, #CHIGH
        mov     al, bl
        out     dx, al              ; sector number Bits 23..16

        ; prepare drive/head register
        pop     ax                  ; al: pop IDE unit
        and     al, #1              ; clear all Bits except Bit 0
        mov     cl, #4
        shl     al, cl              ; shift unit Bit to Bit 4
        mov     dl, al              ;   and save it in dl
        mov     al, bh              ; al: sector number bits 27..24
        and     al, #0xf            ; clear upper 4 Bits
        or      al, #LBA            ; set LBA Bit
        or      al, dl              ; set unit Bit
        mov     dx, #DHEAD
        out     dx, al              ; LBA, unit, sector number bits 27..24

        mov     dx, #CMD
        mov     al, #RD_SECT
        out     dx, al              ; read sector(s) command

        push    cs
        pop     es
        mov     di, #DISKBLK        ; es:di = destination memory address
        mov     bl, #SPB            ; bl = sector count register (2 sectors)

        mov     dx, #STAT
        cld                         ; direction for insw: increment address
.sectLoopIDE:
        mov     cx, #TIMEOUT
.wReady:
        in      al, dx              ; read status
        test    al, #BSY            ; BSY cleared?
        jne     .wRetry             ; no -> try again
        test    al, #DRQ            ; DRQ set?
        jne     .dataReady          ; yes -> let's read data
        j       .ioErr              ; no -> error
.wRetry:
        nop
        nop
        loop    .wReady
        j       .ioErr              ; timeout error

.dataReady:
        mov     dx, #DATA
        mov     cx, #256            ; transfer count = 1 sector (256 words)
        rep                         ; read data to destination memory address
        insw                        ; THIS WARNING IS OK as we expect a NEC V30

        mov     dx, #STAT
        dec     bl
        test    bl, bl              ; sector count zero?
        jne     .sectLoopIDE        ; no -> next sector

        mov     bl, #DF             ; build error mask
        or      bl, #ERR            ; all bits have to be zero
        or      bl, #DRQ
        or      bl, #BSY
        in      al, dx              ; read final status
        test    al, bl              ; all test bits zero?
        jne     .ioErr              ; no -> error

        xor     ax, ax              ; return code: no error
        j       .ioDone

.ioErr:
        mov     ax, #1              ; return code: error
.ioDone:
        ret

; -----------------------------------------------------------------------------
; Perform a software reset of the IDE bus
;
; Parameters:   none
; Returns:      nothing
; -----------------------------------------------------------------------------
;
IDEReset:
        mov     dx, #DCTL           ; device control
        mov     al, #RSTON
        out     dx, al              ; set SRST
        call    delay
        mov     al, #RSTOFF
        out     dx, al              ; clear SRST
        call    delay
        ret

; -----------------------------------------------------------------------------
; Switch IDE unit
;
; Parameters:   dl: IDE unit: 0 = unit 0, 1 = unit 1
; Returns:      nothing
; Preserves:    everything
; -----------------------------------------------------------------------------
;
swtchIDEUnit:
        push    ax
        push    cx
        push    dx

        ; prepare drive/head register
        mov     al, dl
        and     al, #1              ; clear all Bits except Bit 0
        mov     cl, #4
        shl     al, cl              ; shift unit Bit to Bit 4
        mov     dx, #DHEAD
        out     dx, al              ; set new unit

        pop     dx
        pop     cx
        pop     ax

        call    delay               ; and wait a bit
        ret

; -----------------------------------------------------------------------------
; wait a few hundred nanoseconds
;
; Parameters:   none
; Returns:      nothing
; Preserves:    everything
; -----------------------------------------------------------------------------
;
delay:
        push    ax
        push    cx
        push    dx
        mov     cx, #6
        mov     dx, #STAT           ; status register
.delayLoop:
        in      al, dx
        loop    .delayLoop
        pop     dx
        pop     cx
        pop     ax
        ret

; -----------------------------------------------------------------------------
; initialized data and variables
; -----------------------------------------------------------------------------
;
; some text and error messages
msgIntro:
        .byte   27
        .ascii  "[1;4m"             ; high intensity, underlined
        .ascii  "                                        "
        .byte   0x0a, 0x0d
        .ascii  "V30 IDE boot loader for MUTOS 1700, v1.1"
        .byte   27
        .ascii  "[0m"               ; default
        .byte   0x0d, 0x0a, 0

msg8086:
        .ascii  "--> 8086 CPU detected, but NEC V30 CPU required!"
        .byte   0x0d, 0x0a, 0

msgV30:
        .ascii  "--> NEC V30 CPU detected"
        .byte   0x0d, 0x0a, 0

msgKrnName:
        .ascii  "--> Kernel to load: /"
        .byte   0

msgUnit:
        .ascii  "--> IDE unit "
unit:   .ascii  "0"                 ; add 1 for unit 1
        .ascii  ": "
        .byte   0

msgMBR: .ascii  "MBR "
        .byte   0

msgFound:
        .ascii  "found >>> "
        .byte   0

msgNotFound:
        .ascii  "not found!"
        .byte   0x0d, 0x0a, 0

msgInodeBlkErr:
        .ascii  "error fetching i-node block list!"
        .byte   0x0d, 0x0a, 0

msgKrnFound:
        .ascii  "kernel found >>> "
        .byte   0

msgKrnNotFound:
        .ascii  "kernel not found!"
        .byte   0x0d, 0x0a, 0

msgKrnLoad:
        .ascii  "loading kernel... "
        .byte   0

msgLoadDone:
        .ascii  "done"
        .byte   0x0d, 0x0a, 0

msgLoadErr:
        .ascii  "failed!"
        .byte   0x0d, 0x0a, 0

msgKrnStart:
        .ascii  "--> Starting kernel..."
        .byte   0x0d, 0x0a, 0

msgExit:
        .ascii  "--> Exit to monitor"
msgCRLF:
        .byte   0x0d, 0x0a, 0

; name of the kernel to boot, might be overwritten
; the filename is max. 14 characters long, name is NOT zero terminated,
; but unused characters must be zero
krnName:
        .ascii  "mutos"
        .blkb   9

; sector number of the first partition of the current IDE unit or
; zero if no MBR was found
part0Base:
        .long   0

; size of an i-node in bytes
fileSize:
        .long   0

; size of an i-node in blocks
numBlks:
        .word   0

; text size of the kernel
textSize:
        .word   0

; (initialized) data size of the kernel
dataSize:
        .word   0

; current destination memory segment and offset for kernel text/data copy
currSegm:
        .word   0
currOffs:
        .word   0

; number of bytes that may not be copied at the beginning of current segment
currSkip:
        .word   0

; number of bytes left to copy in current segment
segmBytesLeft:
        .word   0

; execution entry point of the kernel (offset in kernel text segment)
; and the corresponding text segment itself - used for an indirect
; intersegment jump to start execution of the loaded kernel
entryPnt:
        .word   0
krnSegm:
        .word   0

; make sure that code fits into a 2 KiB boot block
bootBlkEnd:
IF bootBlkEnd > BBSIZE
FAIL
ENDIF
