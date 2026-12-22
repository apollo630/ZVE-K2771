# Chip placement and type identification (K2771.10 / .30 / .50)

Sources: board photos `pics/ZVE-K2771.50_front.jpg` (K2771.50, 1988 parts, mostly DDR/USSR),
`pics/ZVE-K2771.10.JPG` (K2771.10, mostly western parts), the scanned schematics and the
Robotron 1715 service manual cross-reference table. The hardware of .10/.30/.50 is identical;
only jumper wiring and firmware differ.

The [placement plan](../../../docs/K2771_placement_plan.pdf) shows all of this as drawings.

## Position code = PCB coordinate

A Robotron position code such as `FNCW` is two coordinates of two letters each:
`FN` = horizontal position, `CW` = vertical position. Each pair is a number in base 24
(`A`=0 … `X`=23, so `AO`=14, `BG`=30, `CW`=70) in units of 1.27 mm (0.05 in).
Horizontal values grow from the CPU side (right on the component side, `AE`/`AH`) to the
left edge (`GV` ≈ 165); vertical values grow from the X1/X2 edge (top) downwards.
Chip rows are 8 units (10.16 mm) apart: `AO, AW, BG, BO, BW, CG, CO, CW`, then `CL` (EPROMs),
`DI` (bus controllers), `DS` (LSI row), `EK` (interface row). This geometry predicts the
location of every chip in the photo, which is how the table below was verified.

The scale is **printed on the board**, on the right and lower edge of the component side and on the solder side. The tick in `D|B` is
the start of a block (`DA`), then follow G, M and S (6 units apart) with dots every 2 units.

The code names the **upper right pin**, seen from the component side with X1/X2 at the top:

| Notch | Chips | Pin at the coordinate |
|---|---|---|
| left | all others | half the pin count + 1 (e.g. GNCW pin 8) |
| right | LSI row DS | pin 1 |
| top | EPROMs, PROM CWCL | highest pin number |

The LSI chips have a pin pitch of 2.5 mm (measured on the photo). The manual (section 4) says the same for the EPROMs, 8288 and 8289.
Their pins can be up to about 1.5 units off the grid.

## Table (component side, columns left → right)

| Position | Type | Function | K2771.50 photo marking | K2771.10 photo marking |
|---|---|---|---|---|
| GNAO | T504 | 74LS04 | DL004D | 74LS04 |
| GNBG | T574 | 74LS74 (RDYFF1 + RDYFF2) | DL074D | 74LS74A |
| GLBO | K123 | 74LS123 | DL123D | 74LS123 |
| GNBW | T504 | 74LS04 | DL004D | 74LS04 |
| GNCG | T304 | 74S04 | (illegible) | HD74S04P |
| GNCW | T308 | 74S08 | SN74S08N | SN74S08N |
| FNAO | T500 | 74LS00 | K555LA3 | 74LS00 |
| FNAW | T138 | 7438 | K155LA13 | SN7438N |
| FNBG | T520 | 74LS20 | K555LA1 | 74LS20 |
| FLBO | K175 | 74LS175 (WG) | SN74LS175N | 74LS175 |
| FNBW | T302 | 74S02 | KR531LE1 | HD74S02P |
| FNCG | T574 | 74LS74 (INTA-FF) | DL074D | 74LS74A |
| FNCO | T510 | 74LS10 | K555LA4 | 74LS10 |
| FNCW | T504 | 74LS04 | DL004D | 74LS04 |
| ENAO | T500 | 74LS00 | K555LA3 | 74LS00 |
| ENAW | N140 | 74S140 | KR531LA16 | SN74S140N |
| ENBG | T502 | 74LS02 | K555LE1 | 74LS02 |
| ENBO | T500 | 74LS00 | K555LA3 | 74LS00 |
| ENBW | T508 | 74LS08 | K555LI1 | 74LS08 |
| ENCG | T504 | 74LS04 | DL004D | 74LS04 |
| ENCO | T500 | 74LS00 | K555LA3 | 74LS00 |
| ELCW | K193 | 74LS193 | DL193D | 74LS193 |
| DLAW | U284 | 8284 BTG (9.832 MHz, sheet 2) | SAB8284BP | µPB8284AD |
| DLBG | U284 | 8284 CTG (14.7456 MHz, sheet 1) | SAB8284BP | µPB8284AD |
| DPBO | T504 | 74LS04 | DL004D | 74LS04 |
| DPBW | T330 | 74S30 | GD74S30 | DM74S30N |
| DPCG | T551 | 74LS51 | DL051D | 74LS51 |
| DPCO | T302 | 74S02 | KR531LE1 | HD74S02P |
| DNCW | K193 | 74LS193 | DL193D | 74LS193 |
| DJCI | SW | DIP switch S1 | yellow DIP switch | white DIP switch |
| CWCL | Y622 | 74S571 PROM (PZA decoder) | MH74S571 (Tesla, vertical) | (vertical, marking not legible) |
| CIAO | U226 | 8226 | K589AP26 | M5L8226P |
| CKAW | T551 | 74LS51 | DL051D | 74LS51 |
| CIBG | U287 | 8287 | KR580VA87 | DP8303N |
| COBO | M125 | 74125 | K155LP8 | SN74125N |
| CMBW | T123 | 7423 | K155LE2 | SN7423N |
| BGAO | U287 | 8287 | KR580VA87 | DP8303N |
| BGAW | U286 | 8286 | DS8286D | SAB8286AP |
| BMBG | T508 | 74LS08 | K555LI1 | 74LS08 |
| BGBO | U287 | 8287 | KR580VA87 | DP8303N |
| BGBW | U282 | 8282 | KR580IR82 | MBL8282 |
| AEAO | U287 | 8287 (byte swap) | KR580VA87 | DP8303N |
| AEAW | U287 | 8287 | KR580VA87 | DP8303N |
| AEBG | U286 | 8286 | DS8286D | SAB8286AP |
| AEBO | U282 | 8282 | KR580IR82 | MBL8282 |
| AEBW | U282 | 8282 | KR580IR82 | MBL8282 |
| CGCL | Q212 | EPROM socket, DB0–7 | TMS2764 "U262" | M2764 "Q262" |
| BOCL | Q212 | EPROM socket, DB0–7 | TMS2764 "U264" | M2764 "Q261" |
| AWCL | Q212 | EPROM socket, DB8–F | TMS2764 "U263" | M2764 "Q260" |
| AHCL | Q212 | EPROM socket, DB8–F | TMS2764 "U265" | M2764 "Q259" |
| GJDI | U288 | 8288 SBC | SAB8288AP | SAB8288AP |
| FLDI | U289 | 8289 arbiter | SAB8289P | M5L8289P |
| EODI | U288 | 8288 LBC | SAB8288AP | SAB8288AP |
| DNDI | M155 | 74155 | K155ID4 | K155ID4 |
| GHDS | Q340 | 8259A PIC | SAB8259A | M5L8259AP |
| EODS (read as EDDS) | Q337 | 8255A PPI | D8255AC-2 | D8255AC-5 |
| DLDS (from the photos) | Q335 | 8253 PIT | KR580VI53 | M5L8253P-5 |
| CFDS (from the photos) | Q334 | 8251A USART | D8251AFC | M5L8251A |
| AHDS | Q330 | 8086 CPU | P8086-2 | SAB8086 |
| GVEK | M125 | 74125 | K155LP8 | SN74125N |
| FKEK | U286 | 8286 (Centronics data) | KR580VA86 | SAB8286AP |
| ESEK | P450 | SN75450 | 75450APC | DS75450N |
| ECEK | P450 | SN75450 | 75450APC | MC75450P |
| V101, V102 | V4 | optocouplers (IFSS) | 6-pin DIP | 6-pin DIP |

## Corrections made to the netlists from this

- `SNBG` → `GNBG`: RDYFF1 and RDYFF2 are the two halves of one 74LS74 (pins 1–6 and 8–13).
- `SNBN`, `SNBW` → `GNBW`: with these, all six inverters of GNBW are used exactly once.
- `BGBG` → `BGBO` (U287 in row BO), `ENOG` → `FNCG` (74LS74 in column FN, row CG).
- `CO1O` → `COBO` (one 74125 package), `GNAO_2` → `GNAO` (one 74LS04 package).
- PPI position read as `EDDS`: the location on the board shows that it must be `EODS` (ED = 99 lies inside the PIT). The netlist and
  the schematic still use `EDDS`.
- PIT and USART have no position code in the scan. `DLDS` and `CFDS` are measured on the solder side photo (uncertainty 1 unit).
  The netlist names are `DxDS_PIT` and `CxDS_USART`.

All chip **types** are unambiguous.

## Board photos

- The solder side (`pics/ZVE-K2771.50_back.jpg`) shows only one copper layer; the board is
  multilayer (the manual says 6 layers), so most connections run on inner layers and cannot be
  traced from photos. Visible bottom traces can still confirm individual nets near the connectors.

## Wire-wrap pins

Sources: manual figure 7-1, A7150 training material p. 205, and the pads on the solder side photo of the K2771.50. The jumpers visible on the
photo of the K2771.10 fit. X8 has 16 rows of 3 pins (X847 does not exist); figure 7-1 shows only 13 rows, which is wrong.

- X801-X816 = column HH, X817-X832 = HJ, X833-X848 = HL; rows AK, AM ... BQ (every 2 units).
- X901-X911 = column HH, X912-X922 = HJ, X923-X933 = HL; rows CI, CK ... DE.

| Pin | Coordinate | Pin | Coordinate | Pin | Coordinate | Pin | Coordinate |
|---|---|---|---|---|---|---|---|
| X701 | BNEK | X702 | BNEQ | X703 | BPEK | X704 | BPEQ |
| X705 | BPES | X706 | BREK | X707 | BREQ | X708 | BRES |
| X709 | BXEK | X710 | BXEQ | X711 | BXES | X712 | CBEK |
| X713 | CBEQ | X714 | CBES | X715 | CECC | X716 | CECE |
| X717 | CGCC | X718 | CGCE | X719 | CICC | X720 | CWDF |
| X721 | CWDH | X722 | DADF | X723 | DADH | X724 | DEDF |
| X725 | DEDH | X726 | ELBG | X727 | ELBM | X728 | ELBO |
| X729 | FGES | X730 | FIES | X731 | FKES | X732 | FMES |
| X733 | FJCO | X734 | FLCM | X735 | FLCO | X736 | FJCU |
| X737 | FJCW | X738 | FLCU | X739 | FLCW | X740 | GJBE |
| X741 | GJBG | X742 | GJBK | X743 | GJBM | X744 | GJBO |
| BKEJ | BLEK | | | | | | |

W101 is between BTEQ and BTES, W102 between BVEQ and BVES. DIP switch S1 (DJCI): 01 = DJCI, 02 = DJCO, 03 = DLCI, 04 = DLCO. The place of the solder link W103
and of the small parts without a code is not determined.
