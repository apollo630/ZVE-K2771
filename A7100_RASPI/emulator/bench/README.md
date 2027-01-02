# Measurement on a Raspberry Pi 4B (task B2)

Status (2027-01-02): **released by Jens, programs ready, waiting for the Raspberry Pi.** Tried on a PC with `--quick --dummy`; `bench` also translated for the Cortex-A72 and run in QEMU. This shows that it works, not how fast a Raspberry Pi is. No value of a real Raspberry Pi exists yet.

| File | Content |
|---|---|
| [`measure.py`](measure.py) | does everything in the right order, sets and restores the settings of Linux, writes one text file |
| [`bench.c`](bench.c) | the single measurements |
| [`speed.asm`](speed.asm) | work for the emulated V30: copying, arithmetic, multiplication, calls, memory all over 512 KByte, sorting, checksum |

## What is measured and what it decides

| Question | Assumed until now | Limit | If it is missed |
|---|---|---|---|
| Speed of the emulated V30 without the brake, also with load on the other cores | like 150–300 MHz, 15 million instructions per second | 15 MHz as today at least, 100 MHz wanted | simpler counting of the clocks, translation with other options |
| Clock kept by the brake at 15, 50, 100, 150 and 200 MHz | 0.2 % | never faster than set | error, to be searched |
| Read and write of a GPIO register | 150 ns and 10 ns | average of 600 ns per byte for the KES ([rule 2](../../plan.md#result-of-a3-times-and-rules)) | SMI block of the processor ([protocol](../../protocol.md)) |
| Longest pause that Linux forces on a program | unknown | less than 8 ms: 4096 bytes of the KES | isolated cores, real-time priority, real-time kernel |
| Temperature with a heatsink after 30 minutes of full load | unknown | below 80 °C; from there the processor becomes slower | larger heatsink, openings in the card |
| Order of the memory accesses between the cores (`test/threads.c`) | good in QEMU, which does not show it | no error | barriers in the emulator |
| An order from one core to another and back | unknown | much less than 1 µs | both tasks in one thread |

Nothing is connected to the 40-pin header. The program reads the GPIO registers and writes only 0 to the registers for setting and clearing, which changes no pin.

`measure.py` takes cores 2 and 3 for the link and the emulated CPU, cores 0 and 1 for the load. Linux normally takes 5 % of the time away from a program with real-time priority, 50 ms per second in one piece. So this case is measured with and without these limits.

## Procedure

**Before the heatsink is fitted:** measure row 11 of the [list](../../plan.md#to-be-measured-before-the-design).

1. Write the card with [Raspberry Pi Imager](https://www.raspberrypi.com/documentation/computers/imager.html): Raspberry Pi 4, Raspberry Pi OS Lite (64-bit), which is under "Raspberry Pi OS (other)". In the customisation: host name, user with password, SSH with password; no Wi-Fi. A current image is needed for the board revision 1.5 (firmware of 2026-05-17 or later); the one of 2026-12-24 is newer.
2. Connect card, network cable and at last the supply. After one or two minutes: `ssh USER@HOSTNAME.local`.
3. Bring the system up to date and get the programs:

   ```
   sudo apt update && sudo apt -y full-upgrade && sudo apt -y install git gcc make nasm
   sudo reboot
   ```

   ```
   git clone --depth 1 https://github.com/apollo630/ZVE-K2771.git
   cd ZVE-K2771/A7100_RASPI/emulator
   make bench
   ```

4. Short trial, half a minute: `sudo python3 bench/measure.py --quick`
5. First run, about 40 minutes: `sudo python3 bench/measure.py`. The window must stay open: if the connection is lost, the program restores the settings and ends. To go on without a connection, start it with `sudo systemd-run --unit=measure --working-directory=$PWD python3 bench/measure.py`; `journalctl -fu measure` then shows the lines.
6. Keep cores 2 and 3 free of Linux: `sudo sed -i '1s/$/ isolcpus=2,3 irqaffinity=0,1/' /boot/firmware/cmdline.txt` adds this at the end of the one line, then `sudo reboot`. Second run with the same command as in step 5. Now the last part uses real-time priority.
7. Both files `result-*.txt` contain no names, addresses or serial numbers.

The supply must be good: `throttled=0x0` in all lines. Bit 0 or 16 means that the voltage was too low, bit 2 or 18 that the processor was slowed down.
