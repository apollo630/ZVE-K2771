# Changing the CF card during operation

Problem (Jens, 2026-12-22): the IDE bus has an IDE DOM as master and a CF card as slave. When the CF card is changed under MUTOS, the **master** gets into
trouble, too, and only a power-on reset helps.

## Present circuit

[Sketch](pics/sketch-cf-slave-reset.jpg) of the CF adapter, explained by Jens in `CF_Reset_Action.txt` (written 2022-12-27, received 2026-12-23). His observation: a CF card only works after insertion if `/RESET` is active at that time.

| | No card | Card inserted |
|---|---|---|
| Detect contact | open | connected to GND through the card |
| Transistor (NPN) | on: base current through the yellow LED and 4.7 kΩ | off |
| `/RESET` of the slave | Low | High through 10 kΩ |
| `/RESET` of the master | not affected, the diode blocks | not affected |
| Reset from the A7100 | | passes the diode and also resets the slave |

LEDs on the adapter: **red** = the adapter has power, **yellow** = card inserted (very dim without a card), **green** = the card is active, so it was reset correctly after insertion.

| Card | After insertion |
|---|---|
| SanDisk Extreme III, 1 GB | works, green LED on |
| Medion, 32 MB | is not reset correctly. Works only if it is inserted very quickly or before power-on |

**Compared with the sketch and the CF specification:**

- The polarity of transistor and diode is right, the reset works as described. In the text of Jens an "open" transistor conducts and a "closed" one blocks (German usage), the table above avoids the words.
- The text says that the card connects `/CD1` and `/CD2` to GND. The sketch uses only `/CD2` (pin 25). `/CD1` (pin 26) is at the other end of the connector, so a tilted card can end the reset before all contacts are closed [conclusion].
- There is no delay: the reset ends at the moment when the detect contact closes. Between supply and detect contact the card travels 1.5 mm. That is 15–150 ms at 10–100 mm/s, a few ms at a fast push (estimated).

## Possible cause: the new card starts in the wrong mode

Documented:

- A CF card enters True IDE mode only if `-OE` (pin 9) is grounded while its supply is switched on. The SanDisk manual, section 3.7.1, says that **removing and
  reinserting the card with the power on puts it into PC Card ATA mode**, and that the socket must be power cycled with the card inserted to get back
  ([SanDisk manual](https://www.farnell.com/datasheets/39782.pdf)). [Transcend](https://tw.transcend-info.com/products/images/modelpic/701/No3147_20150916_Datasheet_CF220I%20v1.2.pdf) describes the same rule and an
  optional detection at other times, so cards can differ.
- The power contacts are longer (5.0 mm) than the signal contacts (4.25 mm) and the detect contacts (3.5 mm)
  ([CF specification 2.0](https://engineering.purdue.edu/ece477/Archive/2004/Spring/S04-Grp07/documentation/cfspc2_0_compact_flash.pdf)).
- In memory mode the card drives D0–D7 while `-CE1` and `-OE` are Low (SanDisk manual, table 3-15). `RESET` is active High in this mode.

Conclusions, not measured:

1. When a card is inserted, it has power before `-OE` touches GND, sees `-OE` as open and starts in memory mode.
2. The adapter keeps `-OE` at GND, and `-CE1` is `/CS1FX`, which goes Low for **every** access to a command register, also for the master. So the card drives the data bus
   all the time, also while the host writes to the master. The master receives wrong commands. Wrong data on the master cannot be excluded.
3. A pulse on `/RESET` cannot repair this. Only switching the supply can. This fits the observation "only POR helps".

**New on 2026-12-23, from the notes about the two cards:**

- *For it:* the Medion card behaves as the rule predicts. Inserted slowly, it has power long before `-OE` is grounded. Inserted quickly or before power-on, it finds `-OE` Low in time.
- *Against point 2:* in memory mode `RESET` is active High. The adapter holds this pin Low during insertion (no reset) and High afterwards, so a card in memory mode stays in **permanent reset**. The green LED stays off.
  Whether such a card still drives the bus is not documented. If not, it cannot disturb the master.
- *The SanDisk card* reports with the green LED that it runs. If the master fails with this card, too, the wrong mode is not the cause, and the [driver](#other-possible-causes) becomes the first suspect.

**Open question for Jens: with which card did the master fail, and was the green LED on?**

## Other possible causes

- **Voltage dip** of the +5 V when the card is inserted (its capacitors are charged from the supply of the DOM). The DOM could hang until the next power-on.
- **Disturbed strobes** while the contacts touch: a false `/DIOW` pulse is a write to the master.
- **The driver waits for the slave.** Found in the source on 2026-12-22 and the cheapest thing to try: before the driver selects the master, it waits for the status of the device used last. If that was the CF card
  and it is gone, nobody drives the bus. If DD7 floats High, the master is never selected again, also not with a new card; only a reset helps.
  This explains the observation without any electrical fault. A change of a few lines avoids it: [driver review, point 1](mutos-ide-driver.md#serious). There is no pull-down at DD7. The master answers for a missing
  slave only if it did not find one at the last reset ([ATA-3](https://www.pjrc.com/docs/specs/disk/ata3r6_9.html)).
- The diode raises the Low level of the slave `/RESET` by its forward voltage. With a silicon diode it is about 1 V, above the TTL limit of 0.8 V. A Schottky diode would be better.

## Tests

| Test | Meaning |
|---|---|
| Change the driver so that it selects the device before it waits, then change the card | master keeps working: the driver was the cause |
| After the failure, use the soft reset (pulse on `/IDERESET`), power stays on | still broken: supports the wrong mode, or a DOM hanging after a voltage dip |
| After the failure, pull the CF card out and use the soft reset | master works again: the card was disturbing the bus |
| Change the card, then switch only the supply of the CF socket off and on | works: proves the wrong mode |
| Oscilloscope on +5 V at the DOM while a card is inserted | dip below 4.5 V: supports the second cause |

## Proposal for the present adapter

Switch the supply of the CF socket with a P-channel MOSFET: on only when `/CD1` and `/CD2` are both Low for about 100 ms, with a slow rise. `-OE` stays at GND, and `/RESET` stays Low until
the supply is stable. An unpowered card can still load the bus through its protection diodes, so data, address and strobes of the card need bus switches that isolate when the card is off.
Without them, change the card only while the driver does not access the master.

## Proposal for the reimplementation

1. Give the CF card its **own IDE channel**: own data buffers, `/CS`, strobes and reset. The master cannot be disturbed then. In a CPLD this costs mainly pins.
2. Switch the supply of the socket as above. Sequence in the CPLD: detect, wait, supply on, wait, reset off, buffers on.
3. A register with card present, card changed and power on/off for the driver, if possible with an interrupt. Pull-down at DD7.
4. Driver: invalidate the buffer cache of the card, unmount and write back before removal, a time limit for BSY, and IDENTIFY DEVICE after each change.

With a Raspberry Pi as the CPU the disks are images or USB devices, and the problem does not exist on the bus.
