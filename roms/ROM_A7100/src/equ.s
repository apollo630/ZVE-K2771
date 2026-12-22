;==============================================================================
; equ.s - constants and variables
;
; A7100 monitor/ACT ROM V1.1 (ZVE K2771.10)
;==============================================================================

ROMSEG = 0xf800                   ; code segment of monitor and ACT = start of the ROM
KESSEG = 0xfd0d                   ; code segment of the KES driver
KORG = 0x50d0                   ; offset of the KES driver: (KESSEG - ROMSEG) * 16

;------------------------------------------------------------------------------
; Ports. The devices are connected to the low data byte, so the addresses are even.
;------------------------------------------------------------------------------
OPS_PER0 = 0x00                 ; parity error registers (PER) of the OPS memory
OPS_PER1 = 0x02                 ; cards; the address is selected on the card
OPS_PER2 = 0x40
OPS_PER3 = 0x42
PIC_CMD = 0xc0                  ; 8259A interrupt controller
PIC_DATA = 0xc2
PPI_A = 0xc8                    ; 8255A parallel port
PPI_B = 0xca
PPI_C = 0xcc
PPI_CTL = 0xce
PIT_CNT0 = 0xd0                 ; 8253 timer: 0 = delays, interrupt IR2
PIT_CNT1 = 0xd2
PIT_CNT2 = 0xd4                 ; 2 = baud rate
PIT_CTL = 0xd6
USART_DATA = 0xd8               ; 8251A serial interface (keyboard or terminal)
USART_CTL = 0xda

;------------------------------------------------------------------------------
; Monitor and ACT variables, segment 0000 (DS = SS = 0)
;------------------------------------------------------------------------------
mon_flags = 0x0428              ; bit 0: host at the parallel port, 1: INT 1 patch set, 2: N with comma, 3: N
                                ; active, 4: G starts at a breakpoint, 5: G with memory watch, 7: output stopped
                                ; by Control-S
step_flags = 0x0429             ; options of N; bit 0: P, 1: O, 2: Q, 3: interrupt flag has to be restored
con_serial = 0x042a             ; FF = console on the serial port
user_vec_u = 0x042b             ; far pointer to the routine of command U
user_vec_v = 0x042f             ; far pointer to the routine of command V
user_vec_w = 0x0433             ; far pointer to the routine of command W
last_char = 0x0437              ; last character received, 8 bits
loop_level = 0x0438             ; nesting level of < >
loop_count = 0x0439             ; remaining passes, 3 words
loop_pos = 0x043f               ; position in the line, 3 words
expr_flags = 0x0445             ; bit 6: expression found, bit 7: segment given
ret_ip = 0x0446                 ; return address of save_regs
ret_cs = 0x0448
patch_word = 0x044a             ; original word at patch_ofs + 2
patch_ofs = 0x044c              ; address of the instruction for the INT 1 patch
patch_seg = 0x044e
step_repeat = 0x0450            ; number of steps for a further comma
rep_count = 0x0452              ; repeat factor of the command
bp_type = 0x0454                ; breakpoint table, 22 bytes per entry; 0: end, 1: breakpoint, 2: memory watch
bp_ofs = 0x0455
bp_seg = 0x0457
bp_len = 0x0459                 ; length of a watched area or the byte replaced by INT 3
bp_data = 0x045a                ; copy of the watched area (16 bytes); also search pattern of F
sav_ax = 0x04ad                 ; SAVE area with the registers of the user program
sav_bx = 0x04af
sav_cx = 0x04b1
sav_dx = 0x04b3
sav_sp = 0x04b5
sav_bp = 0x04b7
sav_si = 0x04b9
sav_di = 0x04bb
sav_cs = 0x04bd
sav_ds = 0x04bf
sav_ss = 0x04c1
sav_es = 0x04c3
sav_ip = 0x04c5
sav_fl = 0x04c7
sav_end = 0x04c9
boot_ofs = 0x04d0               ; start address of the loaded program
boot_seg = 0x04d2
boot_len = 0x04d4               ; length of the SCP system file in bytes
npx_flags = 0x04e0              ; 3 = coprocessor 8087 present
npx_size = 0x04e1               ; 10H, limit for the display of coprocessor data
line_ptr = 0x04f0               ; read position in the command line
line_save = 0x04f2              ; saved read position
line_buf = 0x04f4               ; command line
ask_buf = 0x05f3                ; second line buffer for questions inside a command
s_index = 0x0620                ; offset in s_show and s_enter
s_type = 0x0622                 ; index of the data type
d_comma = 0x0630                ; FF = D was entered with a comma
column = 0x0640                 ; cursor column
lp_lines = 0x0641               ; lines printed on the page
lp_echo = 0x0642                ; bit 0: output also to the printer (Control-P)
dasm_len = 0x0650               ; number of characters in dasm_buf
dasm_buf = 0x0651               ; disassembled line
dasm_flags = 0x0680             ; bit 0: prefix, 2: coprocessor instruction without WAIT, 3: behind a WAIT, 4:
                                ; segment register loaded
dasm_size = 0x0681              ; bits 0-1: number of the override segment, 2-4: operand size, 5: override, 6:
                                ; integer, 7: print "PTR"
boot_found = 0x0690             ; FF = device name found, but the drive is not ready
act_rom_sum = 0x06a0            ; check sum of the EPROMs, compared with the last word of the ROM
act_speed_ref = 0x06a2          ; time of the speed loop in the ZPS at segment 1000
act_speed = 0x06a4              ; time of the speed loop in the bank under test
act_timer_flag = 0x06a6         ; set by the interrupt of timer 0
act_zps_found = 0x06a7          ; FF = ZPS found
act_mem_cards = 0x06a8          ; bit 0: ZPS, bits 1-3: OPS 1 to 3
act_par_first = 0x06a9
act_per_ops1 = 0x06aa           ; port address of the parity error register (PER) of OPS 1, 3F = unknown
act_per_ops2 = 0x06ab           ; PER of OPS 2
act_per_ops3 = 0x06ac           ; PER of OPS 3
act_per_mask = 0x06ad           ; PER with a card: bit n = PER n (0-3), taken from bit 3 of the register
act_bits = 0x06ae               ; result bits of the running test
act_abs_bits = 0x06af           ; result bits of the ABS test
act_count0 = 0x06b0             ; value read from timer 0
act_count1 = 0x06b1             ; value read from timer 1
act_count2 = 0x06b2             ; value read from timer 2
act_keyb_bits = 0x06b3          ; result bits of the keyboard test
act_tmo_mem = 0x06b4            ; number of memory time-outs
act_tmo_io = 0x06b6             ; number of I/O time-outs
act_crc0_id = 0x06c0            ; number of the EPROM (A7), low bytes of F8000 ff.
act_crc0 = 0x06c2               ; its CRC
act_crc1_id = 0x06c4            ; EPROM A5, high bytes of F8000 ff.
act_crc1 = 0x06c6               ; its CRC
act_crc2_id = 0x06c8            ; EPROM A6, low bytes of FC000 ff.
act_crc2 = 0x06ca               ; its CRC
act_crc3_id = 0x06cc            ; EPROM A4, high bytes of FC000 ff.
act_crc3 = 0x06ce               ; its CRC
act_total = 0x06d4              ; FF = all tests GO until now
act_result = 0x06d5             ; result of the running test: FF = GO, 0 = NOGO
act_result_msg = 0x06d6         ; far address of the text GO or NOGO
act_out_on = 0x06da             ; FF = act_print prints messages
act_boot_ok = 0x06db            ; FF = automatic boot allowed
act_key = 0x06dc                ; key pressed during the PIC test: A, C, T, space, DEL; "?" = none
act_column = 0x06df             ; current output column
act_bad_banks = 0x06e0          ; bit = 1: gap or error in the 128 KByte bank
act_ram_end = 0x06e2            ; end of the RAM as segment address
act_int_flag = 0x06e8           ; FF = the expected interrupt occurred or the check was good
act_counter = 0x06e9            ; counter of interrupts; in the main sequence FF = PIC test in endless loop
mon_stack = 0x09d0              ; top of the stack of monitor and ACT

;------------------------------------------------------------------------------
; Variables of the KES driver, offsets in segment 006F (physical 006F0h ff.)
;------------------------------------------------------------------------------
kes_ccb = 0x0000                ; channel control block; + 1 = busy flag
kes_cib = 0x0010                ; controller invocation block
kes_op_status = 0x0011          ; operation status: bit 0 complete, bits 6-7 error
kes_sem_status = 0x0013         ; status semaphore: bit 0 = status posted
kes_iopb = 0x0020               ; I/O parameter block
kes_iopb_dev = 0x0028           ; device code
kes_iopb_unit = 0x002a          ; unit; bit 4 = removable
kes_iopb_func = 0x002b          ; function: 0 initialize, 1 status, 4 read, 0E buffer I/O, 0F diagnostic
kes_iopb_mod = 0x002c           ; modifier: bit 0 no interrupt, bit 1 no retries, others: selection of the
                                ; diagnostic
kes_iopb_cyl = 0x002e           ; cylinder
kes_iopb_head = 0x0030          ; head
kes_iopb_sect = 0x0031          ; sector
kes_iopb_buf = 0x0032           ; far address of the buffer
kes_iopb_count = 0x0036         ; number of bytes
kes_param = 0x003e              ; drive parameters (8 bytes)
kes_par_sect = 0x0042           ; sectors per track
kes_par_bytes = 0x0043          ; bytes per sector
kes_status_buf = 0x0046         ; status of the controller
kes_no_wait = 0x0052            ; FF = kes_command does not wait
kes_heads = 0x0053              ; number of heads of the open device
kes_sector = 0x0054             ; first sector of the device
kes_lab_flags = 0x01de          ; copy of the volume label: bit 0 valid, 1 MFM, 2 two sides, 3 mini (5.25 inch)
kes_lab_gran = 0x01f0           ; bytes per block of the device
kes_lab_wini = 0x0204           ; drive parameters of the Winchester disk
kes_lab_fixed = 0x0206          ; number of fixed heads
kes_lab_remov = 0x0207          ; number of removable heads
kes_lab_sect = 0x0208           ; sectors per track
kes_track0_state = 0x0254       ; 0 = parameters of track 0 are set, FF = those of the other tracks
