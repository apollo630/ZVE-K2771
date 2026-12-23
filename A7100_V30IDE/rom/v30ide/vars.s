;==============================================================================
; vars.s - ports of the modified card and additional variables
;
; A7100_V30IDE ROM. The ports of the original card and the variables of the monitor are in equ.s of the original ROM
; (original/roms/ROM_A7100/src).
;==============================================================================

;------------------------------------------------------------------------------
; Clock switch: bit 4 of port A of the PPI (SELCLK of the V30IDE board)
; 1 = slow, 3.6864 MHz; 0 = fast, 15 MHz. A resistor on the board keeps the level while port A is an input.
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
act_abort = 0x0a78              ; 1 = go to the monitor behind the PIC test (BREAK at the start, 8086)
keyb_pulse = 0x0a79             ; 1 = the test loop of the USART test was the reset pulse for the keyboard
ops_ports = 0x0a7a              ; bit n = 1: a card with the PER n (ports 00, 02, 40, 42)
pic_loop = 0x0a7b               ; 1 = the PIC test is repeated until DEL
ram_seg = 0x0a7c                ; first RAM error: segment, offset, pattern written, value read; segment FFFF = none
ram_ofs = 0x0a7e
ram_wrote = 0x0a80
ram_read = 0x0a82
ram_banks = 0x0a84              ; bit n = 1: error in the bank n (128 KByte)
dev_ready = 0x0a85              ; 1 = at least one device is ready
kes_codes = 0x0a86              ; error codes of the self test of the KES, 6 words
ide_state = 0x0a92              ; bit 0, 1: device 0, 1 ready; bit 7: interface present
ide_unit = 0x0a93               ; device of the running command, 0 or 1
boot_auto = 0x0a94              ; 1 = automatic start by the ACT
boot_dev = 0x0a95               ; number of the device in dev_table, FF = automatic choice
boot_name = 0x0a96              ; name of the file, 14 characters in lower case, unused ones are 0
ops_per = 0x0aa5                ; parity test: number of the PER of the cards 1 to 3, FF = unknown

fast_ram = 0x0ab0               ; clock.s: copy of fast_code, which checks EPROMs and RAM at 15 MHz
log_buf = 0x0c50                ; text of the ACT until the terminal card is ready
log_end = 0x0f00
act_stack = 0x1000              ; top of the stack of the ACT, down to 0F00
