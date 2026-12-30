# Changing the CF card during operation

The IDE bus has an IDE DOM as master and a CF card as slave. Two separate problems (Jens, 2026-12-22 and 2026-12-23):

1. **Only SanDisk cards work** when they are inserted during operation. The Medion card most probably stays in the [wrong mode](#problem-1-only-sandisk-cards-work).
   Cisco and no-name cards never work, also not from power-on: they work, but [the DOM covers their status with 00](#cisco-and-no-name-cards).
2. **The master gets read errors under MUTOS after the CF card was changed**, and only a reset helps. Seen with a SanDisk card that works.
   A [bug in the driver](#problem-2-read-errors-of-the-master) was the first explanation, a measurement of 2026-12-24 speaks against it. Open, can be tested without changing anything.

## Present circuit

[Sketch](../pics/sketch-cf-slave-reset.jpg) of the CF adapter, explained by Jens in `CF_Reset_Action.txt` (written 2022-12-27, received 2026-12-23). His observation: a CF card only works after insertion if `/RESET` is active at that time.

| | No card | Card inserted |
|---|---|---|
| Detect contact | open | connected to GND through the card |
| Transistor (NPN) | on: base current through the yellow LED and 4.7 kΩ | off |
| `/RESET` of the slave | Low | High through 10 kΩ |
| `/RESET` of the master | not affected, the diode blocks | not affected |
| Reset from the A7100 | | passes the diode and also resets the slave |

LEDs on the adapter: **red** = the adapter has power, **yellow** = card inserted (very dim without a card), **green** = the card is active, so it was reset correctly after insertion.

**Yellow very dim although a card is inserted, green off, and the DOM does not answer either:** look at the 5 V supply (CN4 of the piggyback board and its cable) first. This was the picture on 2026-12-26, when the +5 V wire was broken at the connector. The red LED was on all the same,
probably fed by the signal lines [guess]. See [IDE failure](../rom/v30ide/README.md#ide-failure-after-the-change-of-the-eproms).

| Card | Inserted during operation |
|---|---|
| SanDisk Extreme III, 1 GB | works, green LED on. The master was not tested with it |
| SanDisk 128 MB, older and slow | works. **The read errors of the master were seen with this card** |
| Medion, 32 MB | not reset correctly. Works only if it is inserted very quickly or before power-on |
| Cisco Systems, 32 MB, and no-name cards from China | do not work, also not when they are present before power-on: they were never recognised on this machine |

**Compared with the sketch and the CF specification:**

- The polarity of transistor and diode is right, the reset works as described. In the text of Jens an "open" transistor conducts and a "closed" one blocks (German usage), the table above avoids the words.
- The text says that the card connects `/CD1` and `/CD2` to GND. The sketch uses only `/CD2` (pin 25). `/CD1` (pin 26) is at the other end of the connector, so a tilted card can end the reset before all contacts are closed [conclusion].
- There is no delay: the reset ends at the moment when the detect contact closes. Between supply and detect contact the card travels 1.5 mm. That is 15–150 ms at 10–100 mm/s, a few ms at a fast push (estimated).

## Problem 1: only SanDisk cards work

Documented:

- A CF card enters True IDE mode only if `-OE` (pin 9) is grounded while its supply is switched on. The SanDisk manual, section 3.7.1, says that **removing and
  reinserting the card with the power on puts it into PC Card ATA mode**, and that the socket must be power cycled with the card inserted to get back
  ([SanDisk manual](https://www.farnell.com/datasheets/39782.pdf)).
- **A card may do more than this:** the data sheet of [Transcend](https://tw.transcend-info.com/products/images/modelpic/701/No3147_20150916_Datasheet_CF220I%20v1.2.pdf) lists as optional that a card determines its mode
  again after a transition on the `RESET` pin, or when `-OE` stays Low for a long time.
- In the PC Card modes `RESET` is active High. Only a pin that is High or open from power-up on does not hold the card in reset (same sources, pin 41).
- The power contacts are longer (5.0 mm) than the signal contacts (4.25 mm) and the detect contacts (3.5 mm)
  ([CF specification 2.0](https://engineering.purdue.edu/ece477/Archive/2004/Spring/S04-Grp07/documentation/cfspc2_0_compact_flash.pdf)).

Conclusions, not measured:

1. When a card is inserted, it has power before `-OE` touches GND, sees `-OE` as open and starts in memory mode.
2. The adapter holds `RESET` Low during insertion and lets it go High afterwards. For a card in memory mode this is the *start* of a reset.
3. A card with the option above now looks at `-OE` again, finds it Low and changes to True IDE mode. There a High level means "no reset", and the card runs. The SanDisk cards behave like this, although their manual does not mention it.
4. A card without the option stays in memory mode and in permanent reset: green LED off, no function. This fits the **Medion card**: inserted slowly it fails, inserted quickly or before power-on it finds `-OE` Low in time and works.

So the Medion card does not have to violate the specification. It only lacks an option that this circuit needs. Switching the supply of the socket would help here, see the [proposal](#proposal-for-the-present-adapter).

### Cisco and no-name cards

They have another problem: neither MUTOS nor the [new ROM](../rom/v30ide/README.md) recognises them (`NOT READY`), also if they are inserted before power-on. Measured with the [CF test floppy](../../floppy-images/src/cf-test/README.md#results-on-the-machine-version-10) on 2026-12-24:

- Both cards are in IDE mode as slave after power-on, the no-name card also when it is inserted during operation. Their registers work without an error at 3.69 and at 15 MHz. **Only the status always reads 00**, so every program thinks that there is no card.
- **The cards work:** read without looking at the status, both give a valid identification and sector 0 ([version 1.1](../../floppy-images/src/cf-test/README.md#results-on-the-machine-version-11)).
- Without a card the DOM answers the status of the slave with 00. It does the same when these cards are present, because it does not know about them. ATA-3 describes this answer for a master that found no slave.
- Excluded: the clock of 15 MHz, no IDE mode, LBA, the short cable, a slow start of the cards (a second hardware reset changes nothing).
- The Cisco card inserted during operation has the problem of the Medion card in addition.

**A program cannot repair this**, neither the ROM nor the driver: it could only read without the status, with fixed waiting times and without seeing errors. The Cisco card was once still busy after 200 ms and gave wrong data. So the ROM stays as it is.

| Solution | Assessment |
|---|---|
| **Use SanDisk cards** | works today, recommended for the present machine |
| Follow DASP (pin 39 of the IDE connector, pin 45 of the CF socket) and PDIAG (pin 34, CF pin 46) from the DOM to the adapter with an ohmmeter | cheap. If a line is open, connecting it can make the no-name card visible. Not the Cisco card, if the LED shows DASP: it gives no signal |
| Another DOM, or a CF card as master | can help, cannot be predicted |
| DOM and CF card on [separate channels](#proposal-for-the-reimplementation) | removes the cause for every card |

## Problem 2: read errors of the master

**First explanation: the driver waits for the wrong device** ([review, point 1](mutos-ide-driver.md#serious)). The wrong mode is not the cause here, because the 128 MB SanDisk card works after insertion.

1. The last access before the change goes to the CF card, for example the cache flush when it is unmounted. Both devices now have "slave" in their select register.
2. The new card, or the same card inserted again, starts with "master" in its register. Now the master waits to be selected, and the slave does, too: nobody drives the bus.
3. Before the driver selects a device, it waits until BSY and DRQ are 0. If DD7 or DD3 floats High, this ends with a time-out, and the driver gives up **before** it selects the master. The same happens at every further access.

Tried again on 2026-12-23 with the unchanged driver and a model of two IDE devices on a PC:

| Last access before the change | Bus floats High | Read from the master | Open the CF card |
|---|---|---|---|
| CF card | yes | I/O error, every time until a reset | fails |
| CF card | no, keeps the last status | works | works |
| master | yes or no | works | works |

That is what Jens saw. The open data lines have no pull-down, neither on the board nor on the ZVE.

**New finding of 2026-12-24 that speaks against this explanation:** without a card the DOM drives the status of the slave with 00 ([test floppy](../../floppy-images/src/cf-test/README.md#results-on-the-machine-version-10)). So the bus does not float in step 3, the driver sees "not busy" and can select the master.
The bug in the driver is real, but it may not be the cause here. The [tests](#tests) below stay useful, and the other causes become more probable.

Other causes:

- **Voltage dip** of the +5 V when the card is inserted (its capacitors are charged from the supply of the DOM). The DOM could hang until the next power-on.
- **Disturbed strobes** while the contacts touch: a false `/DIOW` pulse is a write to the master.
- **A card in the wrong mode drives the bus.** `-OE` is at GND, and `-CE1` = `/CS1FX` goes Low for every access to a command register, also for the master. In memory mode the card then drives D0–D7 (SanDisk manual,
  table 3-15), unless its permanent reset prevents it. Possible only with cards that stay in this mode.
- The diode raises the Low level of the slave `/RESET` by its forward voltage. With a silicon diode it is about 1 V, above the TTL limit of 0.8 V. A Schottky diode would be better. This affects only the reset from the A7100.

**Not solved by any of this:** old data in the buffer cache after a change of the card, also when the *same* card comes back with new data from the PC ([review, point 3](mutos-ide-driver.md#serious)).

## Tests

| Test | Meaning |
|---|---|
| [CF test floppy](../../floppy-images/src/cf-test/README.md) with every card, inserted during operation and before power-on | done with version 1.0, see [results](../../floppy-images/src/cf-test/README.md#results-on-the-machine-version-10). and [1.1](../../floppy-images/src/cf-test/README.md#results-on-the-machine-version-11) |
| **Without any change:** unmount the CF card, then read something from the master that is not in the cache (for example from its raw device), then change the card | no read errors: the driver was the cause. It is also a workaround |
| Look at the error message. The driver reports error code 1 for a time-out, and the status with 2 in the low byte for an error from the device | 1, after a noticeable delay: fits the driver. Another code: the DOM itself reports an error |
| After the failure, use the soft reset (pulse on `/IDERESET`), power stays on | works again: fits the driver. Still broken: the DOM hangs, for example after a voltage dip |
| Change the driver so that it selects the device before it waits, then change the card | master keeps working: the driver was the cause |
| Insert the Medion card slowly during operation, then switch only the supply of the CF socket off and on | works: proves the wrong mode |
| Oscilloscope on +5 V at the DOM while a card is inserted | dip below 4.5 V: supports the voltage dip |

## Proposal for the present adapter

Switch the supply of the CF socket with a P-channel MOSFET: on only when `/CD1` and `/CD2` are both Low for about 100 ms, with a slow rise. `-OE` stays at GND, and `/RESET` stays Low until
the supply is stable. An unpowered card can still load the bus through its protection diodes, so data, address and strobes of the card need bus switches that isolate when the card is off.
Without them, change the card only while the driver does not access the master.

## Proposal for the reimplementation

1. Give the CF card its **own IDE channel**: own data buffers, `/CS`, strobes and reset. The master cannot be disturbed then. In a CPLD this costs mainly pins.
   - **It also solves the problem of the Cisco and no-name cards:** DOM and CF card are both master and alone on their channel. Nobody answers for the other, and DASP and PDIAG do not matter.
   - Smallest version: the address and data lines behind one set of buffers per channel, and a second pair of `/CS` at a free I/O address. The strobes of a channel are only active when it is addressed.
   - Cost: ROM and driver need a second base address instead of the slave bit, and 10 kΩ pull-down at DD7 of each channel, so that an empty socket is not "busy" for ever.
   - Two CF cards or two DOMs on one channel would keep the risk, so the DOM should not simply be replaced by a second CF card at the same cable.
   - **Place** (Jens, 2026-12-24: today the DOM is clamped directly to the CF adapter because there is no more room): a connector for the DOM on the board, and the CF socket directly at the edge of the board, or on a small adapter with its own flat cable (ATA allows up to 46 cm).
2. Switch the supply of the socket as above. Sequence in the CPLD: detect, wait, supply on, wait, reset off, buffers on.
3. A register with card present, card changed and power on/off for the driver, if possible with an interrupt. Pull-downs at DD7 (BSY) and DD3 (DRQ).
4. Driver: invalidate the buffer cache of the card, unmount and write back before removal, a time limit for BSY, and IDENTIFY DEVICE after each change.

In the [plan with a Raspberry Pi as the CPU](../../A7100_RASPI/plan.md) (decided on 2026-12-27) the DOM becomes an image and the CF card goes into a USB card reader. DOM and CF card then only meet in the emulated IDE controller, so the problems above should not appear there. What this means for changing the card with the present MUTOS driver: [changing the card under MUTOS](../../A7100_RASPI/plan.md#changing-the-card-under-mutos).
