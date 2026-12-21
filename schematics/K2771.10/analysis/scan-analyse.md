# Analyse der Schaltplan-Scans ZVE K2771.10 (und Vergleich K2771.30)

Stand: 2026-12-21. Grundlage: `schematics/K2771.10/scan/*.TIF`, `schematics/K2771.30/scan/*.TIF`.
Bauteil-Zuordnungen mit "?" sind Vermutungen und müssen mit Handbuch / Platine geprüft werden.

## 1. Dateien und Scan-Eigenschaften

| Datei | Größe (px) | Inhalt |
|---|---|---|
| ZVE10_1_li / _re | 5071×5883, 1 bit | Blatt 1, linke / rechte Hälfte |
| ZVE10_2_li / _re | 5071×5883, 1 bit | Blatt 2, links / rechts |
| ZVE10_3_li / _re | 5071×5883, 1 bit | Blatt 3, links / rechts |
| ZVE30_1_li / _re | 4791/5071×5883, 1 bit | K2771.30 Blatt 1 (nur Blatt 1 vorhanden) |

- Jedes Blatt ist in **zwei Hälften** gescannt, die sich um ca. 2–3 Rasterspalten überlappen
  (links Spalten 1–9, rechts ca. 7–16). Für die Arbeit sollten die Hälften zusammengesetzt werden.
- DPI-Tag (1270) ist falsch; realistisch ~300 dpi. Für KiCad irrelevant, nur für Maßstab.
- Reine Schwarz/Weiß-Scans (1 bit), daher keine Graustufen-Reserven bei schwachen Stellen.

## 2. Zeichnungskopf

- **K2771.10:** "Leiterplatte (ZVE) K2771.10, Typ 031-0350, Stromlaufplan", Zeichnungs-Nr.
  **1.31.035010.1/104**, VEB Robotron-Elektronik Dresden, 1985, Änderungen bis 6/87 (56AC186, 56AC63, P457).
  3 Blätter.
- **K2771.30:** "ZVE-K2771.30, Typ 031-0350 30, Stromlaufplan", Nr. **1.31.035030.2/104**, 1987,
  Änderung 56AC305 (8/87). Blatt 1 ist inhaltlich fast identisch mit K2771.10 Blatt 1, aber
  **deutlich besser lesbar** am rechten Rand (Steckverbinder-Belegung). Gute Referenz.

## 3. Zeichnungskonventionen (Robotron)

- Bauteilsymbole tragen **Typkurzzeichen** (z.B. `T504`, `U288`, `Q330`) und einen
  **Positionscode** (z.B. `FNCW`, `AHDS`, `CWCL`) = Lage auf der Leiterplatte. Es gibt
  **keine** fortlaufenden Referenzen wie D1, D2. Für KiCad müssen Referenzen vergeben werden
  (Vorschlag: `D_<Positionscode>`, z.B. `D_FNCW`, Positionscode zusätzlich als Feld).
- Pins zweistellig (`01`..`40`). `A` = +5 V, `B` = Masse, `D` = weitere Spannung (Blatt 3,
  vermutlich −5 V oder +12 V, zu prüfen).
- `H1`, `H2`, `H3` = Konstant-High-Signale aus T504-Gattern (Blatt 3).
- Handgeschriebene Zahlen an Leitungen (z.B. 503, 250, 566) = **Netznummern**.
- `X1:A07`, `X2:B04` … = Steckverbinder X1..X5, Reihe A/B/C, Pin.
- `Q31(01)`, `G15(03)` … = **Blattübergänge**: Übergangsnummer und Zielblatt.
- `X7xx`, `X8xx`, `X9xx` = Lötbrücken / Wickelstifte (Jumper).
- Busse als dicke Linien, z.B. `AB(13:1)H`, `AD(13:0)H`, `DB(F:0)H`.

## 4. Blattstruktur und Funktionsblöcke

### Blatt 1 — CPU und Systembus-Anschaltung
- **Q330** (40-pol.) = CPU **K1810WM86 / 8086**, Pos. AHDS (Max-Mode, MN/MX an B).
- **U284** = Taktgenerator **8284** (CTG), Quarz/Kondensator C601, RDY-Logik.
- **U288** ×2 = Buscontroller **8288**: "SBC" (Systembus) und "LBC" (lokaler Bus).
- **U289** = Busarbiter **8289** ("ARBITER", Pos. FLDI).
- **U282** ×3 = Adresslatch **8282** ("AR"), AB0..AB13 / ADR-Signale.
- **U287** ×2 + **U226** = invertierende Bustreiber **8287** und **8226** zum Systembus (/ADR0../ADR13).
- **K175** = 74LS175 (WG, Wartezyklus-Generator?), Flipflops **T574** (RDYFF1/2).
- **M125** ×n = 74125, Tri-State-Puffer (Zeitglieder-Kette unten).
- Viele Gatter T500/T502/T504/T508/T510/T138/T302/T304/T551.
- Rechter Rand: Steckverbinderleiste X1/X2/X4 mit Adress-, Steuer- und Statussignalen.

### Blatt 2 — Speicher und Peripherie
- **Q212** ×4 = (E)PROM 28-pol. (2764 / 27128?), Pos. CGCL, BOCL, AWCL, AHCL; Bänke 1)–4),
  A0..A12, Pin 26 per Brücke (A13/Vcc).
- **Y622** = Bipolar-PROM (Adressdekoder, Pos. CWCL) für /EN-EPROM, CS-EPROM, /ZPS-P, /ZPS.
- **M155** = 74155 Dekoder (/CS 8259, 8253, 8255, 8251).
- **T123**, **T330** = 74123 / 74LS30(?) für I/O-Adressdekodierung.
- **Q335** = Timer **8253** (PIT), **Q334** = USART **8251** (TXD/RXD/DTR/RTS),
  **Q337** = PPI **8255** (Druckerschnittstelle: PDAT1..8, /STROBE, PBUSY, SELECT, PE).
- **U286** = Bustreiber **8286** für Druckerdaten (PDAT).
- **U281?** BTG = zweiter Taktgenerator **8284** (Baudtakt, Quarz V6), **K193** ×2 = 74193
  Teiler (C-153,6 kHz, C-123 MHz?, C-246 MHz?, C-983 MHz – Frequenzangaben teils unleserlich).
- **P450** ×3 = Leitungstreiber/-empfänger (IFSS/V.24?), Optokoppler **V101, V102** (V4-Gehäuse,
  6-pol.), Transistor V2/V3, Dioden V301/V302 → serielle Schnittstelle (X3: ED±, SD±).
- **N140** ×2 = 7440 (Leistungs-NAND).
- Unten Tabelle "BLP-Typ 1) 2) 3) 4)" = Bestückungsvarianten.

### Blatt 3 — Interrupt, Datenbus-Treiber, Stromversorgung, Pinbilder
- **Q340** ×2 = Interrupt-Controller **8259** (Master/Slave, CAS0..2, IRQ0..7, /INT0../INT7 von X1).
- 8 × T504 Inverter für /INT0..7 mit Brückenfeld X8xx.
- **U286** ×2 + **U287** ×3 = Datenbus-Treiber **8286/8287** (AD0..ADF ↔ /DAT0../DATF an X1/X2).
- **M125** ×3, **K123** (74123 Monoflop, Time-Out).
- Stromversorgung: Steckerpins 5P/12P/00 (X1..X5), Abblockkondensatoren C101..C105,
  C502..C551, C201/C202.
- **Pinbild-Legende ("Draufsicht")** mit Gehäuse-Zuordnung — wichtig für KiCad-Footprints:
  - 14-pol.: T138, T302, T304, T308, T330, T500, T502, T504, T508, T510, T520, T551, T574, M125, N140, P450
  - 16-pol.: T123, K123, K175, K193, M155, U226, Y622
  - 18-pol.: U284; 20-pol.: U282, U286, U287, U288, U289
  - 28-pol.: Q340, Q334, Q212; 40-pol.: Q330, Q335(?), Q337(?)
  - V4 (Optokoppler 6-pol.), V1 (Transistor), V2/V3 (Dioden), R1/R2/R3 (Widerstandsnetzwerke SIL)

## 5. Vorläufige Typzuordnung (Robotron-Kurzzeichen → Standardtyp)

Vermutung: `T1xx`/`T3xx`/`T5xx` = 74-Serie (Standard / LS / S), `K` = LS-Zähler/FF, `M` = MSI,
`U2xx` = Intel-82xx-Busbausteine, `Q3xx` = Mikroprozessor-Peripherie.

| Kürzel | Vermutlich | Kürzel | Vermutlich |
|---|---|---|---|
| T500 | 74S00 | Q330 | 8086 (K1810WM86) |
| T502 | 74S02 | Q334 | 8251 USART |
| T504 | 74S04 | Q335 | 8253 PIT |
| T508 | 74S08 | Q337 | 8255 PPI |
| T510 | 74S10 | Q340 | 8259 PIC |
| T520 | 74S20 | Q212 | EPROM 2764/27128 |
| T551 | 74S51 | U226 | 8226 |
| T574 | 74S74 | U282 | 8282 |
| T302/T304/T308/T330 | 74LS02/04/08/30 | U284 | 8284 |
| T138 | 74LS138? (14-pol. laut Legende → eher 7438?) | U286/U287 | 8286/8287 |
| T123 / K123 | 74123 | U288 / U289 | 8288 / 8289 |
| K175 / K193 | 74LS175 / 74LS193 | Y622 | Bipolar-PROM (z.B. 74S287?) |
| M125 / M155 | 74125 / 74155 | N140 / P450 | 7440 / 75450? |

Diese Tabelle muss vor der KiCad-Erfassung mit dem Handbuch bzw. Bestückungsliste abgeglichen werden.

## 6. Lesbarkeitsprobleme

1. **Blatt 1 rechts, rechter Rand** (Steckverbinder X1/X2/X4, ~Spalte 15–16): stark verrauscht,
   Signalnamen und Pins kaum lesbar. → **Aus K2771.30 Blatt 1 übernehmen** (dort sauber lesbar),
   Abweichungen prüfen.
2. **Blatt 1 Mitte unten / rechte Hälfte**: grauer Rauschteppich über Datentreiber-Bereich;
   handgeschriebene Netznummern teilweise unklar.
3. **Blatt 2 rechts**: Bereich 8251/8255/Druckerschnittstelle mit nachträglichen Handeinträgen
   (TXD, RXD, Querverdrahtung) – Änderungsstand beachten. Frequenzangaben der Taktteiler unleserlich.
4. **Blatt 3 rechts**: Datenbus-Treiber und X1/X2-Pinliste am rechten Rand verrauscht.
5. **Falz/Knickstellen** (z.B. horizontaler Riss in Blatt 1 rechts auf Höhe der /ADR-Leitungen).
6. **Überlappungsbereich** der Hälften: Bauteile an der Schnittkante (z.B. zweite U288-Kopie,
   8253/8251, 8259) erscheinen doppelt – beim Zusammensetzen nicht doppelt erfassen.
7. Handschriftliche Netznummern (z.B. 3/8, 1/7, 5/6 verwechselbar).

## 7. Empfehlung für die KiCad-Erfassung

- Hierarchischer Plan mit 3 Unterblättern entsprechend Blatt 1–3; Blattübergänge `Qnn(xx)`
  als globale bzw. hierarchische Labels mit dem Signalnamen.
- Eigene Symbolbibliothek `zve-k2771.kicad_sym` für die Robotron-Typen (oder Standard-74xx-
  Symbole mit Feld "Robotron_Typ" und "Position").
- Erfassung blattweise, Spalte für Spalte (Raster 1–16), Netznummern als Kontrollliste nutzen.
- K2771.30 als Zweitquelle für unleserliche Stellen auf Blatt 1.
- Offene Fragen ans Handbuch: Typzuordnung, Spannung `D`, Bestückungsvarianten (BLP-Typ 1–4),
  Steckerbelegung X1–X5.
