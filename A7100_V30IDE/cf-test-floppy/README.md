# Test floppy for CF cards

Finds out why some CF cards are not recognised as slave beside the DOM. Requested by Jens on 2026-12-24: the new ROM reports `NOT READY` for his Cisco card, also if it is inserted before power-on, and this shall be solved before the EPROMs are changed.

**State (2026-12-24): version 1.0 passes 18 cases in the simulation, not yet run on the machine.** Background: [cf-hotplug.md](../cf-hotplug.md).

| File | Content |
|---|---|
| [`cftest.asm`](cftest.asm) | source for as86 (Ubuntu package `bin86`) |
| [`cftest.bin`](cftest.bin) | the program |
| [`build.sh`](build.sh) | makes `cftest.bin` and the floppy image `cftest.img` (653312 bytes, not stored here) |
| [`test_cftest.py`](test_cftest.py) | runs it in the [fast simulation](../sim/README.md#fast-simulation-emuc) with good, missing and faulty cards |

**It only reads.** The commands are IDENTIFY DEVICE, READ SECTORS (sector 0) and EXECUTE DEVICE DIAGNOSTIC. It works with the ROM V1.1 (original, patched) and with the new ROM.

## Use

1. Put the image into the Gotek and boot it (`B :F3:`).
2. The last line shows all the time what both devices answer. Insert and remove cards only while the menu is on the screen.
3. A key starts the test. The letter only sets the title of the result: `C` Cisco, `N` no-name (MemoryPartner), `M` Medion, `S` SanDisk, `0` no card, RETURN another card. `E` goes back to the monitor.
4. A test takes a few seconds, up to a minute if a card does not answer. The result fits on one screen, a photo is enough. Note if the green LED of the adapter is on.

Useful order: without a card, then each card after insertion during operation, then the Cisco and the no-name card again after power-on with the card inserted.

## What the screen shows

Example from the simulation, card in the wrong mode:

```
=== TEST 1: CISCO ===
                ST ER SC SN CL CH DH
BEFORE RESET 0: 50 01 01 01 00 00 A0  IDENTIFY: KINGSTON-SIM MASTER 128MB
BEFORE RESET 1: 50 01 01 01 00 00 A0  IDENTIFY: ST 50 ER 01
AFTER RESET  0: 50 01 01 01 00 00 A0  READY AFTER 9 MS
AFTER RESET  1: 50 01 01 01 00 00 A0  READY AFTER 41 MS
DEVICE 0: BUS 00>50 FF>50, REGISTER ERRORS OF 1024: SLOW 0, FAST 0
  IDENTIFY: SLOW OK AFTER 0 MS, FAST 0 WRONG WORDS OF 5120
  KINGSTON-SIM MASTER 128MB, FW , 124 MIB, W0=848A W49=0200 W53=0000
  SECTOR 0: LBA SLOW OK 0000, FAST OK 0000, CHS SLOW OK 0000
DEVICE 1: BUS 00>50 FF>50, REGISTER ERRORS OF 1024: SLOW 1020, FAST 1020
  FIRST ERROR: WROTE 00, READ 01
  IDENTIFY: SLOW ST 50 ER 01 AFTER 426 MS, FAST ST 50 ER 01
DIAGNOSTIC (ER 01 = GOOD): 0: ST 50 ER 01, 1: ST 50 ER 01
>>> 0: WORKS
>>> 1: ANSWERS READS, IGNORES WRITES: NOT IN IDE MODE?
```

Device 0 is the master (DOM), 1 the slave (CF card). SLOW = 3.69 MHz, FAST = 15 MHz.

| Text | Meaning |
|---|---|
| ST ER SC SN CL CH DH | the registers status, error, sector count, sector number, cylinder low and high, device/head, hexadecimal. After a reset a good device shows `50 01 01 01 00 00` |
| BEFORE RESET | registers and IDENTIFY without a reset by this program |
| AFTER RESET | registers after a software reset (`SRST`) and the time until the device was ready, at the latest: the time for the line before is included for device 1. The limit is 10 s |
| BUS 00>.. FF>.. | the status after 00 and after FF was written to another register. `00>00 FF>FF`: nobody drives the data lines, they keep the last value |
| REGISTER ERRORS | 4 registers are written and read back 256 times |
| IDENTIFY | slow: once, with the time until the data are ready. Fast: 20 times, compared with the slow one |
| `ST .. ER ..` instead of `OK` | no data; status and error register at the end of the command |
| FW, W0, W49, W53 | firmware and words of the identification. W49 bit 9 (0200) = LBA |
| SECTOR 0 | sum of the words of the first sector, read with LBA at both clocks and as cylinder 0, head 0, sector 1. All three have to be equal |
| DIAGNOSTIC | self test of both devices. `ER 81` from device 0 = it got no answer from device 1 |

| Result `>>>` | Conclusion, and what a program could do |
|---|---|
| `WORKS` | the card is good here. Then the ROM asks at the wrong time or in another way, compare BEFORE and AFTER RESET |
| `NO ANSWER, THE STATUS IS ALWAYS FF`, `NO ANSWER, THE DATA LINES ARE OPEN` | the card does not take part in the bus: held in reset, no supply, or not in IDE mode. No program can change this |
| `ANSWERS READS, IGNORES WRITES: NOT IN IDE MODE?` | memory mode, see [cf-hotplug.md](../cf-hotplug.md#problem-1-only-sandisk-cards-work). Hardware |
| `REGISTER ERRORS ALSO WITH THE SLOW CLOCK: TWO DEVICES ANSWER?` | master and slave drive the bus at the same time, or bad contacts. Look at device 0, too: if it has errors now but not without a card, the card disturbs it |
| `NOT PRESENT, THE OTHER DEVICE ANSWERS FOR IT` | normal without a card. With a card: it does not take part as slave. Try it alone |
| `STAYS BUSY AFTER THE RESET` | the card hangs or needs more than 10 s |
| `PRESENT, BUT IDENTIFY ENDS WITH AN ERROR`, `PRESENT, BUT NO DATA AFTER IDENTIFY` | the program has to ask in another way |
| `WORKS WITH THE SLOW CLOCK, ...` | 15 MHz is too fast for the card. The ROM and the driver could use the slow clock for its registers or data |
| `WORKS, BUT DOES NOT KNOW LBA` | the ROM and the driver would have to use cylinder, head and sector |
| `IDENTIFY WORKS, SECTOR 0 WITH LBA DOES NOT` | the ROM shows the card, but cannot boot from it |
| `THE SAME DEVICE AS DEVICE 0` | the DOM answers as slave, too, or both have the same setting |

The program cannot see everything: a card that the hardware holds in reset and an empty socket can look the same. Therefore the test without a card and the green LED.
