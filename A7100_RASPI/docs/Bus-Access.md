# A7100: bus accesses of the K2771 in the original and with the Raspberry Pi card

Version 1.0, January 2027. The right side describes the design state of the Raspberry Pi card; the card is not built yet.

This document shows which chips take part in every kind of bus access, on which card they are, and what changes when the Raspberry Pi card takes the place of the CPU and of the memory.

| Side | Configuration |
|---|---|
| Original | CPU card K2771 (ZVE) with 8086, one to three memory cards OPS K3571, disk controller KES K5170, terminal card KGS K7070 with ABG, optional serial card ASP K8071 |
| With the Raspberry Pi card | the same K2771 without its 8086 and the same other cards. The Raspberry Pi card is in slot 4 and has a cable to the CPU socket. No other memory card is fitted |

**How to read the tables:** the box names the card, or the part of the Raspberry Pi card, and below it the chips that do the work. FPGA and Raspberry Pi are both on the Raspberry Pi card.

| Mark | Meaning |
|---|---|
| [D] | value from a manual or data sheet |
| [S] | value from the logic simulation of the board, with typical chips |
| ZVE, KES, OPS, KGS, ASP | Robotron names of the cards: CPU, disk controller, memory, graphics terminal, serial interfaces |
| X1 | connector of the system bus MMS 16 |
| CPU thread, link thread | the two programs of the emulator on the Raspberry Pi: one is the CPU, the other one serves the FPGA |

**The essential points:**

1. In the original the RAM is on the system bus. CPU and KES share it.
2. With the Raspberry Pi card the RAM is on neither bus. The emulated CPU uses it without a bus cycle. For the KES the card is a memory card at the system bus.
3. The bus arbiter of the ZVE and the one of the KES stay the only arbiters. The Raspberry Pi card has none, it is a slave at X1.
4. The local bus stays as it is: interrupt controller, timer, USART and printer port are the real chips of the ZVE.

## 1. Overview: original

![Overview of the K2771 in the original](../pics/bus-overview-original.svg)

## 2. Overview: with the Raspberry Pi card

![Overview of the K2771 with the Raspberry Pi card](../pics/bus-overview-raspi.svg)

## 3. Where each function is

| Function | Original | With the Raspberry Pi card | Change |
|---|---|---|---|
| CPU | 8086 on the ZVE | 8086 or V30 as a program, CPU thread | emulated |
| RAM | DRAM on the OPS, system bus | RAM of the Raspberry Pi | emulated |
| Memory answer at X1 for the KES | 8205, 8287, control logic of the OPS | FPGA with level shifters | new hardware |
| ROM | 4 EPROMs on the ZVE, local bus | file in the Raspberry Pi, or a copy of the EPROMs | emulated |
| Clock and READY of the CPU | 8284 (DLBG) | the same chip, the FPGA follows its `CLK` | none |
| Address latches, data drivers of the CPU | 3 × 8282, 2 × 8286 | the same chips | none |
| Local bus controller | 8288 (EODI) | the same chip | none |
| System bus controller | 8288 (GJDI) | the same chip, only for ports and interrupt acknowledge | fewer tasks |
| Bus arbiter of the ZVE | 8289 (FLDI) | the same chip | none |
| Bus arbiter of the KES | 8289 on the KES | the same chip | none |
| Drivers between local bus and system bus | 5 × 8287, 8226 | the same chips | none |
| Wait states, time-out | 74LS175, 74LS123 | the same chips | none |
| Address decoders | 74S571, port decoder 74155 | the same chips | none |
| Interrupt controller | 8259A (GHDS) | the same chip, the emulator keeps a copy of its state | watched |
| Timer | 8253 (DLDS) | the same chip | none |
| Keyboard interface | 8251 (CFDS) | the same chip, keys from the browser are inserted | watched |
| Printer port, tone, switching off | 8255 (EODS) | the same chip; port A stays an input, `SET-DC-OFF` waits until the disk images are closed | watched |
| Parity check of the RAM | K531IP5 on the OPS, `/INT0`, NMI | none; the registers are emulated for ROM V1.1 | emulated |
| IDE drives | none | controller and two drives as a program | emulated |
| KES, AFS, KGS, ABG, ASP | real cards | the same cards | none |

## 4. DMA write of the KES into the memory

One byte of a sector goes from the buffer of the KES into the RAM.

| # | Step | Card and chips | Original | Card and chips | With the Raspberry Pi card |
|---|---|---|---|---|---|
| 1 | Request | **KES:** 8289 | The arbiter of the KES asks for the bus with `/CBRQ` and blocks the priority chain. | **KES:** 8289 | The same. |
| 2 | Release of the bus | **ZVE:** 8289, 8287, 8226 | The arbiter of the ZVE lets the running cycle end, then releases `/BUSY`. The ZVE drivers to X1 are off. | **ZVE:** 8289, 8287, 8226 | The same chip does the same work. **The Raspberry Pi card has no arbiter**, it is only a slave at X1. |
| 3 | Address and data | **KES:** UA 858 (DMA), 8287, 8282 | KES takes `/BUSY`, drives `/ADR0`–`/ADR13` and the byte on `/DAT0`–`/DAT7`, then `/MWTC`. | **KES:** UA 858 (DMA), 8287, 8282 | The same. |
| 4 | Which card answers? | **OPS:** 8205 (decoder) | Every OPS card looks at the address on the bus. Only the card that contains this address takes the byte, the others do nothing. | **FPGA:** MachXO2, 74LVC16244A | The FPGA takes the byte, whatever the address is: the Raspberry Pi card is the only memory card in the machine. |
| 5 | Storing | **OPS:** 8287, DRAM 64K × 1, K531IP5 (parity) | OPS writes the byte with a parity bit into its DRAM. At odd addresses it swaps the byte to the upper half. | **FPGA:** MachXO2, 74LVC16245A | FPGA puts address and byte into its queue. No parity, no swap needed. |
| 6 | Acknowledge | **OPS:** 8226 | OPS gives `/XACK`, at most 562 ns after the command [D]. | **FPGA:** MachXO2, driver of `/XACK` | FPGA gives `/XACK`, 142 ns after the command on average [S]. It does not wait for the Raspberry Pi. |
| 7 | End of the cycle | **KES:** UA 858<br>**OPS:** 8226 | KES ends `/MWTC`, the OPS takes `/XACK` away. Next byte, or the bus goes back. | **KES:** UA 858<br>**FPGA:** MachXO2 | The same, but the FPGA takes `/XACK` away. |
| 8 | Byte reaches the RAM | **OPS:** DRAM | Already done in step 5. | **Raspberry Pi:** link thread, RAM | Link thread reads the queue and writes the byte into the RAM of the emulator. |
| 9 | CPU meanwhile | **ZVE:** 8086, 8284 (READY) | The 8086 waits as soon as it needs the system bus, because its program is in the OPS. | **Raspberry Pi:** CPU thread | The emulated CPU goes on in the RAM. It only waits at a port on X1 (KGS, KES, ASP). |
| 10 | Message of the KES | **KES:** 7474, 7438<br>**ZVE:** 8259A, 8086 | After the last byte the KES pulls `/INT5`. It goes over the interrupt matrix to the PIC, and `INTR` goes to the 8086. | **KES:** 7474, 7438<br>**ZVE:** 8259A<br>**FPGA:** MachXO2 | The same way to `INTR` at the CPU socket. The FPGA reports it only when everything that came into the queue before has been read, so the data are always there first. |

## 5. DMA read of the KES from the memory

One byte goes from the RAM into the buffer of the KES, for example when a sector is written to the floppy. The KES also reads its commands in this way.

| # | Step | Card and chips | Original | Card and chips | With the Raspberry Pi card |
|---|---|---|---|---|---|
| 1 | Bus to the KES | **KES:** 8289<br>**ZVE:** 8289 | As in steps 1 and 2 of the [write](#4-dma-write-of-the-kes-into-the-memory). | **KES:** 8289<br>**ZVE:** 8289 | The same. |
| 2 | Address | **KES:** UA 858 (DMA), 8287, 8282 | KES drives `/ADR0`–`/ADR13`, then `/MRDC`. | **KES:** UA 858 (DMA), 8287, 8282 | The same. |
| 3 | Which card answers? | **OPS:** 8205 (decoder) | The card that contains the address starts a memory cycle. | **FPGA:** MachXO2, 74LVC16244A | The FPGA accepts every address. |
| 4 | Fetching the byte | **OPS:** DRAM, 8282, K531IP5 (parity) | OPS reads the DRAM, keeps the value in a latch and checks the parity. | **FPGA:** MachXO2<br>**Raspberry Pi:** link thread, RAM | FPGA puts the request into its queue. The link thread reads the RAM and gives back the byte and the one after it. |
| 5 | Reading ahead | – | None, every byte is a memory cycle of its own. | **FPGA:** MachXO2 | After 40 bytes in ascending order the FPGA uses the second byte for the next cycle at once. At any other address, and after every write, it is thrown away. |
| 6 | Data and acknowledge | **OPS:** 8287, 8226 | Byte on `/DAT0`–`/DAT7`, then `/XACK`, at most 562 ns after the command [D]. | **FPGA:** MachXO2, 74LVC16245A | Byte on `/DAT0`–`/DAT7`, then `/XACK`, 424 ns after the command on average, 850 ns at most [S]. |
| 7 | End of the cycle | **KES:** UA 858<br>**OPS:** 8287, 8226 | KES takes the byte and ends `/MRDC`. The OPS switches its drivers off. | **KES:** UA 858<br>**FPGA:** MachXO2, 74LVC16245A | The same, but the FPGA switches the drivers off. |
| 8 | CPU meanwhile | **ZVE:** 8086, 8284 (READY) | Waits as soon as it needs the system bus. | **Raspberry Pi:** CPU thread | Goes on in the RAM. |

## 6. The CPU reads or writes the RAM

Example: a word at an even address. Instruction fetches from the RAM run in the same way.

| # | Step | Card and chips | Original | Card and chips | With the Raspberry Pi card |
|---|---|---|---|---|---|
| 1 | Start | **ZVE:** 8086 | The CPU gives the status on `/S0`–`/S2` and the address on `AD0`–`AD19`. | **Raspberry Pi:** CPU thread | The program needs a value at an address. Nothing appears at the CPU socket. |
| 2 | Address | **ZVE:** 8282, 74S571 | `ALE` stores the address. The decoder finds that it is not the EPROM. | **Raspberry Pi:** CPU thread | Compares the address with the end of the RAM and the beginning of the ROM. |
| 3 | Bus | **ZVE:** 8289, 8284 | If the ZVE does not have the system bus, the arbiter asks for it. `READY` stays Low. | – | Not needed. The KES can use the system bus at the same time. |
| 4 | Command | **ZVE:** 8288 (GJDI), 8287, 8226 | Address to X1, then `/MRDC` or `/MWTC`. For a write the data go over 8286 and 8287 to X1. | – | Not needed. |
| 5 | Memory | **OPS:** 8205, DRAM, 8287 | Selects itself, reads or writes the word, with parity. | **Raspberry Pi:** RAM | Reads or writes the word directly. |
| 6 | Acknowledge | **OPS:** 8226<br>**ZVE:** 8284 (READY) | `/XACK` becomes `READY`. 3 to 4 wait states with an OPS [S]. | – | Not needed. |
| 7 | End | **ZVE:** 8287, 8286, 8086 | For a read the data go from X1 to the CPU. The cycle takes 1.4 to 1.6 µs [S]. | **Raspberry Pi:** CPU thread | Counts the clocks the real CPU would need. The brake keeps the emulated clock at the chosen speed. |
| 8 | Visible for the KES | **OPS:** DRAM | At once, both use the same card. | **Raspberry Pi:** RAM | At once, both threads use the same RAM. Before a port access all writes of the CPU are completed. |
| 9 | Address without RAM | **ZVE:** 74LS123 (time-out) | No `/XACK`. The ZVE ends the cycle after about 10 ms, the CPU reads 00. | **Raspberry Pi:** CPU thread | Emulated in the same way: 10 ms, reads 00, no bus cycle. |

## 7. The CPU reads the ROM

Range F8000–FFFFF.

| # | Step | Card and chips | Original | Card and chips | With the Raspberry Pi card |
|---|---|---|---|---|---|
| 1 | Start | **ZVE:** 8086, 8282 | Status and address as for the RAM. | **Raspberry Pi:** CPU thread | The program needs a value from the ROM. |
| 2 | Decoding | **ZVE:** 74S571 | Recognises the EPROM range. The arbiter does not ask for the system bus, so the KES is not disturbed. | **Raspberry Pi:** CPU thread | Recognises the range. |
| 3 | Reading | **ZVE:** EPROM 2764 | Two EPROMs give one word to the local data bus. | **Raspberry Pi:** ROM file | The value comes from the ROM file in the RAM of the Raspberry Pi. No bus cycle. |
| 4 | READY | **ZVE:** 74LS175, 8284 | The wait generator inserts one wait state. | – | Not needed, the clocks are counted. |
| 5 | End | **ZVE:** 8286, 8086 | Data over the 8286 to the CPU. The cycle takes 1.0 µs [S]. | **Raspberry Pi:** CPU thread | Goes on with the value. |
| 6 | EPROMs as source | – | Always. | **FPGA:** MachXO2<br>**ZVE:** EPROM 2764 | Only if "EPROMs" is selected in the settings: after every reset they are read once with real cycles and copied. |
| 7 | RUN LED | **ZVE:** 8282 (AEBW) | The stored status of the last cycle lights the LED: HALT red, everything else green. | **FPGA:** MachXO2<br>**ZVE:** 8282 (AEBW), EPROM 2764 | When the CPU goes on after HALT without a real cycle, the FPGA makes one fetch from the EPROMs. Its data are thrown away. |
| 8 | Write to this range | **ZVE:** EPROM 2764 | Not allowed: the EPROMs ignore the direction and drive against the CPU. | **Raspberry Pi:** CPU thread<br>**FPGA:** MachXO2 | Without effect. The FPGA refuses such a cycle. |

## 8. The CPU uses a port of the ZVE

Ports 00C0–00DF: PIC, PPI, PIT, USART on the local bus. Example: output to the timer.

| # | Step | Card and chips | Original | Card and chips | With the Raspberry Pi card |
|---|---|---|---|---|---|
| 1 | Order | **ZVE:** 8086 | `OUT` instruction. | **Raspberry Pi:** CPU thread, link thread | The CPU thread gives the order to the link thread, which writes it into the FPGA. The CPU thread waits for the result. |
| 2 | Minimum distance | – | The program has to keep the recovery time of the chip. | **FPGA:** MachXO2 | Waits at least 1 µs after the last access to the same chip, 4 to 12 µs at the USART. |
| 3 | Status and address | **ZVE:** 8086 | Status on `/S0`–`/S2`, address on `AD0`–`AD15`. | **FPGA:** MachXO2, 74LVC16245A, 74LVC16244A | The same signals at the CPU socket, in step with `CLK`. |
| 4 | Decoding | **ZVE:** 8282, 74155 | Address stored, chip select for the timer. The arbiter does not ask for the system bus. | **ZVE:** 8282, 74155 | The same. |
| 5 | Command | **ZVE:** 8288 (EODI), 8286 | Data to the local bus, `/IO-WT` for 407 ns [S]. | **ZVE:** 8288 (EODI), 8286 | The same, the data come from the FPGA. |
| 6 | Work of the chip | **ZVE:** 8253 | Takes the byte. | **ZVE:** 8253 | The same real chip. |
| 7 | READY | **ZVE:** 74LS175, 8284 | One wait state. The cycle takes 1.0 µs [S]. | **ZVE:** 74LS175, 8284 | The same. |
| 8 | End | **ZVE:** 8086 | Next instruction. | **FPGA:** MachXO2<br>**Raspberry Pi:** link thread, CPU thread | The FPGA reports the result, for an input with the data. About 1.8 µs from the order to the result [S]. |
| 9 | Emulator steps in | – | – | **Raspberry Pi:** CPU thread | PIC: keeps a copy. PPI: port A never becomes an output, the clock switch and the soft reset are taken out. USART: inserts keys from the browser. |

## 9. The CPU uses a port on the system bus

Ports of KES (0100), KGS (0200, 0202) and ASP (0300–031F). Example: a character for the KGS.

| # | Step | Card and chips | Original | Card and chips | With the Raspberry Pi card |
|---|---|---|---|---|---|
| 1 | Order | **ZVE:** 8086 | `OUT` instruction. | **Raspberry Pi:** CPU thread, link thread<br>**FPGA:** MachXO2 | As for a port of the ZVE, with at least 1 µs between two accesses. All earlier writes of the CPU are in the RAM before. |
| 2 | Status and address | **ZVE:** 8086, 8282 | The address is stored. The decoders find no device of the ZVE. | **FPGA:** MachXO2<br>**ZVE:** 8282 | The same signals from the FPGA. |
| 3 | Bus | **ZVE:** 8289 (FLDI) | If the ZVE still has the bus, it goes on at once. Otherwise the arbiter asks with `/CBRQ` and takes `/BUSY`. | **ZVE:** 8289 (FLDI) | The same chip. **The FPGA does not need to know who has the bus**, it only sees a later `READY`. |
| 4 | Command | **ZVE:** 8288 (GJDI), 8287, 8226 | Address and data to X1, then `/IOWC`. | **ZVE:** 8288 (GJDI), 8287, 8226 | The same. |
| 5 | Work of the card | **KGS:** 25LS2521 (address compare) | The KGS recognises its address, takes the character and gives `/XACK`. | **KGS:** 25LS2521 (address compare) | The same. |
| 6 | READY | **ZVE:** 8284 | `/XACK` becomes `READY`. 2 wait states with a card that answers in 290 ns, the cycle takes 1.2 µs [S]. | **ZVE:** 8284 | The same. |
| 7 | End | **ZVE:** 8086 | Next instruction. | **FPGA:** MachXO2<br>**Raspberry Pi:** link thread, CPU thread | The FPGA also watches `/IOWC` and `/XACK` at X1. So it can tell a good cycle from one without an answer. About 2.0 µs from the order to the result [S]. |
| 8 | Word at a port with 8 bits | **ZVE:** 8086 | One cycle. The high byte of an output is lost, of an input it is 00. | **FPGA:** MachXO2 | The same, one cycle. |

## 10. The CPU uses a port while the KES has the system bus

The KES is in a DMA transfer, and the program writes a character to the KGS.

| # | Step | Card and chips | Original | Card and chips | With the Raspberry Pi card |
|---|---|---|---|---|---|
| 1 | Start | **ZVE:** 8086 | Begins the port cycle. | **Raspberry Pi:** CPU thread, link thread<br>**FPGA:** MachXO2 | The FPGA begins the same port cycle at the CPU socket. |
| 2 | Waiting | **ZVE:** 8289, 8284 | The arbiter asks for the bus with `/CBRQ`. `READY` stays Low, the 8086 waits. | **ZVE:** 8289, 8284 | The same. The FPGA waits at the CPU socket. |
| 3 | KES goes on | **OPS:** 8205, DRAM, 8226 | The OPS answers the byte of the KES. It is a card of its own and does not depend on the CPU. | **FPGA:** MachXO2<br>**Raspberry Pi:** link thread, RAM | A second part of the FPGA answers the KES. It never waits for the part at the CPU socket. The link thread serves the KES first. |
| 4 | Why this is necessary | – | CPU and memory are separate cards, they cannot block each other. | **FPGA:** MachXO2 | CPU and memory are on one card. If it waited for the bus and did not serve the KES, the KES would never release the bus. |
| 5 | Release of the bus | **KES:** 8289 | After the running byte, or only at the end of the DMA block. This depends on the wire X1009–X1010 or X1010–X1011 on the KES. | **KES:** 8289 | The same. |
| 6 | The cycle goes on | **ZVE:** 8289, 8288 (GJDI) | The ZVE takes `/BUSY`, then `/IOWC` and the rest as in the [table before](#9-the-cpu-uses-a-port-on-the-system-bus). | **ZVE:** 8289, 8288 (GJDI) | The same. |
| 7 | If it takes too long | **ZVE:** 74LS123 (time-out) | After about 10 ms the ZVE ends the cycle, although it never had the bus. The access is lost without a message. | **ZVE:** 74LS123 (time-out)<br>**FPGA:** MachXO2<br>**Raspberry Pi:** link thread | The time-out is the same. The FPGA has seen no `/IOWC` at X1 and reports it, and the link thread repeats the access. Nothing is lost. |

## 11. Interrupt

Example: the KES reports the end of an order over `/INT5`.

| # | Step | Card and chips | Original | Card and chips | With the Raspberry Pi card |
|---|---|---|---|---|---|
| 1 | Request | **KES:** 7438<br>**ZVE:** 7404, 8259A | `/INT5` goes over inverter and interrupt matrix to IR5 of the PIC. The PIC gives `INTR`. | **KES:** 7438<br>**ZVE:** 7404, 8259A | The same. |
| 2 | Recognition | **ZVE:** 8086 | The CPU looks at `INTR` at the end of an instruction. | **FPGA:** MachXO2<br>**Raspberry Pi:** link thread, CPU thread | The FPGA reports `INTR` when the data of the KES before it have been read. The CPU thread looks at it about every microsecond. |
| 3 | First acknowledge cycle | **ZVE:** 8086, 8288, 8259A, 74125 | Status 000. The PIC fixes the level and gives the number of a slave to `AD8`–`AD10`. | **FPGA:** MachXO2<br>**ZVE:** 8288, 8259A, 74125 | The same cycle from the FPGA. It switches `AD0`–`AD15` off before, because the ZVE drives there. |
| 4 | No other master in between | **ZVE:** 8086, 7410, 8289 | `/LOCK` is Low, the arbiter keeps the bus. | **FPGA:** MachXO2<br>**ZVE:** 7410, 8289 | The same, `/LOCK` comes from the FPGA. |
| 5 | Second acknowledge cycle | **ZVE:** 8259A, 8286, 8086 | The PIC puts the vector on `DB0`–`DB7`. | **ZVE:** 8259A, 8286<br>**FPGA:** MachXO2 | The same, the FPGA takes the vector and gives it to the CPU thread. |
| 6 | Vector of a slave | **ASP:** slave at IR3 | If the software uses the ASP as a slave, the ASP gives the vector over X1 and answers with `/XACK`. | **ASP:** slave at IR3 | The same. |
| 7 | Jump to the handler | **OPS:** DRAM<br>**ZVE:** 8086 | Flags and return address go onto the stack, the pointer comes from 00000–003FF: several cycles on the system bus. | **Raspberry Pi:** CPU thread, RAM | The same work in the RAM, without a bus cycle. |
| 8 | End of interrupt | **ZVE:** 8259A | Output to port 00C0. | **ZVE:** 8259A<br>**Raspberry Pi:** CPU thread | The same real output. The copy of the PIC in the emulator follows. |
| 9 | Key from the browser | – | – | **Raspberry Pi:** CPU thread | The emulator inserts the interrupt itself. The PIC takes no part, its lower levels are masked until the end. |

## 12. The CPU uses an IDE drive

Ports E010–E01E and E02C. The original has no IDE controller.

| # | Step | Card and chips | Original | Card and chips | With the Raspberry Pi card |
|---|---|---|---|---|---|
| 1 | Access to a register | **ZVE:** 8288 (GJDI), 74LS123 | No card answers. The ZVE ends the cycle after about 10 ms, the CPU reads 00. | **Raspberry Pi:** CPU thread | The emulated controller answers at once, without a bus cycle. |
| 2 | Command | – | – | **Raspberry Pi:** CPU thread, Linux | The first drive is an image file, the second one a CF card in a USB reader. |
| 3 | Data | – | – | **Raspberry Pi:** CPU thread, RAM | 16 bits per access at port E010, the CPU copies the block into the RAM. |
| 4 | Drive LED | – | – | **FPGA:** MachXO2 | Drives contact X1:C11 of slot 4. |
| 5 | System bus meanwhile | – | – | **KES:** 8289 | Free for the KES. |

## 13. Special cases

| # | Event | Card and chips | Original | Card and chips | With the Raspberry Pi card |
|---|---|---|---|---|---|
| 1 | No card answers at a port | **ZVE:** 74LS123, 8284 | Time-out after about 10 ms, reads 00. Programs find out in this way what is fitted. | **ZVE:** 74LS123, 8284<br>**FPGA:** MachXO2 | The same. The FPGA has seen the command at X1, so the access is not repeated. |
| 2 | HALT | **ZVE:** 8086, 8282 (AEBW) | The CPU gives the status 011 once. The RUN LED becomes red, the arbiter gives the bus away. | **FPGA:** MachXO2<br>**ZVE:** 8282 (AEBW) | The same status from the FPGA. |
| 3 | NMI | **OPS:** K531IP5<br>**ZVE:** 7408, 8086 | A parity error pulls `/INT0`. If PC7 of the PPI is 1, the CPU gets the NMI. | **ZVE:** 7408<br>**FPGA:** MachXO2<br>**Raspberry Pi:** CPU thread | The line is connected and the FPGA stores the edge. Parity errors no longer exist; for ROM V1.1 they are emulated. |
| 4 | RESET key, switching on | **ZVE:** 8284, 7438, 7404 | `/AUX-RESET` makes `/INIT`, and `/INIT` resets the CPU and all cards. | **ZVE:** 8284, 7438, 7404<br>**FPGA:** MachXO2 | The same. The FPGA switches its drivers off at once and reports the reset to the emulator. |
| 5 | Reset by software | – | Not possible on the original card. | **FPGA:** MachXO2, transistor at `/INIT` | The card pulls `/INIT` for at least 10 ms. This resets the ZVE and all cards. |
| 6 | Switching off by software | **ZVE:** 8255 | PC5 of the PPI switches the supply off. | **Raspberry Pi:** CPU thread, Linux<br>**ZVE:** 8255 | The write to PC5 waits until the disk images are closed, then it goes to the real chip. |
| 7 | Emulator does not answer | – | – | **FPGA:** MachXO2 | If the KES waits for the memory, the FPGA pulls `/INIT`. Otherwise the KES would hold the bus for ever. |

## 14. Sources

| Subject | Document |
|---|---|
| ZVE: chips, positions, connections | [schematic of the K2771.10](../../original/schematics/K2771.10/kicad/README.md), [summary of the manual](../../original/docs/ZVEK2771_manual_summary.md) |
| System bus, arbitration, addresses, interrupts | [A7100 system](../../original/docs/a7100-system.md) |
| OPS, KES | manuals "OPS K 3571" (1.56.700597.3) and "KES K 5170" (1.56.700596.5), schematic of the KES (1.31.034010.8/04) |
| Times of the ZVE | [simulation of the ZVE](../../original/sim/README.md), [bus cycles at the CPU socket](../bus-cycles.md) |
| Ports, memory and interrupts with the Raspberry Pi card | [interfaces](../interfaces.md) |
| FPGA and its times | [FPGA](../fpga/README.md), [pin list](../fpga/pins.md), [protocol](../protocol.md) |
| Emulator | [emulator](../emulator/README.md) |
