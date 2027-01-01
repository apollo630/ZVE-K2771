# Pin list of the FPGA

Status (2027-01-01): final for the schematic (E1), result of task C1, exchanged inside the banks for short tracks by the [trial layout](../trial-layout/README.md) (C6). MachXO2 LCMXO2-7000HC-4TG144C, the same pins fit the LCMXO2-4000HC-4TG144C. The list is made by [`pins.py`](pins.py), which also writes the constraints for the tools; the pin numbers and banks were checked against the database of [Project Trellis](https://github.com/YosysHQ/prjtrellis-db) for both chips. Change it there, not here (`python3 pins.py --md`). Pins of one bank may still be exchanged in the final layout (E6); after that the timing is checked again. In the trial layout the chip is turned by 180°: pins 1–36 look to the CPU cable, 37–72 to X1, 73–108 to the Raspberry Pi, in the order of its header.

**97 signals, 8 pins free for later:** 87, 99, 104 (bank 1), 133, 138, 139, 140 (bank 0) and `INITN` (110). They end at labelled pads, except 87 and 99: these are connected to GPIO25 and GPIO26 as a reserve for the link.

| Bank | Supply | Content |
|---|---|---|
| 0, 2, 3, 4, 5 | 3.3 V of the card | CPU socket, X1, oscillator, control of the level shifters |
| 1 | 3.3 V of the Raspberry Pi | link, measuring header, IDE LED |

## Bank 1 without supply

The 3.3 V of the Raspberry Pi disappear for a moment at every restart of Linux. What the [data sheet of the MachXO2](https://static.chipdip.ru/lib/985/DOC031985748.pdf) says [D]:

- Inputs and outputs may have a voltage while the chip or the bank has no supply, in any order of the supplies ("hot socketing"). The leakage current stays in the limits. Nothing is damaged.
- Only VCC and the supply of bank 0 decide whether the chip works. So the FPGA goes on while bank 1 is off.
- What an input of a bank without supply gives to the logic is **not** specified: "the user's responsibility to ensure that all VCCIO banks are active with valid input logic levels".

Therefore the logic treats everything from bank 1 as worthless until the emulator has [registered](../protocol.md#registration), with four fixed words. `DBG0` to `DBG2` and the IDE LED are not defined during this moment; nothing in the machine depends on them. All signals of socket and X1 are in other banks.

## Special pins

| Pin | Use |
|---|---|
| `DONE` (109) | Low until the FPGA has loaded its configuration. Connected to the clear input of the latch for `/INT0`–`/INT7`, so no interrupt is raised after power-on (`/INT0` is `NMI`). Pull-up 4.7 kohm |
| `INITN`, `PROGRAMN`, `SN` | pull-up 4.7 kohm |
| `SCL`, `SDA` | programming by the Raspberry Pi over I²C |
| `PI_WAKE` (74) | open drain, at GPIO3 = `SCL` of the Raspberry Pi; wakes it when it is halted |
| JTAG (130, 131, 136, 137), `JTAGENB` (120) | header, first programming and reserve |

## Level shifters

| | Type | Content |
|---|---|---|
| U1 | SN74LVC16245A | `AD0`–`AD15`. Direction `AD_DIR`, enable `CPU_OE#` together with U2 |
| U2 | SN74LVC16244A | three groups to the socket: `/S0`–`/S2`, `/BHE`, `/LOCK`, `A16`–`A19` with `CPU_OE#`; one group from the socket, always on: `CLK`, `READY`, `RESET`, `INTR` |
| U3, U4 | SN74LVC16244A | `/ADR0`–`/ADR13` to the shared lines with `ADR_OE#`; three groups always on: `/MRDC`, `/MWTC`, `/IORC`, `/IOWC`, `/BHEN`, `/BUSY`, `/INTA`, `/CBRQ`, `/XACK`, `/INIT`, `/BCLK`; one input free |
| U5 | SN74LVC16245A | `/DAT0`–`/DATF`, `DAT_OE#`, `DAT_DIR` |
| U6 | SN74LVC16244A | slow lines with `SLOW_OE#` |
| U7, U8 | 74LVC273, 2 × 74LVC06A | `/INT0`–`/INT7`: latch at the shared lines with `INT_CLK`, open-collector outputs |
| – | single gates | driver of `/XACK` (`XACK_OE#`), transistor of `/INIT` (`INIT_DRV`), buffer of `NMI` beside U2 (74LVC1G125; until the trial layout in U4) |

**`/TEST` of the socket** is always Low on the ZVE and went from the FPGA to an input of the port expander, to check the cable in the self test. **`AD_DIR`:** the FPGA turns the direction one clock before it drives and back one clock after it has stopped, so both never drive the lines between them.

## GPIO of the Raspberry Pi

All 28 are used. GPIO0 to GPIO8 have a pull-up after a reset, GPIO9 to GPIO27 a pull-down.

| GPIO | Use |
|---|---|
| 0, 1 | serial console. Free because the card has no identification EEPROM: `force_eeprom_read=0` and `disable_poe_fan=1` in `config.txt` |
| 2, 3 | I²C: clock chip, port expander, programming of the FPGA; GPIO3 also wakes the Raspberry Pi |
| 4–24 | link to the FPGA, [lines](../protocol.md#lines) |
| 25, 26 | reserve, wired to the FPGA |
| 27 | boot button |

## All pins

"Direction" is seen from the FPGA.

| Pin | Bank | Signal | Port in `card.v` | Direction | Group |
|---|---|---|---|---|---|
| 1 | 5 | `AD0` | `ad[0]` | both | CPU socket |
| 2 | 5 | `AD1` | `ad[1]` | both | CPU socket |
| 3 | 5 | `AD2` | `ad[2]` | both | CPU socket |
| 4 | 5 | `AD3` | `ad[3]` | both | CPU socket |
| 5 | 5 | `AD4` | `ad[4]` | both | CPU socket |
| 6 | 5 | `AD5` | `ad[5]` | both | CPU socket |
| 9 | 5 | `AD6` | `ad[6]` | both | CPU socket |
| 10 | 5 | `AD7` | `ad[7]` | both | CPU socket |
| 11 | 5 | `AD8` | `ad[8]` | both | CPU socket |
| 12 | 5 | `AD9` | `ad[9]` | both | CPU socket |
| 13 | 4 | `AD10` | `ad[10]` | both | CPU socket |
| 14 | 4 | `AD11` | `ad[11]` | both | CPU socket |
| 15 | 4 | `AD12` | `ad[12]` | both | CPU socket |
| 17 | 4 | `AD13` | `ad[13]` | both | CPU socket |
| 19 | 4 | `AD14` | `ad[14]` | both | CPU socket |
| 20 | 4 | `AD15` | `ad[15]` | both | CPU socket |
| 21 | 4 | `AD_DIR` | `ad_dir` | out | level shifters |
| 22 | 4 | `CPU_OE#` | `cpu_oe_n` | out | level shifters |
| 23 | 4 | `CLK` | `zclk` | in | CPU socket |
| 24 | 4 | `A16` | `ah[0]` | out | CPU socket |
| 25 | 3 | `A17` | `ah[1]` | out | CPU socket |
| 26 | 3 | `A18` | `ah[2]` | out | CPU socket |
| 27 | 3 | `A19` | `ah[3]` | out | CPU socket |
| 28 | 3 | `/BHE` | `bhe_n` | out | CPU socket |
| 31 | 3 | `/S0` | `s_n[0]` | out | CPU socket |
| 32 | 3 | `/S1` | `s_n[1]` | out | CPU socket |
| 33 | 3 | `/S2` | `s_n[2]` | out | CPU socket |
| 34 | 3 | `/LOCK` | `lock_n` | out | CPU socket |
| 35 | 3 | `READY` | `ready` | in | CPU socket |
| 38 | 2 | `XB19` | `xb[19]` | both | X1, shared |
| 39 | 2 | `XB18` | `xb[18]` | both | X1, shared |
| 40 | 2 | `XB17` | `xb[17]` | both | X1, shared |
| 41 | 2 | `XB16` | `xb[16]` | both | X1, shared |
| 42 | 2 | `XB15` | `xb[15]` | both | X1, shared |
| 43 | 2 | `XB14` | `xb[14]` | both | X1, shared |
| 44 | 2 | `XB13` | `xb[13]` | both | X1, shared |
| 45 | 2 | `XB12` | `xb[12]` | both | X1, shared |
| 47 | 2 | `XB11` | `xb[11]` | both | X1, shared |
| 48 | 2 | `XB10` | `xb[10]` | both | X1, shared |
| 49 | 2 | `XB9` | `xb[9]` | both | X1, shared |
| 50 | 2 | `XB8` | `xb[8]` | both | X1, shared |
| 52 | 2 | `XB7` | `xb[7]` | both | X1, shared |
| 54 | 2 | `XB6` | `xb[6]` | both | X1, shared |
| 55 | 2 | `XB5` | `xb[5]` | both | X1, shared |
| 56 | 2 | `XB4` | `xb[4]` | both | X1, shared |
| 57 | 2 | `XB3` | `xb[3]` | both | X1, shared |
| 58 | 2 | `XB2` | `xb[2]` | both | X1, shared |
| 59 | 2 | `XB1` | `xb[1]` | both | X1, shared |
| 60 | 2 | `XB0` | `xb[0]` | both | X1, shared |
| 61 | 2 | `DAT_DIR` | `dat_dir` | out | level shifters |
| 62 | 2 | `DAT_OE#` | `dat_oe_n` | out | level shifters |
| 63 | 2 | `ADR_OE#` | `adr_oe_n` | out | level shifters |
| 65 | 2 | `SLOW_OE#` | `slow_oe_n` | out | level shifters |
| 67 | 2 | `INT_CLK` | `int_clk` | out | level shifters |
| 68 | 2 | `/BHEN` | `bhen_n` | in | X1 |
| 69 | 2 | `/MWTC` | `mwtc_n` | in | X1 |
| 70 | 2 | SN | – | – | configuration |
| 71 | 2 | `/MRDC` | `mrdc_n` | in | X1 |
| 73 | 1 | `IDE_LED` | `ide_led` | out | X1 |
| 74 | 1 | `PI_WAKE` | `wake` | out, open drain | Raspberry Pi |
| 75 | 1 | `PI_A1` | `pa[1]` | in | Raspberry Pi |
| 76 | 1 | `PI_D6` | `pd[6]` | both | Raspberry Pi |
| 77 | 1 | `PI_D7` | `pd[7]` | both | Raspberry Pi |
| 78 | 1 | `PI_D9` | `pd[9]` | both | Raspberry Pi |
| 81 | 1 | `PI_D10` | `pd[10]` | both | Raspberry Pi |
| 82 | 1 | `PI_D14` | `pd[14]` | both | Raspberry Pi |
| 83 | 1 | `PI_D15` | `pd[15]` | both | Raspberry Pi |
| 84 | 1 | `PI_ATTN` | `attn` | out | Raspberry Pi |
| 85 | 1 | `PI_D2` | `pd[2]` | both | Raspberry Pi |
| 86 | 1 | `PI_D1` | `pd[1]` | both | Raspberry Pi |
| 87 | 1 | **free** | – | – | pad |
| 89 | 1 | `PI_D3` | `pd[3]` | both | Raspberry Pi |
| 91 | 1 | `PI_D0` | `pd[0]` | both | Raspberry Pi |
| 92 | 1 | `PI_WR#` | `pwr_n` | in | Raspberry Pi |
| 93 | 1 | `PI_A0` | `pa[0]` | in | Raspberry Pi |
| 94 | 1 | `PI_RD#` | `prd_n` | in | Raspberry Pi |
| 95 | 1 | `PI_D4` | `pd[4]` | both | Raspberry Pi |
| 96 | 1 | `PI_D5` | `pd[5]` | both | Raspberry Pi |
| 97 | 1 | `PI_D11` | `pd[11]` | both | Raspberry Pi |
| 98 | 1 | `PI_D8` | `pd[8]` | both | Raspberry Pi |
| 99 | 1 | **free** | – | – | pad |
| 100 | 1 | `PI_D12` | `pd[12]` | both | Raspberry Pi |
| 103 | 1 | `PI_D13` | `pd[13]` | both | Raspberry Pi |
| 104 | 1 | **free** | – | – | pad |
| 105 | 1 | `DBG2` | `dbg[2]` | out | measuring header |
| 106 | 1 | `DBG1` | `dbg[1]` | out | measuring header |
| 107 | 1 | `DBG0` | `dbg[0]` | out | measuring header |
| 109 | 0 | DONE | – | – | clear of the interrupt latch |
| 110 | 0 | INITN | – | – | **free**, pad with pull-up |
| 111 | 0 | `INIT_DRV` | `init_drv` | out | level shifters |
| 112 | 0 | `XACK_OE#` | `xack_oe_n` | out | level shifters |
| 113 | 0 | `/XACK` | `xack_n` | in | X1 |
| 114 | 0 | `/INIT` | `init_n` | in | X1 |
| 115 | 0 | `/IORC` | `iorc_n` | in | X1 |
| 117 | 0 | `/IOWC` | `iowc_n` | in | X1 |
| 119 | 0 | PROGRAMN | – | – | configuration |
| 120 | 0 | JTAGENB | – | – | configuration |
| 121 | 0 | `/BUSY` | `busy_n` | in | X1 |
| 122 | 0 | `/INTA` | `inta_n` | in | X1 |
| 125 | 0 | SDA | – | – | configuration |
| 126 | 0 | SCL | – | – | configuration |
| 127 | 0 | `/CBRQ` | `cbrq_n` | in | X1 |
| 128 | 0 | `100 MHz` | `osc` | in | oscillator |
| 130 | 0 | TMS | – | – | configuration |
| 131 | 0 | TCK | – | – | configuration |
| 132 | 0 | `/BCLK` | `bclk_n` | in | X1 |
| 133 | 0 | **free** | – | – | pad |
| 136 | 0 | TDI | – | – | configuration |
| 137 | 0 | TDO | – | – | configuration |
| 138 | 0 | **free** | – | – | pad |
| 139 | 0 | **free** | – | – | pad |
| 140 | 0 | **free** | – | – | pad |
| 141 | 0 | `RESET` | `reset` | in | CPU socket |
| 142 | 0 | `INTR` | `intr` | in | CPU socket |
| 143 | 0 | `NMI` | `nmi` | in | CPU socket |
