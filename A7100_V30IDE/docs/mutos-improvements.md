# MUTOS 1700: possible improvements of the IDE driver and the kernel

Status (2027-01-01): **collection of findings, nothing is changed.** Changes of MUTOS are planned only after it runs stable on the [Raspberry Pi card](../../A7100_RASPI/plan.md#later-wishes) (after F5) and need the word of Jens. He intends to do the work on the kernel in a repository of its own (2027-01-01). The bugs of the driver are in its [review](mutos-ide-driver.md); this page lists what makes MUTOS faster, and what has to be observed when the driver is changed.

Source code and programs of MUTOS and the source of the driver are not in this repository; here is only a description in words.
Marks: **[S]** measured in the [emulator](../../A7100_RASPI/emulator/README.md) on a PC, **[K]** read in the kernel or the driver, **[C]** conclusion or estimate, not tested.

## How it was measured

MUTOS 1700 from the image of the DOM, V30 at 15 MHz, recorded for 80 s with 80,000 samples of the call stack: the C compiler translates a program in the background, meanwhile `ls -lR /usr` with `sort`, `ctags` and small programs. **39 % of the time is spent in the kernel** [S]. The percentages below are shares of the whole time. They belong to this workload; another one has other values. An improvement can save at most the share that is given.

## Kernel

Roughly in the order of the expected benefit:

| No. | Finding | Share [S] | Possible improvement [C] |
|---|---|---|---|
| K1 | **Search for path names.** For each entry of a directory the kernel first copies all 16 bytes of the entry into a buffer, byte by byte in C, and compares it afterwards [K] | 18.0 % for the whole search, of it 5.7 % for the copy and 4.1 % for the loop around it | compare directly in the block buffer and go on at the first different character; then hardly anything has to be copied. Smaller step: copy with `REP MOVSW` |
| K2 | **Search for an inode in the memory** goes through the whole table of 120 entries whenever the inode is not found earlier [K] | 3.5 % | hash table with short chains |
| K3 | **Same path again and again:** `ls -l` asks for each file with its whole path, so every directory of the path is searched again | part of K1 and K2 | small table of the names found last; has to be cleared for delete, rename and unmount, therefore only after K1 and K2 |
| K4 | **Entry and distribution of the system calls:** 332 per second, 70 % of them only set the position in a file | 4.2 % for the distribution alone | rather in the programs: ask for the position in the C library without a system call |
| K5 | **Only 20 block buffers** of 1 KB [K] | the search in the list takes 2.5 %, disk accesses 3.1 % | about 10 KB are free in the data segment of the kernel, so up to 8 or 9 more fit. More buffers need a place outside of the segment, a larger change |
| K6 | **Transfers with an odd address or length** are done byte by byte, each with its own call; the fast copy routine refuses odd values [K] | 1.2 % | not necessary on the 8086 and V30: allow odd values in the fast routine, move the last byte singly |
| K7 | **Mask of the PIC:** every change of the priority reads and writes the port. 188,000 writes and 137,000 reads in 80 s | 0.5 % at 15 MHz for all ports, 5.8 % at 200 MHz with assumed 1.1 µs per access | keep the mask in the memory and read it there; no write if nothing changes. Or the emulator answers the reads, without a change of MUTOS |
| K8 | **Every entry into the kernel reads the in-service register of the PIC and does not use the value** [K]: 31,000 accesses in 80 s | a part of K7, about 8 % of all port accesses | leave it out |
| K9 | **Change of the process:** the area of 2 KB of the old process is copied out and that of the new one in, 1.7 ms at 15 MHz for the whole change | 1.1 % for the copies | part of the design, not worthwhile here. Becomes important with many changes, for example with pipes |
| K10 | **Clearing a block** is a loop in C [K] | 0.7 % | `REP STOSW` |

K1, K2, K6, K8 and K10 are small changes in one place each. For most of them the sources of the kernel are needed, we have only the machine-dependent part. Without them only single routines could be replaced in the finished kernel, for example the copy of K1 and the loop of K10.

### Programs and C library

- **Date:** `ls -l` calculates the date of each file with a loop over all years since 1970. This takes 19 % of the time of `ls` [S]. A calculation without the loop, or remembering the last year, would save most of it.
- **Shared TEXT:** `ls`, `sort`, `expr`, `cc` and `dd` are linked without it [K]. Each start loads the code again, and two copies of `sort` need the memory twice.
- **`ctags`** asks for its position in the file for each line (see K4).

## IDE driver

At 15 MHz the driver is not the bottleneck: registers, status, waiting and copying together take **3.1 % of the time** in this workload [S]. For large reads the copy loop sets the speed, 1.8 MByte/s ([measured at the machine](../../docs/project-notes.md)); each word needs 11 clocks, 3 of them are wait states of the memory.

| No. | Finding | Importance | Possible improvement [C] |
|---|---|---|---|
| D1 | **The CPU waits in a loop until the device is ready.** Share of the busy time: 1 % at 15 MHz, 7 % at 100 MHz, 13 % at 200 MHz, with an assumed device that needs 0.42 ms per command [S] | only for the fast emulation, above all for writes | [interrupt at IR4](../../A7100_RASPI/interfaces.md#interrupt-of-the-ide-devices-possible-later); decision after the real times are measured (B5) |
| D2 | **Reading ahead does not overlap.** The kernel orders the next block in advance, but the driver returns only when it has been read [K] | small at 15 MHz | with interrupts the program goes on meanwhile |
| D3 | **Each block of 1 KB is a command of its own** with two sectors: 2,078 commands in 80 s [S] | registers and status take 1.3 % | join neighbouring blocks, only with a queue as in D1 |
| D4 | **Every command switches the interrupt of the device off again** [K] | one port access | once after the reset is enough, see below |
| D5 | The 12 [bugs and weak points of the review](mutos-ide-driver.md#review-2026-12-22), above all points 1 to 3 around the change of the CF card | correct data is more important than speed | before any improvement of the speed |

### If the driver gets interrupts

- **Short waiting first:** look at the status for a short time, sleep only if the device is still busy. At 15 MHz a change of the process (1.7 ms) takes longer than the whole command.
- **Queue and lock:** order, selected device and sector count are in one common variable, which today is safe because nothing else runs during a transfer [K]. Opening and closing the CF card use the same variable, so they would disturb a transfer that is under way.
- **Start and halt without interrupts:** the first commands run with all interrupts masked [S], and the last blocks are written when the system is halted. Both need the present way with a loop.
- **Lost interrupt:** a time limit over the system clock, otherwise the process sleeps for ever.
- **The level needs a handler:** IR4 leads to an empty entry in the present kernel [K].
- **The transfer itself needs no change:** it uses a segment address of its own, so it can also run in the interrupt while another process is current [K].

### For the emulator

The interrupt of the device is **not** always switched off by the present driver: after its reset it is enabled, and the three commands to identify the devices run in this state. All interrupts of the PIC are masked at this moment, and the driver reads the status after each command [S]. The emulator must therefore withdraw the request as soon as the status is read, as a real device does. Otherwise it would be delivered as soon as the mask is opened.

## Order

1. Correct the serious points of the driver review.
2. K1 and K2, then measure with the same workload.
3. C library: date, shared TEXT of the frequent programs.
4. K5, K6, K8, K10.
5. D1 to D3 and K7 only if the fast emulation is used and B5 shows that it is worthwhile.

Every step can be tried in the emulator on a PC, with the same workload before and after. It gives the same result every time. The tools for it: [concept](../../A7100_RASPI/profiling.md).
