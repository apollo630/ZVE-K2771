# Protocol between Raspberry Pi and FPGA

Status (2027-01-01): **first complete version**, task C1. The FPGA design in [`fpga/`](fpga/README.md) works after it, and it is tested in the simulation together with the ZVE (C2 to C5). Not tried on hardware, that is task B6. Basis for B6 (link thread) and for the functions behind `emulator/src/link.h` (B1).

Signals with `#` are active Low. Hexadecimal numbers are written without a mark when they have four digits.

## Lines

| Signal | GPIO | Direction | Meaning |
|---|---|---|---|
| `D0`–`D15` | 8–23 | both | data, `D0` = GPIO8 |
| `RD#` | 6 | to the FPGA | Low: the FPGA drives the data lines |
| `WR#` | 7 | to the FPGA | the FPGA takes the data |
| `A0`, `A1` | 5, 4 | to the FPGA | register 0 to 3 |
| `ATTN` | 24 | from the FPGA | 1 = something to do, see [below](#attn) |
| reserve | 25, 26 | – | connected to two free pins of bank 1 |

The order of the pins fits the SMI block of the processor (`SD0` = GPIO8, `SOE` = 6, `SWE` = 7, `SA0` = 5, `SA1` = 4), so this faster way stays possible. It is not needed: the numbers below are for single accesses to the GPIO registers.

The Raspberry Pi is the only master. The FPGA never makes it wait. **One thread owns these lines, the link thread.** It serves the KES first and never waits for anything; the CPU thread hands its orders over in shared memory.

## Access

| | Limit |
|---|---|
| `WR#` Low | at least 40 ns |
| data and address stable | from before `WR#` falls until it rises |
| `WR#` High | at least 20 ns |
| data valid after `RD#` falls or the address changes | 70 ns |
| after the end of a read at address 1: next word of the queue valid | 90 ns |
| `RD#` High between two reads | at least 20 ns |
| data lines free after `RD#` rises | 20 ns |

- Address and data are set in one write to the GPIO registers, the strobe follows in the next one. After a strobe the address changes in a later write, not in the same.
- **A read counts at the end of `RD#`.** At address 1 the queue then moves on, at address 2 the result is taken. So a read can be as long as it likes.
- While `RD#` stays Low at address 0, every look at the GPIO register shows the status at that moment. The fastest way to wait.

## Registers

| A | Write | Read |
|---|---|---|
| 0 | [order](#orders-for-the-cpu-socket) for the CPU socket | [status](#status) |
| 1 | answer to a read of another bus master | first word of the [queue](#queue-of-the-system-bus) |
| 2 | [registration](#registration), sign of life, sign-off | data of the last order; takes the result |
| 3 | [settings and commands](#settings-and-commands) | the value selected with setting 5 |

### Registration

Before the registration the FPGA does not drive the data lines and accepts nothing but these four words at address 2, one after the other. Every other write in between starts from the beginning:

`5A37`, `C8A1`, `3E96`, `7100`

| Word at address 2 | Meaning |
|---|---|
| A11E | sign of life. **At least every 250 ms**, and only while the CPU thread really works |
| BE00 | sign-off, Linux starts again |
| BE01 | sign-off, an update runs |
| BE02 | sign-off, Linux halts; a RESET of the A7100 wakes the Raspberry Pi |

The supply of bank 1 disappears for a moment at every restart of Linux, and until then other programs may use the pins. Therefore:

- **Without a registration nothing is accepted**, and a single wrong word does not do any harm.
- **Sign off before every restart.** If Linux falls without it, the FPGA believes in the emulator for 250 ms at most. In this time a wrong signal could look like an order. Every order needs the check pattern in its first word, so this is very unlikely, but not impossible.
- The registration clears queue, result and open orders. Settings stay as they were, so the emulator always writes all of them.

What the FPGA shows [without an emulator](#without-an-emulator) depends on the sign-off.

### Orders for the CPU socket

One order at a time. First word:

| Bits | Content |
|---|---|
| 15–13 | kind = status code of the 8086: 0 interrupt acknowledge, 1 read port, 2 write port, 3 HALT, 4 instruction fetch, 5 read memory, 6 write memory |
| 12 | 1 = word at an even address, 0 = byte |
| 11–8 | 1010, check pattern |
| 7–4 | 0 |
| 3–0 | `A19`–`A16` |

Second word: `A15`–`A0` (not for interrupt acknowledge and HALT). Third word: data (only for writes). The data of a byte are always in bits 7–0, at odd addresses too; the FPGA changes the halves. A word at an odd address needs two orders.

The FPGA adds all waiting times: the [minimum distances](interfaces.md#minimum-distances) at the chips of the ZVE, the idle clocks around the interrupt acknowledge and after HALT. A write to F8000–FFFFF is refused.

The result is there when status bit 1 is 1. Then read address 2, also after a write.

| Code | Result | What the emulator does |
|---|---|---|
| 0 | good | |
| 1 | time-out of the ZVE, the strobe was at X1 for more than 1.6 ms: no card answers. Data 00 | go on, **do not repeat** |
| 2 | ended by the ZVE without the bus, or during the strobe | repeat ([rule 3](plan.md#result-of-a3-times-and-rules)) |
| 3 | interrupt acknowledge, but `INTR` had gone | go on without an interrupt |
| 4 | lost by RESET | stop, wait for the end of RESET |
| 5 | refused | error in the emulator |

After a RESET every order gives code 4 until the emulator has acknowledged the RESET (command bit 1). So an order that crosses a RESET is never carried out in the freshly started machine.

### Status

| Bit | Meaning |
|---|---|
| 0 | the queue has an entry |
| 1 | result of an order |
| 2 | `INTR` |
| 3 | NMI edge, until command bit 0 |
| 4 | RESET at this moment |
| 5 | there was a RESET, until command bit 1 |
| 8–6 | result code, valid with bit 1 |
| 9 | an order is running |
| 10 | error in the sequence of orders: a second order too early, or the check pattern is missing |
| 11 | another bus master waits for an answer |
| 12 | `READY` has been missing for 20 ms |
| 13 | the FPGA has reset the machine, because a bus master waited and the emulator was lost |
| 15, 14 | always 1, 0. Anything else: the FPGA does not answer |

**Bits 1, 2 and 5 appear only when everything that came into the queue before has been read** ([rule 4](plan.md#result-of-a3-times-and-rules)). So the emulator needs no order of its own: it reads the queue while bit 0 is 1, and when it sees a result or `INTR`, the data of the KES are already in the memory. After a RESET it also empties the queue first.

### Queue of the system bus

512 words. Writes of another bus master are acknowledged at once and go into the queue. A read waits until the emulator answers. If the queue is full, the bus master waits, nothing is lost.

| First word | Meaning |
|---|---|
| 00xx | write of byte xx at the address after the last one |
| 4001, 4002 | read of the byte 1 or 2 after the last address |
| bit 15 = 1 | with address: bit 14 = port (0 = memory), bit 13 = write, bit 12 = word, bits 11–8 = `A19`–`A16`, bits 7–0 = byte of a write. Next word: `A15`–`A0`. After that, for the write of a word: the data |

"Last address" is the one of the last entry; the emulator keeps it. A word never sets it, the next entry then has an address again.

**Every read needs exactly one answer at address 1, for memory always the 16 bits that begin at the address:** bits 7–0 the byte at the address, 15–8 the byte after it, also at an odd address. The FPGA uses the second byte for reading ahead (rule 5): only after 40 bytes in ascending order, and it drops it at every other address, after a write, when the bus is given away and after 10 µs.

The FPGA answers memory addresses below the end of the RAM and the ports E000–EFFF, each only if it is switched on.

### Settings and commands

Write to address 3: bits 15–12 select.

| Code | Bits | Content | After power-on |
|---|---|---|---|
| 0 | 0–5 | commands, 1 = do it: 0 clear NMI · 1 clear "there was a RESET" · 2 pull `/INIT` for 11 to 12 ms · 3 clear the sequence error · 4 begin the order again with its first word · 5 clear the record | |
| 1 | 3–0 | 0 CPU socket on · 1 memory at X1 on · 2 ports E000–EFFF on · 3 memory at all addresses, without the limit | 1 |
| 2 | 8–0 | end of the RAM in 4 KByte | 0 |
| 3 | 7–0 | 1 = pull `/INT0` to `/INT7` | 0 |
| 4 | 11–0 | signals at `DBG0`–`DBG2` of the measuring header, 4 bits each ([list](#signals-for-the-measuring-header)) | E10 |
| 5 | 2–0 | what a read of address 3 gives | 0 |
| 6 | 1–0 | 0 IDE LED · 1 `ATTN` shows only the queue | 0 |
| 7 | 1–0 | record: 0 stop · 1 leave out the cycles at X1 | 0 |

| Setting 5 | Read of address 3 |
|---|---|
| 0 | A7 and the version of the design, now A701 |
| 1 | slow lines, 1 = High: bits 0–7 `/INT0`–`/INT7`, 8 `/LOCK`, 9 `/INH1`, 10 `/INH2`, 11 `/BREQ`, 12–15 `/ADR14`–`/ADR17`. Read about every microsecond while X1 is quiet |
| 2 | levels: 0 `/XACK`, 1 any command at X1, 2 `/INIT`, 3 `/INTA`, 4 `/BUSY`, 5 `/BCLK`, 6 `/CBRQ`, 7 `READY`, 8 `RESET`, 9 `INTR`, 10 `NMI` |
| 3 | settings: 12–9 switches (code 1), 8–0 end of the RAM |
| 4 | record, see below; every read moves on |
| 5 | longest time a bus master has waited for an answer, in 10 ns; cleared by reading |
| 6 | microseconds, 16 bits |

**Record of the last 256 cycles** (socket and X1). Stop it, then read 1024 words, the oldest entry first. Each entry has four words: kind and address (15–12 kind: 0 to 6 as above, 8/9 memory read/write at X1, A/B port read/write at X1; 11 word; 10–8 result; 3–0 `A19`–`A16`), address, data, time (15–10 microseconds modulo 64, 9–0 length of a CPU cycle in 0.1 µs). Before 256 cycles have been recorded, the first entries are empty.

### ATTN

High when the status has an event: queue, result, `INTR`, NMI or "there was a RESET". With setting 6, bit 1, it only follows the queue. This is the better choice for the link thread: one look at the GPIO register then shows the word at address 1 and whether there is one at all.

## Without an emulator

| State | RUN LED | READY LED |
|---|---|---|
| after power-on, after BE00 | red and green by turns, 1 s period, 2 minutes at most | like RUN |
| after BE01 | the same with 0.25 s | like RUN |
| emulator lost, 2 minutes over, after BE02 | steady red | short flash every second |
| emulator registered | as on the original | on |

The card does this with real cycles: one HALT status makes the LED red, one fetch at FFFF0 green. Everything else stays still.

If another bus master asks for memory and there is no emulator, the FPGA pulls `/INIT` for 12 ms, sets status bit 13 and does not answer as memory until the next registration. Otherwise the bus would stay occupied for ever ([rule 8](plan.md#result-of-a3-times-and-rules)).

## Signals for the measuring header

`DBG0` = bits 3–0 of setting 4, `DBG1` = 7–4, `DBG2` = 11–8. `DBG2` is also the READY LED of the panel, so its value is E in normal operation.

| Value | Signal | Value | Signal |
|---|---|---|---|
| 0–2 | state at the CPU socket: 1 idle, 2 status, 3 T1, 4 T2, 5 T3 and wait, 6 T4, 0 RESET | A | `ATTN` |
| 3 | `CLK` as the FPGA sees it | B | read at X1 waits for the answer |
| 4–7 | state at X1 (`dbg_state` in `x1_mem.v`) | C | `/INTA` |
| 8 | end of an order (10 ns) | D | `/CBRQ` |
| 9 | order running | E | READY LED |
| | | F | `/BCLK` |

## Loop of the link thread

```
forever:
    read status (RD# Low at address 0)
    while bit 0: read address 1, serve the entry (answer a read at once)
    bit 3: remember NMI, command 0001
    bit 5 and not bit 4: remember RESET, command 0002
    bit 1: read address 2, hand the result to the CPU thread; code 2: send the order again
    order from the CPU thread and none running: send it
    sign of life every 20 ms, if the CPU thread has moved on
```

Times with 150 ns for a read of the GPIO registers and 10 ns for a write, which is the assumption for the Pi 4B from [published measurements](https://pub.pages.cba.mit.edu/ring/) (to be measured in B6), in the [simulation](fpga/README.md#results).
