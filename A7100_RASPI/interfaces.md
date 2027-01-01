# Raspberry Pi card: ports, memory and interrupts (task A4)

Status (2027-01-01): **first complete version, approved by Jens on 2026-12-30.** Corrected on the same day in A2: a real time-out reads 00, not FF. Basis for B1 (emulator), C1 to C4 (FPGA) and G2 (settings). Implemented and tested as software on a PC since 2027-01-01: the [emulator](emulator/README.md) (B1). No hardware is built yet.
Marks: **[M]** measured or taken from the netlist, **[S]** simulated with [`emu.c`](../A7100_V30IDE/sim/README.md), **[D]** data sheet or manual, **[C]** conclusion, not tested.

- **real:** the FPGA makes a bus cycle to the real chip or card.
- **observed:** a real cycle, and the emulator evaluates or changes it.
- **emulated:** answered in software, no bus cycle.

The software decides per address, so a kind can be changed later without a change of the card.

## Ports

| Address | Device | Kind | What the emulator does |
|---|---|---|---|
| 0000, 0002, 0040, 0042 | parity error registers of the OPS cards | real; emulated for ROM V1.1 | real: no OPS card is fitted, the time-out answers as today. Emulated: 0F when read, a write clears the error; the parity NMI respects PC7 |
| 004A, 004B | KES of the A7150 | real | not fitted, time-out. MUTOS tries this address at every start [S] |
| 00C0, 00C2 | PIC | **observed** (was "real") | keeps a copy of ICW1–ICW4, mask and in-service bits, needed for [keys from the browser](#interrupts) |
| 00C8 | PPI port A | **observed** | see [port A](#ppi-port-a-stays-an-input). Read: PA4 = state of the clock switch, PA5 = 0, all other bits from the chip |
| 00CA | PPI port B | real | printer data |
| 00CC | PPI port C | **observed** | PC5 = `SET-DC-OFF` is held back until the images are closed, then written as the very last access. Until then PC5 is read as 1. PC6 (tone) and PC7 (NMI mask) go through |
| 00CE | PPI control word | **observed** | mode words are [changed](#ppi-port-a-stays-an-input); the command 0B (sets PC5) is treated like the write to 00CC |
| 00D0, 00D2, 00D4, 00D6 | PIT, counters 0–2, control word | real | – |
| 00D8, 00DA | USART of the keyboard: data; mode, command, status | **observed** | keys from the browser are inserted |
| 0100, 0101 | KES, wake-up port of channel 1 and 2 | **observed** | the time from 02 (reset on) to 00 (reset off) is stretched to at least 1 µs, which the KES of the machine takes [M]. All earlier writes of the CPU are in the memory before the cycle starts ([A3, rule 6](plan.md#result-of-a3-times-and-rules)). Reading gives a time-out, as on the original |
| 0102, 0103 | second KES | real | not fitted, time-out |
| 0200–02FF | KGS or ABS: status 0200, data 0202 | **observed** | text for the console in the browser |
| 0300–031F | ASP with V.24 and IFSS | real | nothing |
| 0320–033F | second ASP | real | not fitted, time-out |
| 0400–04FF | second KGS or ABS | real | not fitted, time-out |
| E000–EFFF | IDE controller | **emulated** | E010–E01E: command block, 16 bit data at E010. E02C: alternate status and device control. All other addresses: FF at once, writes without effect. Today the piggyback board answers in the whole range, too, so there is no time-out |
| E130–E13F | own functions | **emulated** | next table |
| all others, for example FFFF | nothing | real | time-out after about 10 ms, reads 00 (the open data lines of X1 are High and inverted), as today. Programs use it to find out what is fitted |

Checked with a list of all ports that ROM V2.6, ROM V1.1, SCP 1700 and MUTOS (start, login, some commands, with ASP) use in `emu.c` [S]: every address is covered by the table.

### Own functions

Even addresses, 8 bit.

| Address | Read | Write |
|---|---|---|
| E130 | identification, always A7 | – |
| E132 | identification, always 5A. Both values together show that the emulator is there | – |
| E134 | version of the interface, first 01 | – |
| E136 | time: next byte of 4, seconds since 1970 | any value: take over the time, start at the first byte |
| E138 | bit 0 CF card present, bit 1 update waiting, bit 2 voltage or temperature warning, others 0 | – |
| E13A–E13E | FF, reserved | without effect, reserved |

Order of the time: bits 23–16, 31–24, 7–0, 15–8. This is a `long` of MUTOS: the high word first, in each word the low byte first [C, from the times in its file system; tested in F5]. After the fourth byte the first one follows again.

### Rules for all port accesses

1. **A word at an even address is one bus cycle,** never two. SCP and MUTOS use word accesses at 8-bit ports [S]. The high byte of an output is lost; as input it is 00 from the system bus and FF from the local bus ([system](../original/docs/a7100-system.md#addresses-146)) [D]. The emulator only evaluates the low byte. Only the data register of the IDE controller really has 16 bits.
2. **A word at an odd address is split into two bytes,** as the CPU does it.
3. **Odd addresses 00C1–00DF are not passed on;** reading gives FF. The decoder of the ZVE does not look at A0, so the chip would be selected, but its data are on the other half of the bus [M, netlist]. No program uses them [S].
4. **Order:** port accesses are done strictly one after the other. The CPU goes on only when the cycle is finished, also after a write.

### Minimum distances

A fast CPU can access the chips faster than they allow. The FPGA keeps the distance, measured from the end of one command (`/IORC`, `/IOWC`) to the start of the next at the same chip.

| Chip | Data sheet | Rule |
|---|---|---|
| PIT 8253 | tRV: 1 µs after a read or a write [D] | **1 µs** |
| PPI 8255A | tRV: 850 ns [D] | **1 µs** |
| PIC 8259A | end of command to the next command: 500 ns [D] | **1 µs** |
| USART 8251A | between two writes 6 clocks after a reset, 8 in asynchronous operation; the status can be up to 28 clocks old [D]. One clock is 407 ns | **4 µs** after a write to the next write, **12 µs** after a data access to the next read of the status, otherwise 1 µs |
| KES, KGS, ASP | no value found | **1 µs** |

The second value of the USART prevents that a fast program sees "transmitter ready" from before its own write and overwrites the character.
Without the rule the time between two commands is only about 2 clocks = 400 ns at 4.9 MHz, because the FPGA has no instruction fetches between two cycles [C]. Tested in C3 (2027-01-01) with the [FPGA design](fpga/README.md#results): at least 1.22 µs at every chip, 4.5 µs and 12.2 µs at the USART [S].

### PPI port A stays an input

The present software switches port A to output (mode word 84 instead of 94) to change the clock (PA4) and for the soft reset (PA5). On the ZVE, PA0–PA3 and PA6, PA7 are inputs of the printer and the ZPS, so the chip then drives against them ([known weakness](../A7100_V30IDE/docs/zve-changes.md#soft-reset-no-5)). MUTOS does it for about 20 µs at every switch: 84 to 00CE, value to 00C8, 94 to 00CE [S].

With the card this is no longer necessary, because PA4 and PA5 have no wire any more:

- **The emulator sets bit 4 in every mode word (bit 7 = 1) before it goes to the real chip,** so the real port A never becomes an output. Everything else in the word stays. The chip still clears port C at every mode word, as programs expect.
- Writes to 00C8 stay in the emulator: PA4 = clock switch (0 = fast), PA5 = 1 = soft reset (the card pulls `/INIT`). As on the real chip a mode word sets the copy to 00, so 84 alone already means "fast". After 94 (input) the last clock stays, as with the latch on the piggyback board.
- Reading 00C8 while the program believes that port A is an output gives the last written value.

## Memory

| Range | Emulated CPU | KES over X1 |
|---|---|---|
| 00000 to the end of the RAM (setting, 992K = F7FFF) | RAM in the Raspberry Pi, no bus cycle | the card answers, [8 rules](plan.md#result-of-a3-times-and-rules) |
| end of the RAM to F7FFF | **emulated time-out:** 10 ms, reads 00 as the ZVE does, no bus cycle. The ACT accepts 6.7–15 ms | the card answers: reads FF, writes are lost, entry in the log |
| F8000–FFFFF | ROM: a file (default: V30IDE ROM V2.7) or a copy of the EPROMs (original V1.1), in the RAM of the Raspberry Pi. Writes have no effect and never reach the bus. The EPROMs are only read if they are selected, once after each reset, and for the [dummy fetch](plan.md#run-led-as-bright-as-today) | as above |

- **Every memory access at X1 comes from the KES,** because the emulated CPU never makes one. This keeps the FPGA simple: it does not need to know who is asking.
- **The card answers the KES at every address** (changed, before: no answer above the end of the RAM). The KES has no time limit of its own, so a wrong address in a program would otherwise block the bus until the next reset. The present SRAM card answers every address, too.
- **Memory card for a real CPU** (setting "CPU emulation off", step F2): here the CPU of the ZVE also uses X1, and programs look for the end of the RAM. So the card then does not answer above the end of the RAM.
- **SRAM card in the machine** (setting "memory for KES and CPU at X1 off"): all RAM accesses of the emulated CPU become real cycles, slow, only for tests.

## Interrupts

- **INTR and NMI are real.** The FPGA makes the two acknowledge cycles, and the vector comes from the PIC, or from the ASP as slave at IR3.
- **Keys from the browser** need an interrupt at IR6, BREAK one at IR1. Both inputs of the PIC are wired to the USART only, so the card cannot raise them. The emulator therefore inserts the interrupt itself:
  1. Only if the receiver is switched on, the mask bit is 0, no interrupt of the same or a higher priority is in service, and no real character waits.
  2. Vector = ICW2 + 6, for BREAK ICW2 + 1. Status 00DA shows "character received", 00D8 gives the key.
  3. While it is in service, IRR and ISR are read with the inserted bit. MUTOS reads the ISR [S].
  4. The EOI that belongs to it is not passed on, otherwise the PIC would end another interrupt.
  5. A program that only polls the status, such as the monitor, gets the key without an interrupt.
  6. While it is in service, the same and all lower levels are masked in the real PIC, otherwise the PIC would interrupt the handler. The program reads its own mask (added in B1).
  7. A real character that arrives before the program has fetched the key is given first (added in B1).
- This is software only, in B1. The test is a program with nested interrupts of timer and keyboard: [passed](emulator/README.md#tests) on 2027-01-01.

### Interrupt of the IDE devices (possible later)

Question of Jens, 2027-01-01. The present hardware has no interrupt line for the IDE devices, the driver of MUTOS waits in a loop and switches the interrupt of the device off with every read and write (nIEN = 1). On the Raspberry Pi the emulator can insert one, in the same way as for the keyboard.

- **Level:** IR4. It belongs to the printer, which the MUTOS kernel used here does not serve [S]. Only if nIEN = 0 and the level is not masked. The request ends when the status is read, as with a real device: the present driver identifies the devices at the start with nIEN = 0 and all levels masked, a request that stayed would come later [S].
- **Benefit** [S, with an assumed device that needs 0.42 ms per command]: the share of the busy time spent waiting for the device is 1 % at 15 MHz, 7 % at 100 MHz and 13 % at 200 MHz. A switch to another process takes 1.7, 0.4 and 0.2 ms, so at 15 MHz the interrupt would cost more than it saves.
- **Reads** do not need it: the image (125 MB) fits into the RAM of the Raspberry Pi, the answer is ready at once.
- **Writes** that must reach the CF card are the only case. With 5 ms for each of them [C] the workload of 7 s at 200 MHz would wait 2.2 s. The real times come from B5.
- **Driver:** it would poll for a short time and only then sleep until the interrupt. This is a change of MUTOS, after F5 ([what to observe](../A7100_V30IDE/docs/mutos-improvements.md#if-the-driver-gets-interrupts)).
- Copying the block by the emulator instead of by the CPU ("DMA") saves less than 1 % and is not worthwhile.

Result: prepare the insertion at any level in the emulator ([hook 6](profiling.md#hooks-the-emulator-has-to-provide-now)), decide after B5. In the list of [later wishes](plan.md#later-wishes).

## Timer and PIC emulated later

- **Counter 2 of the PIT always stays real:** it makes the clock of the USART [M, netlist]. Counters 0 and 1 can be emulated.
- With an emulated timer the mask bit of IR2 stays 1 in the real PIC, and the tick is inserted like a key.
- With an emulated PIC the FPGA reads `/INT0`–`/INT7` directly. The sources on the ZVE (BREAK, timer, printer, keyboard) still need the real PIC.
- First version: both real. A change needs no new hardware.

## Settings

The list is in the [plan](plan.md#settings-in-the-web-interface). Fixed here:

Default (Jens, 2026-12-31): the V30IDE ROM (V2.7) as a file in the Raspberry Pi. The EPROMs of the ZVE hold the original V1.1 and can be selected.

| ROM V1.1 sets (from the EPROMs or as a file) | Value | Reason |
|---|---|---|
| processor | 8086 | the V30 at 4.9 MHz gives a dark screen |
| clock | 4.9 MHz, clock switch "always slow" | the ROM knows no other clock |
| RAM | 768K | with more it reports `Bad RAM` |
| parity registers | emulated at 0000, 0002, 0040 | `PARITY-TEST` needs them |
| IDE drives | none | the ROM does not know them |

Checked again in `emu.c` on 2026-12-30: all lines of the ACT are GO, only the empty floppy drives are `NOT READY` [S]. Going back to another ROM restores the values that were set before. The emulator recognises V1.1 by its checksum, see [Speed and ROM files](plan.md#speed-and-rom-files).
