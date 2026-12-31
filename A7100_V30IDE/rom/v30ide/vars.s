;==============================================================================
; vars.s - ports of the modified card and additional variables
;
; A7100_V30IDE ROM. The ports of the original card and the variables of the monitor are in equ.s of the original ROM
; (original/roms/ROM_A7100/src).
;==============================================================================

;------------------------------------------------------------------------------
; Clock switch: bit 4 of port A of the PPI (SELCLK of the V30IDE board)
; 1 = slow, 3.6864 MHz; 0 = fast, 15 MHz. A resistor on the board keeps the level while port A is an input.
; Only with the V30IDE board. On the original card bit 4 is an open input: writing has no effect, reading gives any value,
; and port A as an output would drive against the status lines of the printer. So the ROM looks for the board first (board_find
; in clock.s) and never makes port A an output without it.
; Bit 5 of port A starts the soft reset, bit 5 of port C switches the computer off (SET-DC-OFF): never set them.
;------------------------------------------------------------------------------
PA_SLOW = 0x10

ABS_STAT = 0x0200               ; terminal card ABS or KGS: status. Writing clears INT and ERR
ABS_OBF = 0x01                  ; the card has sent a byte
ABS_IBF = 0x02                  ; the card has not taken the last byte yet
ABS_INT = 0x04
ABS_ERR = 0x80
ABS_DATA = 0x0202
KES_PORT = 0x0100               ; disk controller KES: 2 = reset on, 0 = reset off or clear the interrupt, 1 = start

;------------------------------------------------------------------------------
; IDE interface of the V30IDE board. Without the board every access takes 10 ms (bus time-out)
;------------------------------------------------------------------------------
IDE_DATA = 0xe010               ; 16 bits
IDE_ERROR = 0xe012
IDE_COUNT = 0xe014              ; number of sectors
IDE_SECTOR = 0xe016             ; sector number, bits 0-7
IDE_CYL_LOW = 0xe018            ; bits 8-15
IDE_CYL_HIGH = 0xe01a           ; bits 16-23
IDE_HEAD = 0xe01c               ; bits 24-27, bit 4: device, bit 6: LBA
IDE_STATUS = 0xe01e             ; read: status, write: command
IDE_CONTROL = 0xe02c            ; read: status without a side effect, write: bit 1 = no interrupt, bit 2 = reset
IDE_BSY = 0x80
IDE_DRDY = 0x40
IDE_DF = 0x20
IDE_DRQ = 0x08
IDE_ERR = 0x01

;------------------------------------------------------------------------------
; Variables in segment 0000. The operating manual reserves 00400-00FFF for monitor and ACT. The original ROM uses
; 00428-006EF, the KES driver 006F0-00944, the stacks 00945-00A4F. The rest is used here.
;------------------------------------------------------------------------------
time_last = 0x0a50              ; time.s: value of timer 1 at the last look
time_left = 0x0a52              ; time.s: remaining ticks, 32 bits
clk_ticks = 0x0a56              ; clock.s: duration of 120,000 CPU clocks in ticks of the timers 0, 1 and 2
clk_bad = 0x0a5c                ; bit n = 1: timer n does not run with the others
cpu_v30 = 0x0a5d                ; 1 = the CPU is a V30, 0 = 8086
clk_slow = 0x0a5e               ; measured slow clock, MHz * 100
clk_fast = 0x0a60               ; measured fast clock, MHz * 100
fast_bad = 0x0a62               ; errors of the check at 15 MHz: bit 0 clock, 1 EPROM, 2 RAM, 3 port chips
rom_slow = 0x0a64               ; sums of the four EPROMs with the slow clock: 262, 260, 261, 259
rom_fast = 0x0a6c               ; the same at 15 MHz, or of the last ROMCHECKSUM
log_ptr = 0x0a74                ; end of the text in log_buf
line_bad = 0x0a76               ; 1 = error in this line of the ACT
test_bad = 0x0a77               ; 1 = error in this test of the ACT
act_abort = 0x0a78              ; 1 = go to the monitor behind the PIC test (BREAK at the start)
keyb_pulse = 0x0a79             ; 1 = the test loop of the USART test was the reset pulse for the keyboard
ops_ports = 0x0a7a              ; bit n = 1: a card with the PER n (ports 00, 02, 40, 42)
pic_loop = 0x0a7b               ; 1 = the PIC test is repeated until a key is pressed
ram_seg = 0x0a7c                ; first RAM error: segment, offset, pattern written, value read; segment FFFF = none
ram_ofs = 0x0a7e
ram_wrote = 0x0a80
ram_read = 0x0a82
ram_banks = 0x0a84              ; bit n = 1: error in the bank n (128 KByte)
dev_ready = 0x0a85              ; bits 0 to 3: floppy drive ready, 4 and 5: IDE device ready
dev_boot = 0x0a86               ; bits 0 to 3: disk with a boot label
kes_part = 0x0a87               ; number of the next error code * 2
kes_codes = 0x0a88              ; error codes of the self test of the KES, 6 words
ide_state = 0x0a94              ; bit 0, 1: IDE device 0, 1 present
ide_unit = 0x0a95               ; IDE device of the running command, 0 or 1
boot_auto = 0x0a96              ; 1 = automatic start by the ACT
time_still = 0x0a97             ; time.s: number of looks at timer 1 without a change
boot_name = 0x0a98              ; name of the kernel, 14 characters in lower case, unused ones are 0
ops_per = 0x0aa6                ; parity test: number of the PER of the cards 1 to 3, FF = unknown

board = 0x0aa9                  ; what board_find has found:
BOARD_THERE = 0x01              ; the V30IDE board
BOARD_SWITCH = 0x02             ; its clock switch may be used: the CPU is a V30. An 8086 is too slow for 15 MHz
boot_param = 0x0aaa             ; far pointer to the parameter of the boot command

clk_short = 0x0aae              ; clock.s: number of shifts per instruction in the short run
clk_long = 0x0aaf               ; the same in the long run

clk_seen = 0x0ab0               ; ticks of the last measurement in which the timers disagreed, 3 words like clk_ticks
clk_again = 0x0ab6              ; number of repetitions of the last measurement
tmr_again = 0x0ab7              ; the same for the other tests with timer 0: interrupt, time-out

fast_ram = 0x0ab8               ; clock.s: copy of fast_code, which checks EPROMs and RAM at 15 MHz
log_buf = 0x0c70                ; text of the ACT until the terminal card is ready
log_end = 0x0f00
act_stack = 0x1000              ; top of the stack of the ACT, down to 0F00

; Boot loader for the IDE devices, at the place of clk_seen and fast_ram
ldr_base = 0x0ab0               ; first sector of the file system, 32 bits
ldr_inode = 0x0ab4              ; mode (type of the file), size (high word first) and block numbers from the i-node
ldr_size = 0x0ab6
ldr_addr = 0x0aba               ; 13 numbers with 3 bytes: 10 blocks of the file, 1 block with more numbers
ldr_blocks = 0x0ae2             ; number of blocks of the file
ldr_next = 0x0ae4               ; next block
ldr_left = 0x0ae6               ; bytes in the buffer that have not been used yet
ldr_indirect = 0x0ae8           ; 1 = the block with more numbers has been read
ldr_skip = 0x0ae9               ; 1 = do not copy
ldr_entry = 0x0aea              ; directory entry or header of the kernel, 16 bytes
ldr_start = 0x0afa              ; far pointer to the start of the kernel
