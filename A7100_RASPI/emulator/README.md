# Emulator of the CPU (task B1)

Status (2027-01-02): **written and tested as software on a PC.** All tests below are good. An error with interrupted block transfers of the V30 was found with MUTOS and corrected on 2027-01-01 ([below](#found-on-the-way)). Not yet tried on a Raspberry Pi ([B2](bench/README.md), released and prepared) and not connected to the FPGA (B6, [protocol](../protocol.md) from C1). Nothing here needs hardware.

An 8086 or a V30 with counted clocks, and everything around it that [`interfaces.md`](../interfaces.md) asks for: ports, clock switch, brake, keys from the browser, parity registers for ROM V1.1, debugger. It replaces the CPU part of [`emu.c`](../../A7100_V30IDE/sim/README.md#fast-simulation-emuc), which has global variables and no real time. The cards of `emu.c` are still used, as the machine for the tests.

| File | Content |
|---|---|
| [`src/cpu.h`](src/cpu.h), [`cpu.c`](src/cpu.c) | the processor. No global variables, no operating system, no allocation |
| [`src/a7100.h`](src/a7100.h), [`a7100.c`](src/a7100.c) | the computer around it: ports, clock, brake, interrupts, keys, parity, ROM, reset, memory for the KES |
| [`src/debug.c`](src/debug.c) | debugger, commands as text |
| [`src/link.h`](src/link.h) | what the emulator needs from the FPGA. The program behind it follows with B6 |
| [`test/`](test/) | test machine, test programs, recordings |
| [`bench/`](bench/README.md) | measurement on a Raspberry Pi: speed, pauses of Linux, GPIO registers, temperature (B2) |

## Use

```
make && make test                                       # needs gcc, nasm, Python 3; ROM V2.7: run make in A7100_V30IDE/rom/v30ide first
python3 test/check.py --scp IMAGE --mutos IMAGE         # also these systems; their images are not in this repository
python3 test/recorded.py v30 DIRECTORY                  # recordings of a real V20, and "8086" for those of a real 8086
build/machine --cpu v30 --fast 100 -- --rom ROM --fd3 IMAGE     # a ROM in the simulated machine; build/machine alone shows the options
```

## How it works

- **Flow:** `cpu_run()` executes instructions. When the clock counter reaches a limit (about every microsecond of the emulated CPU), it calls `poll()`. This looks at INTR, NMI, RESET, keys and debugger, and waits for the real time.
- **Brake:** the counted clocks never run ahead of the real time. After every port cycle both start again together, so a delay between two ports is never shorter than on a real CPU. If Linux takes the processor away, up to 0.2 ms are caught up, the rest is lost. After every reset the slow clock counts, until the program switches.
- **Clocks:** prefetch queue, bus cycles with wait states, and the clocks of the data sheets. The ROM measures its clock with shifts, so these are exact for both processors.
- **Threads:** the emulator runs in one thread. Other threads may call `a7100_key()`, `a7100_break()`, `a7100_kes_read()`, `a7100_kes_write()`, `a7100_debug_command()`, `a7100_debug_answer()` and `a7100_power_off_ready()`. The counter `alive` increases as long as the CPU thread works, also in HALT, during a stop of the debugger and while RESET is active.
- **Orders to the FPGA:** one at a time, each waits for its result ([`link.h`](src/link.h)). A memory barrier stands before each of them ([rule 6](../plan.md#result-of-a3-times-and-rules)).
- **Memory above the RAM** costs 10 ms for each access and reads 00. Parity emulation and watchpoints make the memory accesses slower, but only while they are needed.
- **Settings** (`struct settings`) are taken over at a reset. ROM V1.1 is recognised by its CRC-32 and gets its own values with `a7100_v11()`.

### Keys from the browser

In addition to the rules in [`interfaces.md`](../interfaces.md#interrupts):

- While an inserted interrupt is in service, its level and all lower ones are masked in the real PIC, otherwise the PIC would interrupt the handler. The program reads its own mask.
- If a real character arrives after a key has been offered, but before the program fetches it, the real one is given first. Otherwise its interrupt would be used up by the key, and it would stay in the USART.
- The next key follows 1.5 ms after the last one was fetched, like on the real line.

### Debugger

Commands: registers, memory, breakpoints, stop after a write, single steps, trace of the last instructions; list at the top of [`debug.c`](src/debug.c). Breakpoints stay over a reset. While the CPU stands still, the rest of the computer goes on. There is no disassembler.

### Not emulated

8080 mode of the V30 (`BRKEM`), 8087, and the old contents of the prefetch queue when a program changes the instructions directly behind itself. `BRKEM` and unknown codes are reported in the log and do nothing.

### Hooks for measuring tools (planned)

The [tools to tune MUTOS](../profiling.md#hooks-the-emulator-has-to-provide-now) need a ring for events, a place for sampling in `poll()`, a second version of `cpu.c` with counters, shared memory and the insertion of an interrupt at any level. They are added with the next work at the emulator (B2), not yet contained here.

## Tests

Results of 2027-01-01 on a PC:

| Test | Result |
|---|---|
| [recordings of a real V20](https://github.com/SingleStepTests/v20) (registers, memory, flags; undefined flags masked as in their documentation) | 360 files, 3,125,000 tests, no difference |
| [recordings of a real 8086](https://github.com/SingleStepTests/8086), with INTR, NMI and trap | 651 files, 1,693,241 tests, no difference; 2,550 left out: `MOV CS` and `POP CS` with an interrupt go on with the old prefetch queue |
| clocks of the 8086 against the same recordings | shifts within 0.4 clocks, most instructions within 1, `MUL` and `DIV` within 2 to 7 |
| all ports 0000–07FF and E000–EFFF ([`ports.asm`](test/ports.asm)) | as in the table, with the own functions at E130, the clock switch, word accesses and the delayed `OFF` |
| nested interrupts of timer and keyboard, 62 real and inserted keys at the same time ([`keys.asm`](test/keys.asm)), 18 variants | no key lost or in the wrong order, no handler entered twice, right ISR and mask |
| soft reset, HALT, RUN LED ([`reset.asm`](test/reset.asm)) | good |
| interrupts during `REP` with a segment prefix, both orders ([`prefix.asm`](test/prefix.asm)) | V30: nothing lost; 8086: loses `REP` if it is not the last prefix, as the real one |
| ROM V2.7 with V30: 15, 50, 100, 200, 400 MHz; from the EPROMs; 512K; with 8086 | all lines GO, clock shown within 0.2 % |
| ROM V1.1 from the EPROMs, recognised by the checksum | all lines GO, with `PARITY-TEST`, 768K |
| SCP 1700 from the floppy, V30 and 8086 | starts, `DIR` |
| MUTOS 1700 from the image of the DOM, V30 with 15 and 100 MHz | login, some commands, also typed "in the browser"; after the correction also compiling, and a copied file of the size of the kernel is the same at 15, 100 and 200 MHz |
| real time with three threads ([`threads.c`](test/threads.c)) | brake 4.915 of 4.9152 MHz and 49.99 of 50 MHz; 2000 blocks between CPU and KES without an error; debugger good |
| the same programs translated for the Cortex-A72 and run in QEMU | good. This shows that the code is portable, not its speed and not the order of memory accesses of the real processor |

Speed on the PC: about 60 million instructions per second, including the simulated cards. The value of the Raspberry Pi is measured in [B2](bench/README.md).

## Found on the way

- **Corrected on 2027-01-01: the V30 lost `REP` if an interrupt came during a block transfer with a segment prefix** (`REP ES: OUTSW`). The 8086 goes on at the last prefix, the V30 at the first. The IDE driver of MUTOS writes its blocks in this way, so writes to the disk were damaged now and then. The recordings cannot show it, because those of the V20 contain no interrupts. `test/check.py` with SCP and MUTOS and both sets of recordings were repeated after the correction, without an error.
- **The setting "clock fixed" and ROM V2.7:** with a V30 "always fast" is good, "always slow" gives `NOGO` in the line of the clock switch and ends in the monitor. With an 8086 the ROM never switches (`15 MHz ONLY WITH A V30`) and stays at 4.9 MHz; "always fast" gives `NOGO`. So a fast 8086 needs a change of the ROM, and G3 must show this in the web interface.
- **MUTOS with a fast CPU can lose the first character of its first line** on the terminal (`ingle user login`): its driver takes the interrupt of the last character of the ROM for the one of its own first character. Seen at 100 MHz and more in the simulation, not at 15 MHz. Only this one character, no error of the emulator.
- **The kernel of MUTOS needs the V30** because of the IDE driver. With an 8086 it does not find the disk.
- **ROM V1.1 accepts only clock values near the real card:** its test of timer 2 needs 18.1 to 22.3 clocks for a `LOOP` with one wait state. On a real 8086 a fetch that has begun delays the jump, this is now counted (21 clocks).

The comment of the division in `cpu.c` names the source of its rules, the description in SingleStepTests/8086 (MIT license). No code was taken over.
