# Boot floppy: IDE boot loader for MUTOS 1700

By Jens, own as86 code, version 1.1, received on 2026-12-22. The floppy only holds this loader. It loads the MUTOS kernel from the IDE DOM or the CF card, so nobody has to wait for the kernel from the floppy,
and there is only one kernel to maintain.

| File | Content |
|---|---|
| [`v30ideboot.asm`](v30ideboot.asm) | source, unchanged, with a detailed description at the top |
| [`v30ideboot.bin`](v30ideboot.bin) | the loader, 1700 of at most 2048 bytes |
| [`build.sh`](build.sh) | assembles it (Ubuntu package `bin86`) and extends it to a floppy image `v30ideboot.img` of 653312 bytes. A comment with a local path was removed |
| [`screenshot.png`](screenshot.png) | version 1.0 in the emulator of Jens |

Checked on 2026-12-22: the source gives exactly this `.bin`. The image is the `.bin` followed by zeros, the finished one is in [`floppy-images/`](../../README.md).

The delivery also contained a MUTOS kernel, a memory dump with it, hex dumps and the kernel source `mch.c`. They are Robotron software and not in this repository; what we learned from them is
[below](#mutos-boot-block-and-kernel-in-memory).

## Use

At the monitor prompt: `B` loads `/mutos`, `B MYKERNEL` loads `/mykernel` (always lower case, at most 14 characters). The loader tries the first partition of the master, then of the slave. Without an MBR it takes the
whole device as the file system. After an error it returns to the monitor.

## How it works

1. The ROM reads only the first 128 bytes to the highest 6 KiB of the RAM and calls them. The loader reads the other 15 sectors with the KES driver of the ROM, FD0D:0381 = `kes_read`.
2. It checks for a V30 (needed for `INSW`), resets the IDE bus with SRST, and reads the MBR, the root directory (i-node 2) and the block list of the kernel.
3. It copies the text segment to 0D000 and the initialized data to 00000. The first 1006H bytes of the data are skipped: interrupt vectors, variables of the ROM, wake-up block of the KES.
4. It prints with the character output of the ROM, FFFB:0020 = `ent_co`, and jumps to 0D00:entry point.

Everything runs at 3.6864 MHz; [MUTOS switches to 15 MHz later](../../../A7100_V30IDE/ide-board/README.md#clock-switching-and-the-reason-for-it).

**The ROM decides by the label at 180H how to read the floppy.** The source says that bits 2 and 3 of the byte 18AH are not understood yet. The [ROM source](../../../original/roms/ROM_A7100/src/kes.s) explains them:

| Bit of 18AH | Meaning | MUTOS (0FH) | this loader (01H) |
|---|---|---|---|
| 0 | the label is valid | yes | yes |
| 1 | MFM, 256 bytes per sector (0: FM, 128 bytes) | yes | no |
| 2 | two sides | yes | no |
| 3 | 5.25 inch (0: 8 inch) | yes | no |

Word 19CH = bytes per read operation: 256 for MUTOS, 128 here. With 01H the ROM treats the floppy as an 8 inch FM disk with equal tracks. This is wrong for the floppy, but right for track 0, side 0, and the loader needs nothing else.

## Test

- **With the ROM:** complete start in the [simulation of the board](../../../original/sim/README.md) with the patched ROM used at that time: self test, command `b`, 16 sectors from the floppy, kernel from a model of the IDE
  DOM, jump to the kernel. Text and data arrive unchanged. The ROM gives the loader a stack of only 108 bytes; the loader and the ROM calls use 44 of them.
- **Alone:** with and without MBR, kernel on the slave, long root directory, missing kernel: all correct. Both ROM addresses are the same in V1.1 and in the [new ROM](../../../A7100_V30IDE/rom/v30ide/README.md#differences-from-the-original-rom).
- The kernel was a test pattern in a file system made by a script. The IDE model has no timing. The tests were throwaway scripts and are not in the repository.

## Review (2026-12-22)

Nothing was changed. All points were reproduced with the model.

| | Finding | Effect | Proposal |
|---|---|---|---|
| 1 | **The i-node number of the kernel must be below 2017.** `getInodeBlks` calculates the block in 8 bits: `CBW` makes blocks from 128 on negative, and from i-node 4097 on `DIV BL` overflows | 2017–4096: wrong block, "error fetching i-node block list!" or a crash. From 4097: divide error, the ROM prints `*Division by 0 attempted*`. Can happen with a new kernel file on a file system with more than about 2000 files; a copy over the existing file keeps the i-node | calculate with 16 bits: shift right by 4 instead of `DIV BL`, no `CBW` |
| 2 | A file with more than 266 blocks (266 KiB) leaves a word on the stack: the error exit skips the `POP SI` | jump to a wrong address instead of the error message | remove the word before the exit |
| 3 | An empty kernel file (0 bytes) starts a loop with the count 0 = 65536 | the loader overwrites itself | treat 0 blocks as an error |
| 4 | The first command after the reset does not wait for BSY = 0 | if the device needs longer than the output of the line "IDE unit 0:", the command is lost and the unit is "not found!". A second `B` helps | wait for BSY = 0 before the registers are written |
| 5 | The magic number of the kernel file (0411 octal) is not checked | any other file with the right name is started and crashes | compare the first word |

Points 2, 3 and 5 need a wrong or damaged file. Point 1 is the only one that can hit a normal system.

## MUTOS boot block and kernel in memory

From the notes of Jens (traces in his emulator) and the ROM sources:

- The boot block of MUTOS has the name `mutosbdisk` at 180H. The ROM reads it in 256-byte steps. A first byte of 01H would mean an SCP file, so a boot block must not begin with it.
- Block 0 of the file system is unused, block 1 is the super block, the i-nodes begin in block 2: 64 bytes each, 16 per block, block size 1024. Long numbers are stored with the high word first.
- The kernel is an a.out file with the magic number 0411 (separate text and data), 16 bytes of header, then text, data, symbols. The loader puts the text at 0D000; the kernel moves itself to 10000. The data segment is at 00000,
  the first 1006H bytes in the file are zeros and must not be loaded.
