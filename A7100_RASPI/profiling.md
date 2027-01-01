# Tools to tune MUTOS: memory map, `perf`, flame graphs (concept)

Status (2027-01-01): **concept with a working trial on a PC. Agreed with Jens on the same day: the tools are built only when MUTOS runs stable on the card (after F5);** until then only the [hooks](#hooks-the-emulator-has-to-provide-now) in the emulator are prepared. Not released for building.
Marks: **[S]** seen in the trial: MUTOS 1700 from the image of the DOM in the [emulator](emulator/README.md) on a PC, **[C]** conclusion or estimate, not tested. Nothing has been measured on a Raspberry Pi yet (B2).

## Goal

Jens wants to make MUTOS faster, the kernel and where it is worthwhile the programs. For this he asked for:

1. a web page with the occupied address space of 1 MiB: kernel and processes, each with TEXT, DATA, BSS, heap and stack, different colours for kernel and programs, details after a click, a heat map of the memory accesses, **updated in real time**,
2. tools for the shell like `perf` of Linux: interrupts, port accesses, call stacks,
3. flame graphs,
4. all of it without an influence on the speed, if possible.

## Why it does not disturb MUTOS

The tools look at MUTOS from outside. Nothing is installed in MUTOS, no program runs there, and no byte of its memory is changed. Two kinds of influence must be kept apart:

- **What MUTOS sees:** the emulator counts the clocks of every instruction and waits until the real time has caught up. Work of a tool is no instruction of MUTOS, so it costs no counted clock. In the trial the same work took exactly the same number of instructions and the same emulated time with and without the tools (36,885,924 instructions, 67.933 s), also with the heat map and with a live page at 25 and 200 updates per second [S].
- **What the Raspberry Pi has to do:** at 15 MHz the additional work comes out of the time in which the emulator waits anyway. Only at the highest speeds can it reduce the speed that is reached [C].

| Part | Additional work in the emulator, trial on a PC [S] |
|---|---|
| hooks with sampling 1000 times per second and recorded events | 0.6 % more instructions of the host |
| heat map, one counter for each access | 5.5 % more, only while it is switched on |
| live page with 25 updates per second | nothing in the emulator; 0.08 ms for each update on another core, 2 to 5 KB each |

**Real time is therefore possible without a loss.** The page is fed by a process of its own on another core. It only reads the memory of the A7100 and the counters, the emulator never waits for it. B2 repeats the measurement on a Raspberry Pi 4B.

## What can be seen from outside

All of this worked in the trial with the unchanged kernel and programs [S]:

| Information | Where it comes from |
|---|---|
| addresses and names of the kernel | symbol table of the file `/mutos` in the disk image, read by the tool. Nothing is fixed in the source code, so a new kernel works at once |
| processes, sizes, state, parent, what they wait for | process and text table of the kernel in the memory |
| parts of a process | sizes from the header of the program, which the kernel keeps in the memory |
| process that runs | pointer in the area of the current process; every switch is also visible as a write to the mask port of the PIC |
| call stacks | the C compiler gives every function a frame with BP, so the chain of the frames gives the callers, also through a system call or interrupt from the kernel into the program |
| function names of programs without symbols | comparison of their code with the C library of the image: 47 of 48 right in a program with symbols as the control. The rest gets its address as the name |
| system calls | software interrupt with the number in AX |
| interrupts and their time | interrupt entry and the matching `IRET` |
| port accesses | every one passes the emulator |

Limits: functions written in assembler without a frame can hide their caller. A process whose tables are just being changed can be shown wrongly for one update; the reader checks the values and leaves out what cannot be right.

## The web page

A [trial of the page](#trial) exists with recorded data. The final one becomes a page of the web interface.

- **Memory map:** 1 MiB in cells of 1 KB. Kernel and programs in two colour families, TEXT, DATA with BSS and heap, and stack in different steps. Buffers of the kernel and free memory are marked.
- **Click on a process:** number, parent, state, what it waits for, command, sizes, CPU time, system calls per second, its flame graph.
- **Heat map:** read, write and execute separately, for the last moment or since the start of the measurement, 256 bytes per counter.
- **Time line:** processes, interrupts and system calls side by side; recorded data can be played back.
- **Flame graph** of the last seconds, of the kernel, of one process or of all.
- Load of the CPU, waiting for the disk, free memory and block buffers as running curves.

## The tools for the shell

They run on the Raspberry Pi, over SSH. Working name `mperf`. The A7100 itself needs no tool.

| Command | Result |
|---|---|
| `mperf stat [-- seconds]` | instructions, clocks, system calls, interrupts, switches, port and disk accesses, share of the kernel |
| `mperf top` | functions of kernel and programs by time, running |
| `mperf record`, `report` | sampling with call stacks into a file, evaluation |
| `mperf flame` | flame graph as an SVG file; `--diff` compares two recordings |
| `mperf trace` | list of events with time and process: `-i` interrupts, `-p` ports, `-s` system calls with arguments and result, `-d` disk blocks |
| `mperf latency` | time from interrupt to the end of its handler, duration of system calls, as a distribution |
| `mperf ps`, `map` | processes and memory as text |
| `mperf annotate` | time per instruction of one function |

The recordings can be exported in the folded format of the known flame graph scripts and as JSON for Perfetto and the Firefox Profiler, so that existing programs can show them.

**Sampling or exact counting:** sampling (about 1000 per second of emulated time, at times that are not a multiple of the clock interrupt) costs nearly nothing and suits most questions. As the emulator sees every instruction, an exact count per function is possible as well, with the second copy of the core.

## More ideas

- **Work on the PC before the card exists:** the emulator with the simulated machine starts MUTOS from an image and gives the same result every time, to the instruction. A change of the kernel can be compared without noise.
- **Comparison before and after a change:** a fixed set of tasks (compile, sort, copy, list directories), one table and a differential flame graph.
- **Markers:** a free port of the emulator, for example E13A, to which a test program writes its section. The recording then shows exactly this section.
- **View of the disk:** hits of the block buffers, most frequent blocks and files, waiting time.
- **Watch the stack:** lowest stack pointer of each process and of the kernel, warning before it runs into the data.
- **Alarm instead of search:** start a recording when something happens, for example a system call longer than 100 ms, and keep the seconds before it.

## Hooks the emulator has to provide now

They are small, but later they would touch the core and make its tests necessary again. So they come with the next work at the emulator, B2 at the latest, where their cost is measured on the Raspberry Pi. The tools behind them are not part of it.

| No. | Hook | Needed for |
|---|---|---|
| 1 | **Ring for events** in the emulator: port read and write, entry of an interrupt (hardware, software, NMI), `IRET`, HALT; each with emulated time, CS:IP, SP, process and value. If nobody reads, the oldest are lost and counted, the emulator never waits | `trace`, `latency`, time line |
| 2 | **Place for the sampling in `poll()`**, which is called about every microsecond anyway: copies registers and the chain of frames | `top`, `record`, flame graphs |
| 3 | **The core translated twice:** the normal one without any counter, and a second one with counters for heat map and exact counting; change between two instructions while MUTOS runs | heat map, `annotate` without permanent cost |
| 4 | **Memory of the A7100, counters and ring in shared memory**, for other processes only readable | live page and tools as processes of their own: an error there cannot stop the emulator |
| 5 | **Two times:** emulated clock and real time | separates slow MUTOS from waiting for hardware |
| 6 | **Insert an interrupt at any level**, not only at IR6 and IR1 for the keyboard | [interrupt of the IDE devices](interfaces.md#interrupt-of-the-ide-devices-possible-later) |
| 7 | **Fixed cores:** emulator alone on one core, tools and web server on others | no influence in real time |

The FPGA and the card need nothing for this.

## First results

Workload of 80 s at 15 MHz: compile a program in the background, meanwhile a recursive list of `/usr` with `sort`, further small programs [S]. They show what the tools are good for, and are no order to change anything.

| Finding | Consequence |
|---|---|
| 39 % of the time is spent in the kernel; path names take 18 %, inodes 6 %, reading blocks 4 %, the IDE driver 2 % | the search for path names is the most expensive part |
| copying blocks takes 5.7 % and is done byte by byte | a word copy with `REP MOVSW` is several times faster, a small change |
| a fifth of the time of `ls -l` goes into the date: a loop over all years since 1970 for every file | fast calculation in the C library |
| `ls`, `sort`, `expr`, `cc`, `dd` do not share their TEXT between processes | link them with shared TEXT, saves memory and loading |
| only 20 block buffers, about 10 KB free in the data segment of the kernel | a few more buffers fit |
| every change of a process takes 1.7 ms at 15 MHz because its area of 2 KB is copied twice | part of the design of the kernel, only a later candidate |
| 325,000 of 367,500 port cycles set or read the mask of the PIC. At assumed 1.1 µs each, all port cycles are 0.5 % of the busy time at 15 MHz, but 5.8 % at 200 MHz | at high speed the emulator can answer reads of the mask itself, about half of them |

## Trial

Made on 2027-01-01 with a changed copy of the emulator. The data hold process names, sizes and function names, but no code of MUTOS. Page and programs are not in this repository, because they were only written to check the feasibility; the final tools are written new. During the trial an [error of the emulator](emulator/README.md#found-on-the-way) was found, which damaged writes to the disk.

## Order and size

| Step | Content | Condition |
|---|---|---|
| H1 | hooks 1 to 7 in the emulator, cost measured | with B2, at the latest before F3 |
| H2 | reader for symbols, processes and stacks; `stat`, `top`, `record`, `flame`, `trace`, `ps`, `map` | after F5 |
| H3 | web page with map, heat map, time line, flame graph, live | after H2 and G4 |
| H4 | fixed set of tasks, comparison before and after, first changes of MUTOS | after H2 |

One thread each. No hardware and no purchase [C]. Each step needs the word of Jens. The sources of MUTOS and everything derived from them stay outside of this public repository.
