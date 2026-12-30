# Test floppy for CF cards

Finds out why some CF cards are not recognised as slave beside the DOM. Requested by Jens on 2026-12-24: the new ROM reports `NOT READY` for his Cisco card, also if it is inserted before power-on, and this shall be solved before the EPROMs are changed.

**State (2026-12-24): done. Versions [1.0](#results-on-the-machine-version-10) and [1.1](#results-on-the-machine-version-11) ran on the machine. Result: the Cisco and the no-name card work, but the DOM (master) covers their status. No ROM can change this.** Version 1.1 passes 21 cases in the simulation. Background: [cf-hotplug.md](../../../A7100_V30IDE/docs/cf-hotplug.md).

| File | Content |
|---|---|
| [`cftest.asm`](cftest.asm) | source for as86 (Ubuntu package `bin86`) |
| [`cftest.bin`](cftest.bin) | the program |
| [`build.sh`](build.sh) | makes `cftest.bin` and the floppy image `cftest.img` (653312 bytes); the finished image is in [`floppy-images/`](../../README.md) |
| [`test_cftest.py`](test_cftest.py) | runs it in the [fast simulation](../../../A7100_V30IDE/sim/README.md#fast-simulation-emuc) with good, missing and faulty cards |

**It only reads.** The commands are IDENTIFY DEVICE, READ SECTORS (sector 0) and EXECUTE DEVICE DIAGNOSTIC. It works with the ROM V1.1 (with the 1 MiB card from the monitor: `B :F3:`) and with the new ROM.

## Use

1. Put the image into the Gotek and boot it (`B :F3:`).
2. The last line shows all the time what both devices answer. Insert and remove cards only while the menu is on the screen.
3. A key starts the test. The letter only sets the title of the result: `C` Cisco, `N` no-name (MemoryPartner), `M` Medion, `S` SanDisk, `0` no card, RETURN another card. `E` goes back to the monitor.
   `R` resets the whole computer by program (PA5), and with it the DOM and the card, without switching the power off. The computer starts again, boot the floppy again.
4. A test takes a few seconds, up to a minute if a card does not answer. The result fits on one screen, a photo is enough. Note if the green LED of the adapter is on.

Test with version 1.1 (done, the second row of the table is what happened):

1. Power on with the card inserted, boot the floppy, test the card, photo.
2. Leave the card inserted, press `R`, boot the floppy again, test again, photo.

| Result | Conclusion |
|---|---|
| step 1 `CARD WORKS, BUT DEVICE 0 COVERS ITS STATUS`, step 2 `WORKS` | the DOM misses the card only at power-on. The ROM could do the second reset itself |
| both times `CARD WORKS, BUT DEVICE 0 COVERS ITS STATUS` | a program can read the card, but the MUTOS driver would still not see it. Hardware: signals DASP and PDIAG between DOM and adapter, or other roles of master and slave |
| step 1 `STATUS 00: REGISTERS WORK, BUT NO DATA AFTER IDENTIFY` | the card does not execute the command. Then test it without the DOM |

## What the screen shows

Example from the simulation, a card whose status is covered by the DOM:

```
=== TEST 1: CISCO ===
                ST AS ER SC SN CL CH DH
BEFORE RESET 0: 50 50 01 01 01 00 00 A0  ID: KINGSTON-SIM MASTER 128MB
BEFORE RESET 1: 00 00 01 01 01 00 00 B0  ID: ST 00 ER 00
AFTER RESET  0: 50 50 01 01 01 00 00 A0  READY AFTER 9 MS
AFTER RESET  1: 00 00 01 01 01 00 00 B0  READY AFTER 43 MS
DEVICE 0: BUS 00>50 FF>50, REGISTER ERRORS OF 1024: SLOW 0, FAST 0
  IDENTIFY: SLOW OK AFTER 0 MS, FAST 0 WRONG OF 5120
  KINGSTON-SIM MASTER 128MB, FW , 124 MIB, W0=848A W49=0200 W53=0000
  SECTOR 0: LBA SLOW OK 0000, FAST OK 0000, CHS SLOW OK 0000
DEVICE 1: BUS 00>00 FF>00, REGISTER ERRORS OF 1024: SLOW 0, FAST 0
  IDENTIFY: SLOW ST 00 ER 00 AFTER 426 MS, BLIND OK, FAST 0 WRONG OF 5120
  CF CARD-SIM SLAVE 512MB, FW , 488 MIB, W0=848A W49=0200 W53=0000
  SECTOR 0: LBA SLOW OK 0000, FAST OK 0000, CHS SLOW OK 0000
DIAGNOSTIC (ER 01 = GOOD): 0: ST 50 ER 01, 1: ST 00 ER 01
>>> 0: WORKS
>>> 1: CARD WORKS, BUT DEVICE 0 COVERS ITS STATUS: NOT SEEN AT RESET
```

Device 0 is the master (DOM), 1 the slave (CF card). SLOW = 3.69 MHz, FAST = 15 MHz.

| Text | Meaning |
|---|---|
| ST AS ER SC SN CL CH DH | the registers status, alternate status (since 1.1), error, sector count, sector number, cylinder low and high, device/head, hexadecimal. After a reset a good device shows `50 50 01 01 01 00 00` |
| BEFORE RESET | registers and IDENTIFY without a reset by this program |
| AFTER RESET | registers after a software reset (`SRST`) and the time until the device was ready, at the latest: the time for the line before is included for device 1. The limit is 10 s |
| BUS 00>.. FF>.. | the status after 00 and after FF was written to another register. `00>00 FF>FF`: nobody drives the data lines, they keep the last value |
| REGISTER ERRORS | 4 registers are written and read back 256 times |
| IDENTIFY | slow: once, with the time until the data are ready. Fast: 20 times, compared with the slow one |
| BLIND | the status is 00 all the time, so the program sends the command, waits 200 ms and reads 256 words without looking at the status. `BLIND OK`: the words are a valid identification. The tests after it are done in the same way. **For a sector `OK` then only means that 256 words were read: compare the sums** |
| `ST .. ER ..` instead of `OK` | no data; status and error register at the end of the command |
| FW, W0, W49, W53 | firmware and words of the identification. W49 bit 9 (0200) = LBA |
| SECTOR 0 | sum of the words of the first sector, read with LBA at both clocks and as cylinder 0, head 0, sector 1. All three have to be equal |
| DIAGNOSTIC | self test of both devices. `ER 81` from device 0 = it got no answer from device 1 |

| Result `>>>` | Conclusion, and what a program could do |
|---|---|
| `WORKS` | the card is good here. Then the ROM asks at the wrong time or in another way, compare BEFORE and AFTER RESET |
| `NO ANSWER, THE STATUS IS ALWAYS FF`, `NO ANSWER, THE DATA LINES ARE OPEN` | the card does not take part in the bus: held in reset, no supply, or not in IDE mode. No program can change this |
| `ANSWERS READS, IGNORES WRITES: NOT IN IDE MODE?` | memory mode, see [cf-hotplug.md](../../../A7100_V30IDE/docs/cf-hotplug.md#problem-1-only-sandisk-cards-work). Hardware |
| `REGISTER ERRORS ALSO WITH THE SLOW CLOCK: TWO DEVICES ANSWER?` | master and slave drive the bus at the same time, or bad contacts. Look at device 0, too: if it has errors now but not without a card, the card disturbs it |
| `NO CARD, OR IT DOES NOT ANSWER` | normal without a card: the DOM answers the status with 00, the other registers show the last value on the bus |
| `ALL REGISTERS 80 (BUSY): THE CARD IS IN RESET OR HANGS` | wrong mode after insertion, see [cf-hotplug.md](../../../A7100_V30IDE/docs/cf-hotplug.md#problem-1-only-sandisk-cards-work). Hardware |
| `CARD WORKS, BUT DEVICE 0 COVERS ITS STATUS: NOT SEEN AT RESET` | the card can be read, only its status is 00. Try `R` |
| `STATUS 00: REGISTERS WORK, BUT NO DATA AFTER IDENTIFY` | the card is in IDE mode, but gives no data |
| `STAYS BUSY AFTER THE RESET` | the card hangs or needs more than 10 s |
| `PRESENT, BUT IDENTIFY ENDS WITH AN ERROR`, `PRESENT, BUT NO DATA AFTER IDENTIFY` | the program has to ask in another way |
| `WORKS WITH THE SLOW CLOCK, ...` | 15 MHz is too fast for the card. The ROM and the driver could use the slow clock for its registers or data |
| `WORKS, BUT DOES NOT KNOW LBA` | the ROM and the driver would have to use cylinder, head and sector |
| `IDENTIFY WORKS, SECTOR 0 WITH LBA DOES NOT` | the ROM shows the card, but cannot boot from it |
| `THE SAME DEVICE AS DEVICE 0` | the DOM answers as slave, too, or both have the same setting |

The program cannot see everything: a card that the hardware holds in reset and an empty socket can look the same. Therefore the test without a card and the green LED.

## Results on the machine (version 1.0)

Jens, 2026-12-24, seven photos. The DOM (`PQI IDE DiskOnModule`, firmware 060729DA, 125 MiB) worked in every test without an error at both clocks. The LED is the green one of the adapter.

| Card (device 1) | Status | Other registers | Register errors slow / fast | IDENTIFY | LED |
|---|---|---|---|---|---|
| none | 00 | 00, open: the last value on the bus | 1022 / 907 | ST 00 ER 00 | off |
| SanDisk 128 MB (SDCFH-128, firmware HDB 2.06), inserted during operation | **50** | 01 01 01 00 00 B0 | 0 / 0 | **good, 0 wrong words, sector 0 good at 15 MHz** | on, off after the test |
| No-name, inserted during operation | **00** | 01 01 01 00 00 B0 | **0 / 0** | ST 00 ER 01 | on, off after the test |
| No-name, present at power-on | **00** | 01 01 01 00 00 B0 | **0 / 0** | ST 00 ER 01 | on |
| Cisco, present at power-on | **00** | 01 01 01 00 00 B0 | **0 / 0** | ST 00 ER 00 | off |
| Cisco, inserted during operation | 00 | all 80, writes ignored | 1020 / 1020 | ST 00 ER 80 | off |
| Medion, inserted during operation | 00 | 01 01 01 00 00 A0, writes ignored | 1020 / 1020 | ST 00 ER 01 | off |

What follows:

1. **15 MHz is not the cause.** The registers of the Cisco and the no-name card have no error at either clock, and the status is 00 at the slow clock, too.
2. **The Cisco card (present at power-on) and the no-name card (always) are in IDE mode as slave.** They accept writes and show the slave bit (B0). Only the status is 00. The ROM and the MUTOS driver look at the status first, so both say that there is no card.
3. The status is 00 without a card, too, also after FF was on the bus. So the DOM drives it. ATA-3 describes this: a device 0 that has found no device 1 answers its status with 00. It looks for device 1
   with the signal DASP at power-on and at a hardware reset, not at a software reset ([ATA-3, section 9](https://www.pjrc.com/docs/specs/disk/ata3r6_9.html)).
4. **Most probable [not proven]: the DOM has not seen these cards and covers their status with 00.** Against a simple form of this: the SanDisk card shows 50 although it was inserted later, without a hardware reset. Either it drives the bus more strongly than the DOM, or the DOM recognises it in another way. Not excluded: the cards report 00 themselves. Version 1.1 decided this: the DOM does it, see below.
5. Cisco and Medion inserted during operation are in the wrong mode (Cisco: all registers show "busy", as in a permanent reset). This is the known problem of the adapter, no program can change it.
6. The green LED is on after a reset and off after the first commands. That is how DASP behaves in the specification [guess, the wiring of the LED is not checked]. The Cisco card never turns it on.

## Results on the machine (version 1.1)

Jens, 2026-12-24, six photos: each card present at power-on, then again after `R` (hardware reset). **Both runs gave the same result with every card.** The DOM had no error.

| Card (device 1) | Status | IDENTIFY | Sector 0: LBA slow / LBA fast / CHS slow | Green LED: before / after the test |
|---|---|---|---|---|
| SanDisk 128 MB | 50 | good: SanDisk SDCFH-128, 122 MiB | B510 / B510 / B510 | on / off |
| No-name | **00** | good without the status: Hitachi XXM2.3.0, firmware Rev 3.00, 30 MiB, LBA | 7590 / 7590 / 7590 | on / off |
| Cisco | **00** | good without the status: STI Flash 7.4.0, firmware 02-10-06, 30 MiB, LBA | AD2B / **D000** / AD2B | off / off |

IDENTIFY at 15 MHz: 0 wrong words of 5120 with all three cards. The LED was the same before and after the restart.

What follows:

1. **The cards work, the DOM covers their status.** A card that executes commands and gives right data has a real status, but the bus shows 00, as with an empty socket.
2. The Cisco card even shows its status in another place: the sum D000 results if all 256 words have the low byte D0, and D0 is the status "busy" (BSY, DRDY, DSC). So this card was still busy after 200 ms and answered with its status,
   while the status register read 00 [conclusion from the sum, the words were not printed]. Why it takes longer at 15 MHz is not known. A program that polls the status would simply wait.
3. **A second hardware reset does not help.** The DOM does not see the cards then either, although they have been running for a long time.
4. The LED tells why, if it hangs on DASP [guess, not checked]: the no-name card gives the signal just like the SanDisk card, so DASP does not reach the DOM or the DOM ignores it. The Cisco card does not give it at all.
5. Why SanDisk works: most probably the DOM covers its status, too, and the SanDisk card drives the bus more strongly. This fits its insertion during operation: the status was right at once, without a hardware reset of the DOM [not proven, an oscilloscope on DD6 would show it].
6. **The short cable (about 2 cm) between DOM and adapter is not the cause.** Data and registers have no errors, and a short cable is good for the signals.
