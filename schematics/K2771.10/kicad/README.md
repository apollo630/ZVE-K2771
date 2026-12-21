# ZVE K2771.10 – KiCad-Schaltplan (rekonstruiert aus den Scans)

**Stand: erster Durchgang, Netzlisten-Plan.** Nicht für die Fertigung geprüft.

## Aufbau

| Datei | Inhalt |
|---|---|
| `K2771.10.kicad_pro` / `.kicad_sch` | Projekt und Wurzelblatt mit 3 hierarchischen Blättern |
| `blatt1.kicad_sch` | Blatt 1 – CPU, Takt/Reset/Ready, Buscontroller, Arbiter, Adressregister/-treiber |
| `blatt2.kicad_sch` | Blatt 2 – EPROMs, PROM-Dekoder, E/A-Dekoder, PIT, USART, PPI/Centronics, Bustakt, IFSS |
| `blatt3.kicad_sch` | Blatt 3 – PIC, Interrupt-Matrix, Datenbus-Treiber, Timeout, Versorgung, Steckverbinder X1–X5 |
| `zve.kicad_sym` | Symbolbibliothek der Robotron-Typen (Pinbelegung = Intel/TTL-Äquivalent) |
| `K2771.10.pdf` | PDF-Export zum Ansehen |
| `netlist/blatt*.net.txt` | **Quelle**: aus den Scans abgeschriebene Netzlisten (von Hand editierbar) |
| `netlist/offene-punkte.txt` | automatisch erzeugt: Netze mit nur einem Anschluss, unsichere Anschlüsse |

Die `.kicad_sch`-Dateien werden aus den Netzlisten erzeugt:

```
cd schematics/K2771.10/kicad
python3 ../../../tools/gen_kicad.py
```

Korrekturen deshalb in `netlist/*.net.txt` machen und neu erzeugen (KiCad 7 oder neuer).

## Konventionen

- Jedes IC ist **ein Gehäuse mit allen Pins**, die Verbindungen laufen über Netz-Labels
  (kein Nachzeichnen der Originalgrafik). Gatter sind nicht als Einzel-Units aufgeteilt.
- Referenzen: ICs `D1…`, Widerstandsnetzwerke `RN1…`; diskrete Bauteile und Stifte behalten die
  Plan-Bezeichnung (`R15`, `C601`, `V101`, `X724`). Der **Robotron-Positionscode** (z. B. `FNCW`) steht
  kursiv über jedem Symbol (Feld `Position`), das Äquivalent im Feld `Equivalent`.
- Netznamen: Signalname aus dem Plan (z. B. `/SB-AEN`), sonst `N<nr>` = handschriftliche Netznummer
  aus dem Scan, sonst `n_<…>` = lokales Hilfsnetz. `+5V` = A, `GND` = B, `+12V` = D.
- Ein **rotes „?“** am Pin = Verbindung unsicher gelesen (Liste in `offene-punkte.txt`).
- Steckverbinder X1–X5 nach Handbuch Anlage 2; Wickel-/Lötstifte X7xx–X9xx als einpolige Bauteile,
  Brücken (Tab. 7-21) sind **nicht** eingetragen.

## Bekannte Lücken (erster Durchgang)

- ca. 115 Netze haben nur einen Anschluss, ca. 150 Anschlüsse sind unsicher (siehe `offene-punkte.txt`).
  Schwerpunkte: Wartegenerator K175, Ready-Logik, USART-Steuerleitungen, IFSS-Treiber P450, Taktteiler K193.
- Position `SNBG` erscheint mit zwei Typen (T574 und T502) – vermutlich Lesefehler, als `SNBG_T502` geführt.
- Typzuordnung einiger Kürzel unsicher: `T123` (16-pol., kein 74123), `P450`, `T138` (7438?).
- CS/DIR der Datenbus-Treiber (U286/U287) aus Blattverweisen erschlossen.
- Abblockkondensatoren nur je einer stellvertretend (C101…C105, C502…C551, C201/C202).
