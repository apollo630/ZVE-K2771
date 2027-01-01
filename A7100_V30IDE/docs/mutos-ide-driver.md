# IDE driver for MUTOS 1700: review

MUTOS 1700 has no IDE support of its own. Its own hard disk support came with the A7150 and uses the controller card AFP K5172, which is connected to the KES like the AFS. The driver was written by Jens together with the V30IDE piggyback board.

**The driver source is not in this repository** (decision of Jens, 2026-12-22). This page only records how it works and the bugs we found. They are documented, not fixed (same decision). Speed, and what a driver with interrupts has to observe: [possible improvements](mutos-improvements.md).

Reviewed files, received on 2026-12-22: `v30ide.c` and `v30ide.h` (the driver: `/dev/hd` = master, IDE DOM; `/dev/cf` = slave, CF card; four primary partitions each) and the parts of Jens in the kernel
files `c.c` (device tables, root and swap device), `genio.c` (device names) and `mch.c` (sector transfer `_hdio`, CPU detection `_isNEC`, `_haltcpu` with clock switching, reboot and power off).

## How it works

- Polling without interrupts, LBA28. The V30 instructions `INM` and `OUTM` move 256 words per sector.
- `hdinit` resets both devices, identifies them, and then switches the CPU to 15 MHz. It is the last entry in the table of init routines, so the floppy driver still starts with the slow clock.
- The clock switching agrees with [`clkctrl.pld`](../ide-board/gal/clkctrl.pld) and the schematic: PPI port A bit 4, 0 = fast. `_haltcpu` goes back to the slow clock before the monitor starts.
- Reboot: 30H at port A = slow clock and soft reset ([PA5](zve-changes.md#soft-reset-no-5)) in one step. Power off: PC5 = `SET-DC-OFF`.
- The register addresses E010–E01E and E02C agree with the GAL equations.
- `hdopen` identifies the CF card again at every open, because it could have been changed.

## Review (2026-12-22)

Read completely. Points 1–4 were also reproduced on a PC: the unchanged `v30ide.c`, a small model of two IDE devices, and a buffer cache that works like the one of UNIX V7. We do not have the
buffer cache of MUTOS (`bio.c`), so 2 and 3 depend on the assumption that it does the same. Nothing was tested on the machine.

### Serious

1. **After the CF card is pulled out, the master can be blocked until the next reset.** `hdrw` and `smplCmd` wait for BSY = 0 *before* they select the device. If the CF card was used last, this status comes from a
   device that is gone: nobody drives the bus. If DD7 (BSY) or DD3 (DRQ) floats High, the wait ends with a time-out and the select command for the master is never sent, for every further access.
   A new card does not help: after power-on it has device 0 selected, so neither device answers. This fits the read errors of the master that Jens saw after changing a working SanDisk card, see [cf-hotplug.md](cf-hotplug.md#problem-2-read-errors-of-the-master).
   It happens only if the CF card was used last. `hdclose` flushes the cache of the card, so this is the normal case after an unmount.
   *Proposal:* call `swtchDev()` first, then wait, and set `currUnit = -1` after a time-out. The model then reaches the master and the new card. Pull-downs at DD7 **and** DD3 help, too.
2. **Opening the CF card can lose data of a mounted card.** `hdopen` clears the partition table before it reads the MBR. If `bread` needs a buffer and takes one with delayed data for this card, the write
   finds a partition of size 0 and fails with ENXIO. Nobody sees the error. One open of `/dev/cf…` while the card is mounted is enough.
   *Proposal:* read the MBR first and fill the table afterwards, without a sleep in between; leave the table alone while a partition of the card is open.
3. **After a change of the card, old data can come from the buffer cache.** `bread` returns block 0 of the previous card if it is still in the cache, so the new card gets the old partition table. The same is true for the
   super block and directories at the next `mount`, and written back they damage the new card.
   *Proposal:* `hdclose` or `hdopen` invalidates all buffers of the unit when nothing of it is mounted.

### Medium

4. **Partition numbers 5–7 are not checked.** Minor 5 uses `part[0][5]`, which is `part[1][0]`: a request for the master with the limits of the CF card. Minor 13–15 read behind the array.
   *Proposal:* `if (PART(dev) > NPTE) ENXIO` in `hdopen`.
5. **The mode word for the PPI clears port C.** Every write of 84H or 94H to CE resets all outputs. PC7 = `/NMI-DIS` goes Low, so the **parity NMI is off** after `hdinit`; the interrupt enable of the
   Centronics port (set through PC2) is lost, too, and `lpinit` runs before `hdinit`. The parity does not matter with the SRAM card, but it does with OPS or ZPS. We do not have the printer driver; if it sets the enable bit
   only in `lpinit`, printing with interrupts does not work. *Proposal:* read port C before, and set the bits again afterwards with the bit commands.
6. **Time-outs depend on the CPU clock.** They are loops of 65535 turns: at 15 MHz about 0.2 s in `_hdio` and about 0.5 s in `await` (estimated from clock counts). A CF card that reorganizes its memory
   or a cache flush can take longer. *Proposal:* a nested loop, or the system clock.
7. **No recovery after a time-out.** The device can stay busy or keep DRQ, and all further accesses fail. *Proposal:* reset with SRST, identify, one retry.

### Minor

8. `hdclose` reads the error register also after a time-out. A floating bus with FF looks like "command aborted", and the error is dropped.
9. Reading at the end of a partition gives ENXIO instead of an end of file, so `dd` from the raw device ends with an error.
10. The raw device uses a signed 32-bit byte offset: 2 GiB at most. `snum < 0` is not checked.
11. On a machine with a V30 but without the IDE board, every status access ends with the 10 ms bus time-out. `await` would need about 11 minutes. With an 8086 `_isNEC` prevents this.
12. The `#else` branch for normal byte order in `ident` uses `identDev.sectors`, the field is called `lbasecs`. Not compiled at present.

### Checked and good

- `REP` and `SEG ES` in front of `OUTM`: on the 8086 an interrupt would lose the first prefix. The V30 keeps up to three prefixes and starts again at the first one (NEC V20/V30 user's manual, October 1986).
- 256 sectors as 0, waiting time after the device change and after the last word, wrap of the transfer address, byte order of the partition table, layout of the IDENTIFY block.
