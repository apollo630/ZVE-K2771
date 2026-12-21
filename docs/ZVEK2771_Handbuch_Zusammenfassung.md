# ZVE K 2771 – Zusammenfassung der Betriebsdokumentation

Quelle: `ZVEK2771.pdf` im Repo (136 Seiten, Scan 200 dpi, ohne Textebene).
„Module MMS 16 – ZVE K 2771 – Betriebsdokumentation“, VEB Robotron-Elektronik Dresden, © 1986, Dok.-Nr. 1.56.700591.6/97.
Gelesen per OCR (tesseract deu) plus Sichtprüfung der Tabellenseiten. Seitenangaben = PDF-Seiten.
Roh-OCR: `ZVEK2771_OCR_roh.txt` (gleicher Ordner). Werte mit „(?)“ waren im Scan nicht sicher lesbar.

## 1. Was ist der Modul?

Zentrale Verarbeitungseinheit (ZVE, CPU-Karte) des Mikrorechner-Modulsystems MMS 16, Basis-CPU des
Arbeitsplatzcomputers **A 7100** und des Intelligenten Grafischen Terminals **IGT**.
Doppeleuropakarte 233,4 × 160 mm, 6-Lagen-Multilayer (LP-Typ 031-0350), Bauhöhe max. 13,5 mm, Raster 20,32 mm.
Versorgung: +5 V ca. 3,0 A, +12 V ca. 0,05 A, ca. 16 W.

Varianten (S. 19):

| Variante | BLP-Typ-Nr. | Bestückung |
|---|---|---|
| 1 | 031-035010 | 4 × K573RF4 mit A 7100-Monitor (Auslieferzustand) |
| 2 | 031-035020 | ohne EPROM (OEM) |
| 3 | 031-035050 | 4 × K573RF4 mit IGT-Monitor |

## 2. Bauelemente (S. 21, 67) – sowjetisch/DDR, mit Intel-Äquivalent

| Typ | Funktion | Intel-Äquivalent |
|---|---|---|
| K1810WM86 | 16-bit CPU, Maximum-Modus (MN/MX = Low) | 8086 |
| K1810GF84 (2×) | CPU-Taktgenerator CTG (Quarz 14,745 MHz) und Bustaktgenerator BTG (Quarz 9,832 MHz) | 8284 |
| KR580WG88 (2×) | Lokalbus-Controller LBC und Systembus-Controller SBC | 8288 |
| KR580WG89 | Busarbiter ARB | 8289 |
| KR580WN59A | PIC (Master) | 8259A |
| KR580WI53 | PIT (Timer/Baudrate) | 8253 |
| KR580WW55A | PPI (Centronics + Steuerbits) | 8255A |
| KR580WW51A | USART (IFSS) | 8251A |
| DS8282 | Adressregister AR (Latch) | 8282 |
| DS8286 | Datentreiber CPU ↔ lokaler Datenbus | 8286 |
| DS8287 | Treiber lokal ↔ Systembus (Adresse/Daten, invertierend) | 8287 |
| 74S571 (Y622) | PROM 512×4: PROM-ZPS-Adressdekoder („PZA-Dekoder“) | – |
| 74LS175 | WAIT-Generator | – |
| 74LS123 | Timeout-Monoflop (ca. 10 ms) | – |
| K573RF2/RF3/RF4 | EPROM 2K×8 / 4K×8 / 8K×8 (2716/2732/2764), 4 DIL-28-Fassungen | – |
| optional K1810WM87 | Arithmetikprozessor (8087), über Durchkontaktierung vorbereitet | 8087 |

Sonst LS-TTL und S-TTL Standardlogik. Optokoppler für die IFSS-Stromschleifen.

## 3. Blockschaltbild (Bild 3-1, S. 23)

CPU → AD(19:0) → **AR** (DS8282, mit ALE vom LBC) → lokaler Adressbus **AB(13:0)H** (hex, also A19..A0) → DS8287 → System-Adressbus **/ADR(13:0)H** an X1.
CPU-AD → DS8286 → lokaler Datenbus **DB(F:0)H** → DS8287 (3 Stück: /DAT(7:0), /DAT(F:8), Byte-Swap) → **/DAT(F:0)H** an X1.
Am lokalen Bus hängen: PROM (max. 32 KB) mit PROM-ZPS-Dekoder 74S571, E/A-Adressdekoder, PIC, PIT, USART (mit IFSS-Logik → X3), PPI (mit Wickelfeld → X5 Centronics), ZPS-Anschluss X2.
CPU-Status /S(2:0) → LBC (WG88) und SBC (WG88) + ARB (WG89). SBC liefert /INTA, /IOWC, /IORC, /MWTC, /MRDC; ARB /CBRQ, /BREQ, /BUSY, /BPRO, /BPRN.
CTG (GF84) mit Reset-Logik, RDY-Steuerung (RDY1 lokal, RDY2 Systembus via /XACK), WAIT-Generator WG.
BTG (GF84, 9,832 MHz) erzeugt /BCLK und /CCLK.
Interrupt-Matrix (Wickelfeld) → PIC IRQ(7:0) → INTR; NMI-Oderung (CNMI) → NMI.

Hinweis Notation: Signale mit „H“-Suffix sind hexadezimal nummeriert, z. B. AB(13:0)H = AB19..AB0, DB(F:0)H = DB15..DB0.

## 4. Takte, Reset, Ready (S. 25–30)

- CPU-Takt CLK 4,915 MHz (= 14,745 MHz / 3, Tastverhältnis High:Low 1:2), auch für LBC/SBC/ARB. OSC (14,745 MHz) auf X2:A05.
- PCLK 2,4575 MHz für den USART vom CTG.
- Bustakte /BCLK und /CCLK 9,832 MHz vom BTG (OSC-Ausgang), über Wickelbrücken abschaltbar; DIL-Schalter S1 schaltet BTG-OSC für Prüfzwecke ab, externe Einspeisung dann über X2:C04.
- Externer Takt: EFI (X4:B06), CSYN (X4:A06), /SEL-EFI (X4:A08, Low = extern).
- Reset: RC-Glied an /RES des CTG, /AUX-RESET über X4:B02; /INIT über Open-Collector auf X1:C10 (≥ 5 ms). Start bei FFFF0H.
- RDY1 + /AEN1: lokaler Bus (/RDY1C über X4:A07). RDY2 + /AEN2: Systembus, /XACK; /AEN2 von /SB-AEN des Arbiters, /RDY2C über X4:B05.
- WAIT-Generator (74LS175) erzeugt T2, T4, /AENG; fügt automatisch 1 Wartetakt bei PROM-, ZPS- und lokalen E/A-Zugriffen ein.
- Timeout 74LS123 ca. 10 ms, gestartet mit jedem ALE, abschaltbar mit /CTIME = Low (X4:A05); TIME-OUT kann über die Interrupt-Matrix (X844) einen Interrupt auslösen.

## 5. Speicher (S. 41–46)

| Bereich | Nutzung |
|---|---|
| 00000–1FFFF | ZPS (Zweiportspeicher an X2, max. 128 KB), sonst Systembus |
| 20000–F7FFF | Systembus |
| F8000–FDFFF | Systembus oder lokaler EPROM (je nach Bestückung) |
| FE000–FFFFF | immer lokaler EPROM |

/ADR(17:14)H (A23..A20) des Systembusses werden nicht bedient.

EPROM-Bestückung (Tab. 3-6/7-9/7-10, S. 42, 75–76): 2×/4× K573RF2 = 4/8 KB, 2×/4× K573RF3 = 8/16 KB, 2×/4× K573RF4 = 16/32 KB (A 7100: 4 × K573RF4 = 32 KB, F8000–FFFFF).
Adresslage: FE000 (4×RF2), FC000 (4×RF3), F8000 (4×RF4). Zwei Fassungen High-Byte, zwei Low-Byte; Chip-Selects /PCS0, /PCS1 aus CS-EPROM und /EN-EPROM.
24-polige EPROMs so stecken, dass Pin 12 des ICs auf Pin 14 der 28-poligen Fassung liegt. Max. Zugriffszeit 390 ns.
Wickelbrücken PROM-Größe: Dekoder X720–X723 (A8/A7), lokaler PROM X715–X719 (Tabellen 7-9, 7-10).

PROM-ZPS-Dekoder 74S571 (Y622): Ausgänge O1 = /EN-EPROM, O2 = CS-EPROM, O3 = /ZPS-P (ZPS-Prüfung), O4 = /ZPS. /ZPS ∧ AB(13) → /LB-ZPS-REQ. Inhalt (Bittabelle) in Anlage 4, S. 133–135 (Scan schwer lesbar).

## 6. E/A (S. 46–49, Tab. 3-9 bis 3-11)

Lokale E/A 00C0–00DF (nicht über den Systembus erreichbar): der Dekoder spricht an bei AB(F:8)=0, AB(7:6)=1, AB(5)=0 → /IO-AACK; CS-Dekoder aus AB(4:3). Alle lokalen Register 8 bit, gerade Adressen.

| Adresse | Baustein | Funktion |
|---|---|---|
| 00C0 / 00C2 | PIC KR580WN59A | ICW1/OCW2/OCW3, Status · ICW2-4/OCW1 |
| 00C8 / CA / CC / CE | PPI KR580WW55A | Port A / B / C / Control |
| 00D0 / D2 / D4 / D6 | PIT KR580WI53 | Zähler 0 / 1 / 2 / Control |
| 00D8 / 00DA | USART KR580WW51A | Daten / Mode-Command-Status |
| 0000, 0002, 0040, 0042 | OPS (Speichermodul) | Fehlerregister (extern, A 7100) |
| 0100 / 0101 | KES | Wake-up Kanal 1/2 (A 7100) |
| 0200 / 0202 | ABS oder KGS | Status / Daten (A 7100) |

## 7. Interrupts (S. 50–57, 78–80)

- Master-PIC, kaskadierbar über Systembus auf bis zu 64 Ebenen; NBV- und BV-Interrupts. A 7100: PIC-Typen 32–39.
- NMI-Quellen: /PFIN (X1:A05, über X742–X743), /ZPS-NMI (X2:A08), weitere über X815/X816; per PPI PC7 maskierbar (X901–X923).
- PIT-Ausgänge: OUT0 = TMR0-INTR (X842, auch X914 zur Kaskadierung), OUT1 = TMR1-INTR (X841). USART BRK-INTR (X848), SI-RX-INTR, SI-TX-INTR.
- PPI PC1 → SB-INTR-OUT: Software-Interrupt auf den Systembus /INT(7:0).
- Interrupt-Matrix-Wickelstifte: Systembus /INT0..7 = X807, X808, X813, X826, X806, X812, X835, X827; PIC IRQ0..7 u. a. X823, X843, X829, X810, X825, X828, X814, X811 (Tab. 7-15, S. 78).

A 7100-Belegung (Anlage 5, S. 136): IR0 reserviert, IR1 BRK-INTR (BREAK-Taste), IR2 TMR0-INTR (Timer), IR3 /INT3 (ASP oder User), IR4 PB-INTR (Drucker, PPI), IR5 /INT5 (KES), IR6 SI-RX-INT (USART Empfang), IR7 /INT7 (ABS/KGS).

## 8. PPI-Portbelegung (Tab. 3-16, S. 64)

- Port A (Eingang): PA0 PBUSY, PA1 SELECT, PA2 /FAULT, PA3 PE, PA6 /HIGH, PA7 /LOW (Paritätsfehler vom ZPS K 2071).
- Port B: PDAT1..8 zum Drucker (über PI-T/R auch als Eingang).
- Port C: PC0 PB-INTR, PC1 SB-INTR-OUT oder /TEST oder GATE0-CTL oder /EXT-CLK, PC2 /ACK (Eingang), PC3 /STROBE, PC4 /OVERRIDE oder PI-T/R, PC5 SET-DC-OFF, PC6 TONE, PC7 NMI-MASK oder /NMI-DIS.

## 9. PIT/USART

PIT-Eingangstakte wählbar 2458,0 / 1229,0 / 614,5 / 153,6 / 76,8 kHz (aus Bustakt geteilt, Wickelfeld X9xx). Zähler 2 = Baudratentakt TXC/RXC für den USART.
A 7100: C0 = 1,229 MHz, C1 = 153,6 kHz, C2 = 1,229 MHz; USART Faktor 16 → 9600 Bd.
IFSS: 20-mA-Stromschleifen (TGL 42886), Opto-getrennt, aktiv/passiv per Wickelbrücken (Tab. 7-13), max. 9600 Bd bei 500 m.

## 10. Steckverbinder (Anlage 2, S. 119–127)

**X1 – Systembus MMS 16** (96-pol. DIN 41612, Reihe a/b/c; nur Kontakte 1–32 genutzt):

| Pin | a | b | c |
|---|---|---|---|
| 1 | /MRDC | /BCLK | /IORC |
| 2 | /MWTC | GND | /IOWC |
| 3 | /BPRN | /BUSY | /INTA |
| 4 | /BPRO | /CBRQ | /BREQ |
| 5 | – | – | ALE |
| 6 | – | GND | – |
| 7 | /INT0 | /INT1 | /INT2 |
| 8 | /INT3 | /INT4 | /INT5 |
| 9 | /INT6 | GND | /INT7 |
| 10 | – | /XACK | /INIT |
| 11 | +5V | – | – |
| 12 | +5V | +12V | +12V |
| 13 | – | GND | – |
| 14 | +5V | – | – |
| 15 | +5V | – | – |
| 16 | /ADR0 | /ADR1 | /ADR2 |
| 17 | /ADR3 | GND | /ADR4 |
| 18 | /ADR5 | /ADR6 | /ADR7 |
| 19 | /ADR8 | /ADR9 | /ADRA |
| 20 | /ADRB | GND | /ADRC |
| 21 | /ADRD | /ADRE | /ADRF |
| 22 | /ADR10 | /ADR11 | /ADR12 |
| 23 | /ADR13 | GND | – |
| 24 | – | – | +5V |
| 25 | – | /BHEN | +5V |
| 26 | – | GND | /CCLK |
| 27 | /DAT0 | /DAT1 | /DAT2 |
| 28 | /DAT3 | /DAT4 | /DAT5 |
| 29 | /DAT6 | GND | /DAT7 |
| 30 | /DAT8 | /DAT9 | /DATA |
| 31 | /DATB | /DATC | /DATD |
| 32 | /DATE | GND | /DATF |

Text nennt zusätzlich /PFIN an X1:A05, /BCLK-Ausgabe X1:B01, /CBRQ X1:B04, /BPRO X1:A04, /CCLK X1:C26, ALE X1:C05, /INIT X1:C10.
(Widerspruch zur Tabelle bei A05/C26 möglich, beim Schaltplan-Lesen prüfen.)

**X2 – ZPS-Anschluss** (96-pol. DIN 41612):

| Pin | a | b | c |
|---|---|---|---|
| 1 | /MEM-RD | – | /ZPS-PR |
| 2 | /ADV-MEM-WRT | GND | /ALES |
| 3 | /PROM-LOCK | /ABENC | T4 |
| 4 | – | ZPS-LOCK | CLK-TEST |
| 5 | OSC | – | READY |
| 6 | /SB-RAM-RD | GND | /ALEC |
| 7 | /CSC-DB | /IO-RD | /LB-ZPS-ACK |
| 8 | /ZPS-NMI | /LOW | /SB-RAM-DATA-EN |
| 9 | ZPS-INTR | GND | /HIGH |
| 10 | – | /IO-WT | NMI-MASK |
| 11 | +5V | – | – |
| 12 | +5V | +12V | +12V |
| 13 | – | GND | /SB-AEN |
| 14 | +5V | – | – |
| 15 | +5V | /CSC-ADR | /MBHEN |
| 16 | AB0 | AB1 | AB2 |
| 17 | AB3 | GND | AB4 |
| 18 | AB5 | AB6 | AB7 |
| 19 | AB8 | AB9 | ABA |
| 20 | ABB | GND | ABC |
| 21 | ABD | ABE | ABF |
| 22 | AB10 | AB11 | AB12 |
| 23 | AB13 | GND | ZPS-DIR |
| 24 | /LB-ZPS-REQ | /SB-RAM-MODE | +5V |
| 25 | /ZPS-CS | /CLK-T4 | +5V |
| 26 | – | GND | – |
| 27 | DB0 | DB1 | DB2 |
| 28 | DB3 | DB4 | DB5 |
| 29 | DB6 | GND(?) | DB7 |
| 30 | DB8 | DB9 | DBA |
| 31 | DBB | DBC | DBD |
| 32 | DBE | GND | DBF |

**X3 – IFSS** (Sub-D 25 Buchse): 1 GND/Schirm (über X701–X702), 10 SD−, 13 ED−, 14 ED+, 19 SD+, Rest frei.

**X4 – Frontpaneel/Prüfung** (26-pol. EFS-SK 102/26):

| Kontakt | A | B |
|---|---|---|
| 1 | GND | TONE |
| 2 | SET-DC-OFF | /AUX-RESET |
| 3 | /S2L | /S1L |
| 4 | /S0L | – |
| 5 | /CTIME | /RDY2C |
| 6 | CSYN | EFI |
| 7 | /RDY1C | – |
| 8 | /SEL-EFI | – |
| 9 | QS1 | /TEST |
| 10 | /S0 | QS0 |
| 11 | /S2 | /S1 |
| 12 | RQ/GT0 | /LOCK |
| 13 | GND | – |

**X5 – Centronics** (Sub-D 25 Stecker DB25P): 1 /STROBE, 2–9 PDAT1–8, 10 /ACK, 11 PBUSY, 12 PE, 13 SELECT, 14 res. (/AUTOFEED), 15 /FAULT, 16 res. (/INITIALIZE oder +5V), 17 /SELECT-INPUT (zeigt Richtung Port B), 18–25 GND.

## 11. Einstellungen (Kap. 7, S. 71–81)

DIL-Schalter S1 (Prüfzwecke, BTG-OSC aus / externer Takt über X2:C04).
Steuereingänge (Tab. 7-3): /SEL-EFI X4:A08, /RDY1C X4:A07, /AUX-RESET X4:B02, /CTIME X4:A05, /RDY2C X4:B05, /ABENC X2:B03, /CSC-ADR X2:B15, /ALEC X2:C06, RQ/GT0 X4:A12, /PROM-LOCK X2:A03, ZPS-LOCK X2:B04, /ZPS-PR X2:C01.

Wickelbrücken für A 7100 und IGT (Tab. 7-21, S. 81) – Auslieferzustand:

| Nr. | Verbindung | Signal | Funktion |
|---|---|---|---|
| 1 | X726–X727 | CSYN = Low | keine Synchronisation |
| 2 | X902–X903 | PIT-C0 | 1,229 MHz für Zähler 0 |
| 3 | X926–X927 | PIT-C1 | 153,6 kHz für Zähler 1 |
| 4 | X904–X905 | PIT-C2 | 1,229 MHz für Zähler 2 |
| 5 | X836–X837 | /BCLK | Bustakt auf X1:B01 |
| 6 | X804–X820 | /CCLK | Konstanttakt auf X1:C26 |
| 7 | X720–X723 | A8 | 4 × K573RF4 |
| 8 | X722–X723 | A7 | 4 × K573RF4 |
| 9 | X717–X715 | ABC | A 7100-Monitor |
| 10 | X734–X735 | /CBRQ | auf X1:B04 |
| 11 | X738–X739 | ANYRQ = High | |
| 12 | X808–X824 | /BPRO | Busfreigabe an nächsten Arbiter |
| 13–17 | X703–X704, X706–X707, X709–X710, X712–X713, X701–X702 | EDD, EDE, SD−, SDD, Schirm | IFSS Sender/Empfänger aktiv |
| 18 | X928–X929 | PB-INTR | Port B-Interrupt über PC0 |
| 19 | X910–X922 | GATE0-CTL | PIT-Gate 0 |
| 20 | X932–X933 | /ACK | Centronics |
| 21 | X917–X918 | /STROBE | Centronics |
| 22 | X730–X731 | PI-T/R | Treiberrichtung PPI |
| 23 | X930–X931 | SET-DC-OFF | |
| 24 | X919–X920 | TONE | akustischer Geber |
| 25 | X901–X923 | /NMI-DIS | NMI-Maskierung |
| 26 | X911–X925 | /TEST = Low | |
| 27 | X816–X832 | /NMIOR = High | |
| 28 | X807–X815 | /SBNMI | OPS-Paritätsfehler als NMI über /INT0 |
| 29 | X742–X743 | /PFIN = High | |
| 30 | X843–X848 | BRK-INTR | BREAK-Interrupt |
| 31 | X829–X842 | TMR0-INTR | Interrupt von Zähler 0 |
| 32 | X810–X826 | /INT3 | Ebene 3, ASP |
| 33 | X809–X825 | PB-INTR | Ebene 4 |
| 34 | X812–X828 | /INT5 | Ebene 5, KES |
| 35 | X814–X830 | SI-RX-INTR | USART-Empfang |
| 36 | X811–X827 | /INT7 | Ebene 7, ABS/KGS |
| 37 | X803–X823 | IRQ0 = Low | |
| 38 | X740–X741 | ALE | ALE auf X1:C05 |

Weitere Einzeltabellen: CPU-Takt (7-4), Timeout (7-5), PIT (7-6/7-7), Bustakte (7-8), Arbiter-Betriebsart X733–X739 (7-11), Priorität X736/X737, X808–X824 (7-12), IFSS (7-13), Parallelport X729–X732 (7-14), Interrupt-Matrix (7-15 bis 7-20).

A 7100-Initialisierung (S. 82–85): Bitbilder für USART-Mode/Command, PIT (Zähler 2 Modus 3, binär, LSB dann MSB → 9600 Bd), PPI-Steuerwort und PIC ICW1–ICW4/OCW1 (Einzel-PIC, nicht kaskadiert, Typen 32–39). Die Bitbilder sind im Scan teils unleserlich und hier nicht übernommen.

## 12. Inhalt, der für Ziel 2 (KiCad-Schaltplan K2771.10) wichtig ist

1. Vollständige Bauteilliste der Logik (Abschnitt 2) und Steckverbinder-Pinouts X1–X5 (Abschnitt 10) sind gesichert.
2. Die Wickelstift-Nummern X7xx/X8xx/X9xx und DIL-Schalter S1 sind Bauteile im Schaltplan; Tab. 7-21 gibt die Standardbrücken.
3. Die Signalnamen in Anlage 3 (S. 128–131) sind dieselben, die im gescannten Schaltplan stehen (z. B. /LB-ADR, /PROM-IO-EN, /SB-RAM-MODE, LBC-DT/R, /CSC-DB, /CSC-SW, /DIR-SB-DA).
4. Nicht im Handbuch: Bauteilreferenzen (D-Nummern) und genaue Gatterverdrahtung – die müssen aus den Scans `schematics/K2771.10/scan/ZVE10_*.TIF` kommen.

## 13. Grenzen dieser Zusammenfassung

- Anlage 1 (Befehlsliste 8086, S. 89–118) nur überflogen, für den Schaltplan nicht relevant.
- Anlage 4 (PROM-Inhalt 74S571) im Scan schlecht lesbar; besser aus einem PROM-Dump bestimmen, falls vorhanden.
- Einige Bitbilder in Kap. 7.6 und Tabellen mit Handschrift/Rauschen sind unsicher.
