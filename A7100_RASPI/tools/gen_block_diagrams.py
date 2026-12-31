"""Draws the two block diagrams of the Raspberry Pi card (../plan.md): the link test with a small FPGA board and the final card.

Usage: python3 gen_block_diagrams.py linktest|card en|de > ../pics/block-linktest.svg / ../pics/block-card.svg"""
import sys

WHAT, LANG = sys.argv[1], sys.argv[2]
T = lambda en, de: de if LANG == 'de' else en
INK, DIM = '#1d2733', '#51606f'
FILL = {'own': '#ffffff', 'pi': '#cfe3f5', 'fpga': '#dcebdc', 'a7100': '#e4e8ec', 'inner': '#ffffff', 'ext': '#f6f3ea'}
EDGE = {'own': '#28435e', 'pi': '#2a6aa8', 'fpga': '#2f7d43', 'a7100': '#51606f', 'inner': '#8a99a8', 'ext': '#a08a50'}
SIG = {'v3': '#2a6aa8', 'v5': '#c2571a', 'pwr': '#b3261e', 'i2c': '#7a4aa0', 'usb': '#51606f'}
out = []


def text(x, y, s, size=15, anchor='middle', color=INK, weight=400):
    out.append(f'<text x="{x}" y="{y}" font-size="{size}" text-anchor="{anchor}" fill="{color}" font-weight="{weight}">{s}</text>')


def block(x, y, w, h, kind, title, lines=(), size=15, title_size=17, top=False):
    out.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="7" fill="{FILL[kind]}" stroke="{EDGE[kind]}" stroke-width="2"/>')
    y0 = y + title_size + 7 if top else y + round((h - title_size - len(lines) * (size + 6)) / 2) + title_size - 2
    text(x + w / 2, y0, title, title_size, weight=700)
    for i, s in enumerate(lines):
        text(x + w / 2, y0 + (i + 1) * (size + 6), s, size)


def wire(points, sig, width=3, ends='>', dash=''):
    """points: corners; ends: '>' arrow at the end, '<>' at both ends, '' none"""
    c = SIG[sig]
    out.append('<path d="M' + ' L'.join(f'{x} {y}' for x, y in points) + f'" fill="none" stroke="{c}" stroke-width="{width}"'
               + (f' stroke-dasharray="{dash}"' if dash else '') + '/>')
    for tip, prev, on in ((points[-1], points[-2], '>' in ends), (points[0], points[1], '<' in ends)):
        if on:
            dx, dy = (tip[0] > prev[0]) - (tip[0] < prev[0]), (tip[1] > prev[1]) - (tip[1] < prev[1])
            s = round(5 + 0.7 * width)
            a = (tip[0] - dx * 2 * s - dy * s, tip[1] - dy * 2 * s - dx * s)
            b = (tip[0] - dx * 2 * s + dy * s, tip[1] - dy * 2 * s + dx * s)
            out.append(f'<path d="M{tip[0]} {tip[1]} L{a[0]} {a[1]} L{b[0]} {b[1]} Z" fill="{c}"/>')


def net(x, y, s, side):
    """supply label as in a schematic: same name = connected. side: 'l' label left of x, 'r' right, 'u' above, 'd' below"""
    w = len(s) * 8.6 + 16
    x0, y0 = {'l': (x - w - 16, y - 12), 'r': (x + 16, y - 12), 'u': (x - w / 2, y - 40), 'd': (x - w / 2, y + 16)}[side]
    end = {'l': (x - 16, y), 'r': (x + 16, y), 'u': (x, y - 16), 'd': (x, y + 16)}[side]
    out.append(f'<path d="M{x} {y} L{end[0]} {end[1]}" stroke="{SIG["pwr"]}" stroke-width="3"/>'
               f'<rect x="{x0:.0f}" y="{y0}" width="{w:.0f}" height="24" rx="4" fill="#fbe9e7" stroke="{SIG["pwr"]}" stroke-width="1.5"/>')
    text(round(x0 + w / 2), y0 + 17, s, 14, color=SIG['pwr'], weight=700)


def legend(x, y, items):
    for sig, label, w in items:
        out.append(f'<line x1="{x}" y1="{y}" x2="{x + 34}" y2="{y}" stroke="{SIG[sig]}" stroke-width="5"/>')
        text(x + 42, y + 5, label, 14, 'start', DIM)
        x += w


def linktest():
    text(40, 42, T('Link test on the table (task B6): Raspberry Pi and small FPGA board', 'Verbindungstest auf dem Tisch (Aufgabe B6): Raspberry Pi und kleines FPGA-Board'), 23, 'start', weight=700)
    text(40, 68, T('Tests protocol, speed and delays of the later card. No ZVE, no system bus, no level shifters.',
                   'Prüft Protokoll, Tempo und Wartezeiten der späteren Karte. Ohne ZVE, ohne Systembus, ohne Pegelwandler.'), 16, 'start', DIM)
    # Raspberry Pi
    block(230, 100, 400, 620, 'pi', 'Raspberry Pi 4B', [T('3.3 V at the 40-pin header', '3,3 V an der 40-poligen Leiste')], top=True)
    block(250, 165, 360, 105, 'inner', T('Test program on a reserved core', 'Testprogramm auf reserviertem Kern'),
          [T('sends and reads patterns, counts errors,', 'schreibt und liest Muster, zählt Fehler,'), T('later becomes the link of the emulator', 'wird später die Verbindung des Emulators')], 14, 15)
    block(250, 285, 360, 105, 'inner', T('Linux on the other cores', 'Linux auf den anderen Kernen'),
          [T('under full load (network, disk, web page),', 'unter Volllast (Netz, Platte, Webseite),'), T('restarted during the test', 'wird im Test auch neu gestartet')], 14, 15)
    block(250, 405, 360, 210, 'inner', T('40-pin header, 23 lines', '40-polige Leiste, 23 Leitungen'), (), 14, 15, top=True)
    block(250, 630, 360, 70, 'inner', T('USB-A socket', 'USB-A-Buchse'), ['openFPGALoader'], 14, 15)
    # FPGA board
    block(890, 100, 440, 620, 'own', 'Tang Nano 9K', [T('small FPGA board, about 27 EUR', 'kleines FPGA-Board, etwa 27 EUR')], top=True)
    block(910, 165, 400, 450, 'fpga', T('FPGA Gowin GW1NR-9', 'FPGA Gowin GW1NR-9'), (), 14, 16, top=True)
    block(930, 405, 170, 190, 'inner', T('Link', 'Verbindung'), [T('same protocol', 'gleiches Protokoll'), T('as on the card', 'wie auf der Karte'), T('(task C1)', '(Aufgabe C1)'), '', T('3.3 V pins only', 'nur 3,3-V-Pins')], 14, 15)
    for y, h, t, l in ((205, 88, T('Imitated bus of the ZVE', 'Nachgebildeter Bus der ZVE'), [T('cycles at 4.9 MHz with READY', 'Zyklen mit 4,9 MHz und READY')]),
                       (300, 88, T('Imitated requests of the KES', 'Nachgebildete Anfragen der KES'), [T('also while a CPU cycle waits', 'auch während ein CPU-Zyklus wartet')])):
        block(930, y, 360, h, 'inner', t, l + ([T('27 MHz oscillator on the board', '27-MHz-Oszillator auf dem Board')] if y == 205 else [T('answer has to come within 10 ms', 'Antwort muss in 10 ms da sein')]), 14, 15)
    block(1115, 405, 175, 90, 'inner', T('Delay counter', 'Wartezeit-Zähler'), [T('longest wait', 'längste Wartezeit'), T('of every kind', 'jeder Art')], 14, 15)
    block(1115, 505, 175, 90, 'inner', T('Sign of life', 'Lebenszeichen'), [T('LED flashes when', 'LED blinkt, wenn'), T('Linux is missing', 'Linux fehlt')], 14, 15)
    block(910, 630, 400, 70, 'inner', T('USB-C socket and programmer', 'USB-C-Buchse und Programmierer'), [T('first the program, then the supply', 'erst Programm laden, dann Versorgung')], 14, 15)
    # 23 lines
    rows = ((445, 'GPIO8–23', T('data D0–D15', 'Daten D0–D15'), '16', '<>'), (480, 'GPIO6, 7', T('read, write strobe', 'Lese-, Schreibimpuls'), '2', '>'),
            (515, 'GPIO4, 5', T('address A0, A1', 'Adresse A0, A1'), '2', '>'), (550, 'GPIO24–26', T('request, acknowledge', 'Anfrage, Quittung'), '3', '<>'))
    for y, pin, name, n, ends in rows:
        text(598, y + 5, pin, 14, 'end', DIM)
        wire([(612, y), (928, y)], 'v3', 7 if n == '16' else 3, ends)
        text(760, y - 8, f'{name} ({n})', 14)
    text(598, 595, 'GND', 14, 'end', DIM)
    wire([(612, 590), (928, 590)], 'usb', 5, '')
    text(760, 582, T('GND, several wires', 'Masse, mehrere Adern'), 14)
    text(760, 407, T('short wires, about 10 cm', 'kurze Steckkabel, etwa 10 cm'), 14, color=DIM)
    wire([(612, 665), (908, 665)], 'usb', 4, '>', '7 5')
    text(760, 652, T('USB cable, only to load the program', 'USB-Kabel, nur zum Programmieren'), 14)
    # outside
    block(20, 165, 160, 105, 'ext', 'PC', ['Ubuntu 24.04', T('SSH, web page', 'SSH, Webseite')], 14, 16)
    wire([(180, 217), (228, 217)], 'usb', 4, '<>')
    text(100, 292, T('over the network', 'über das Netzwerk'), 13, color=DIM)
    block(20, 320, 160, 85, 'ext', T('microSD card', 'microSD-Karte'), [T('Linux, test program', 'Linux, Testprogr.')], 14, 16)
    wire([(180, 362), (228, 362)], 'usb', 4, '<>')
    block(20, 460, 160, 85, 'ext', T('USB-C supply', 'USB-C-Netzteil'), ['5,1 V, 3 A' if LANG == 'de' else '5.1 V, 3 A'], 14, 16)
    wire([(180, 502), (228, 502)], 'pwr', 4)
    block(1370, 405, 170, 130, 'ext', T('Logic analyser', 'Logikanalysator'), [T('3 test signals,', '3 Messsignale,'), T('only if a fault', 'nur wenn ein Fehler'), T('is searched', 'gesucht wird')], 14, 16)
    wire([(1310, 470), (1368, 470)], 'v3', 3, '>', '7 5')
    block(1370, 620, 170, 90, 'ext', T('USB charger', 'USB-Ladegerät'), [T('5 V, own supply', '5 V, eigene Ver-'), T('during the test', 'sorgung im Test')], 14, 16)
    wire([(1368, 665), (1312, 665)], 'pwr', 4)
    # result and warnings
    block(40, 750, 730, 130, 'own', T('Passed when', 'Bestanden, wenn'), (), 15, 17, top=True)
    for i, s in enumerate((T('several hours of transfers without one error, Linux under full load', 'mehrere Stunden Übertragung ohne einen Fehler, Linux unter Volllast'),
                           T('every answer to the imitated KES well below 10 ms, no deadlock', 'jede Antwort an die nachgebildete KES weit unter 10 ms, kein Verklemmen'),
                           T('the FPGA notices a restart of Linux and goes on afterwards', 'das FPGA bemerkt den Neustart von Linux und arbeitet danach weiter'))):
        text(64, 802 + i * 25, '• ' + s, 15, 'start')
    out.append('<rect x="800" y="750" width="740" height="130" rx="7" fill="#fdf0e6" stroke="#c2571a" stroke-width="2"/>')
    text(1170, 774, T('Attention', 'Achtung'), 17, weight=700, color='#c2571a')
    for i, s in enumerate((T('Never connect it to the ZVE or X1: its pins do not stand 5 V.', 'Nie mit ZVE oder X1 verbinden: Die Pins vertragen keine 5 V.'),
                           T('Pins 79–86 and both buttons (pins 3, 4) have 1.8 V: leave them open.', 'Pins 79–86 und beide Taster (Pins 3, 4) haben 1,8 V: nicht anschließen.'),
                           T('One USB cable: at the Raspberry Pi to load, at the charger to test.', 'Ein USB-Kabel: zum Programmieren am Raspberry Pi, im Test am Ladegerät.'))):
        text(824, 802 + i * 25, '• ' + s, 15, 'start')
    legend(40, 912, (('v3', T('signals 3.3 V', 'Signale 3,3 V'), 190), ('usb', T('USB, network, GND', 'USB, Netzwerk, Masse'), 230), ('pwr', T('supply', 'Versorgung'), 150)))
    text(1540, 917, T('Pin numbers of the Raspberry Pi are a draft, final in task C1.', 'GPIO-Nummern sind ein Entwurf, endgültig in Aufgabe C1.'), 14, 'end', DIM)
    return 1560, 935


def card():
    text(40, 42, T('Final card in slot 4: block diagram', 'Endgültige Karte im Steckplatz 4: Übersichtsplan'), 23, 'start', weight=700)
    text(40, 68, T('Numbers at the lines are the numbers of signals. Red labels with the same name are connected.',
                   'Zahlen an den Linien: Anzahl der Signale. Rote Schilder mit gleichem Namen sind verbunden.'), 16, 'start', DIM)
    out.append('<rect x="330" y="95" width="1130" height="955" rx="10" fill="#f3f8f3" stroke="#2f7d43" stroke-width="3"/>')
    text(350, 122, T('New card, 4 layers, 233 × 160 mm', 'Neue Karte, 4 Lagen, 233 × 160 mm'), 16, 'start', '#2f7d43', 700)
    # A7100 side
    block(20, 130, 228, 260, 'a7100', T('ZVE, slot 3', 'ZVE, Steckplatz 3'), [T('original state, 4.9 MHz', 'Originalzustand, 4,9 MHz'), T('EPROMs: original ROM V1.1', 'EPROMs: Original-ROM V1.1')], top=True)
    block(35, 225, 198, 150, 'inner', T('Socket board', 'Sockelplatine'), [T('in the CPU socket over', 'im CPU-Sockel, über'), T('2 spare sockets,', '2 Schonsockel,'), T('series resistors', 'Serienwiderstände'), T('47–100 ohm', '47–100 Ohm')], 14, 16)
    block(20, 470, 228, 420, 'a7100', T('System bus X1', 'Systembus X1'), [T('backplane, slot 4', 'Rückverdrahtung, Platz 4'), '', T('KES with Gotek:', 'KES mit Gotek:'), T('reads and writes the', 'liest und schreibt den'), T('memory on this card', 'Speicher dieser Karte'), '', T('KGS, ABG, ASP, AFS:', 'KGS, ABG, ASP, AFS:'), T('unchanged', 'unverändert')], 14, top=True)
    text(134, 748, T('IDE LED: C11', 'IDE-LED: C11'), 14)
    text(134, 772, T('/BPRN–/BPRO: bridge', '/BPRN–/BPRO: Brücke'), 14)
    # level shifters
    block(365, 180, 250, 165, 'own', T('Level shifters, CPU', 'Pegelwandler CPU'), ['74LVC16245A', '5 V ↔ 3,3 V' if LANG == 'de' else '5 V ↔ 3.3 V', T('47 ohm at every line', '47 Ohm in jeder Leitung'), T('off while FPGA is empty', 'aus, solange FPGA leer')], 14)
    block(365, 470, 250, 165, 'own', T('Level shifters, X1', 'Pegelwandler X1'), ['74LVC16245A', T('address, data, control', 'Adressen, Daten, Steuerung'), T('33 ohm at every line', '33 Ohm in jeder Leitung'), T('/INIT over a transistor', '/INIT über Transistor')], 14)
    block(365, 660, 250, 125, 'own', T('Slow lines of X1', 'Langsame Leitungen X1'), [T('in: SN74LVC16244A', 'ein: SN74LVC16244A'), T('out: 74LVC273, 74LVC06A', 'aus: 74LVC273, 74LVC06A'), '/INT0–7, /LOCK, /INH …'], 14)
    # FPGA
    block(765, 180, 270, 605, 'fpga', 'FPGA', ['MachXO2 LCMXO2-7000HC-4', T('TQFP-144, about 100 of 106 pins', 'TQFP-144, etwa 100 von 106 Pins')], 14, 20, top=True)
    for y, h, t, l in ((265, 108, T('CPU bus cycles', 'Buszyklen der CPU'), [T('in step with CLK of the ZVE,', 'im Takt CLK der ZVE,'), T('fill cycles for the RUN LED', 'Füllzyklen für die RUN-LED')]),
                       (385, 88, T('Link to the Raspberry Pi', 'Verbindung zum Raspi'), [T('protocol as in the link test', 'Protokoll wie im Test')]),
                       (485, 108, T('Memory card on X1', 'Speicherkarte am X1'), [T('answers the KES with', 'antwortet der KES mit'), '/XACK']),
                       (605, 88, T('Reset, sign of life', 'Reset, Lebenszeichen'), [T('sees and pulls /INIT', 'sieht und zieht /INIT')]),
                       (700, 75, T('Recorder for bus cycles', 'Rekorder für Buszyklen'), [T('3 test signals', '3 Messsignale')])):
        block(780, y, 240, h, 'inner', t, l, 14, 15)
    # Raspberry Pi
    block(1175, 180, 260, 370, 'pi', 'Raspberry Pi 4B', [T('upside down in a cut-out', 'kopfüber in der Aussparung')], 14, 18, top=True)
    block(1190, 245, 230, 150, 'inner', T('Emulator, own core', 'Emulator, eigener Kern'), [T('V30 with brake', 'V30 mit Bremse'), T('RAM up to 992K', 'RAM bis 992K'), T('IDE with image files', 'IDE mit Image-Dateien'), T('ROM V2.6 as a file', 'ROM V2.6 als Datei')], 14, 15)
    block(1190, 410, 230, 125, 'inner', 'Linux', [T('web interface, updates,', 'Webseite, Updates,'), T('debugger, daily states', 'Debugger, Tagesstände'), T('starts from microSD', 'startet von microSD')], 14, 15)
    # I2C chain
    block(1175, 640, 260, 185, 'own', T('I²C bus', 'I²C-Bus'), [T('clock chip with battery', 'Uhr mit Batterie'), T('voltages and temperature', 'Spannungen, Temperatur'), T('port expander: 2 LEDs,', 'Portbaustein: 2 LEDs,'), T('3 spare inputs', '3 freie Eingänge'), T('free connector', 'freier Stecker')], 14)
    # supply
    block(365, 825, 250, 95, 'own', T('Protection +5 V', 'Schutz für +5 V'), ['TPS25947: ' + T('fuse,', 'Sicherung,'), T('overvoltage, soft start', 'Überspannung, Sanftanlauf')], 14)
    block(365, 945, 250, 80, 'own', T('Regulator 3.3 V', 'Regler 3,3 V'), [T('for FPGA, level shifters', 'für FPGA, Pegelwandler')], 14)
    # measuring header
    block(765, 835, 270, 125, 'own', T('Measuring header', 'Messleiste'), [T('3 × SN74LVC16244A, 330 ohm', '3 × SN74LVC16244A, 330 Ohm'), T('31 CPU, 6 X1, 3 FPGA signals', '31 CPU-, 6 X1-, 3 FPGA-Signale'), T('2 GND loops for the scope', '2 Masseösen fürs Oszilloskop')], 14)
    block(1175, 905, 260, 95, 'own', T('Service pins', 'Serviceanschlüsse'), [T('JTAG, serial console,', 'JTAG, serielle Konsole,'), T('+5 V for the bench', '+5 V für den Tisch')], 14)
    # wires
    wire([(235, 262), (363, 262)], 'v5', 9, '<>')
    text(289, 205, T('CPU cable', 'CPU-Kabel'), 13, weight=700)
    text(288, 226, T('50 wires', '50 Adern'), 13, color=DIM)
    text(288, 244, '20 cm', 13, color=DIM)
    text(288, 288, '31', 15, weight=700)
    wire([(617, 262), (763, 262)], 'v3', 7, '<>')
    text(690, 250, '31', 15, weight=700)
    wire([(250, 552), (363, 552)], 'v5', 9, '<>')
    text(288, 538, '48', 15, weight=700)
    wire([(617, 552), (763, 552)], 'v3', 7, '<>')
    text(690, 540, '32', 15, weight=700)
    text(690, 580, T('address and data', 'Adressen und Daten'), 13, color=DIM)
    text(690, 597, T('one after the other', 'nacheinander'), 13, color=DIM)
    wire([(250, 722), (363, 722)], 'v5', 6, '<>')
    text(288, 710, '16', 15, weight=700)
    wire([(617, 722), (763, 722)], 'v3', 4, '<>')
    text(690, 710, '2 + 16', 15, weight=700)
    text(690, 745, T('uses the lines', 'nutzt Leitungen'), 13, color=DIM)
    text(690, 762, T('of X1 above', 'von X1 oben'), 13, color=DIM)
    wire([(1037, 429), (1173, 429)], 'v3', 7, '<>')
    text(1105, 415, '23', 15, weight=700)
    text(1105, 455, '3,3 V' if LANG == 'de' else '3.3 V', 13, color=DIM)
    wire([(1305, 552), (1305, 638)], 'i2c', 4, '<>')
    text(1318, 600, 'SDA, SCL', 14, 'start')
    wire([(1173, 740), (1105, 740), (1105, 650), (1037, 650)], 'i2c', 4)
    text(1105, 762, T('programs', 'programmiert'), 13, color=DIM)
    text(1105, 779, T('the FPGA', 'das FPGA'), 13, color=DIM)
    wire([(900, 787), (900, 833)], 'v3', 3)
    text(912, 816, '3', 15, 'start', weight=700)
    wire([(250, 860), (363, 860)], 'pwr', 6)
    text(288, 847, '+5 V', 14, weight=700, color=SIG['pwr'])
    net(617, 872, '+5V_PI', 'r')
    net(617, 985, '3V3_IO', 'r')
    wire([(490, 922), (490, 943)], 'pwr', 4)
    net(1175, 215, '+5V_PI', 'l')
    net(1175, 315, '3V3_PI', 'l')
    net(840, 180, '3V3_IO', 'u')
    net(960, 180, '3V3_PI', 'u')
    net(490, 180, '3V3_IO', 'u')
    net(490, 470, '3V3_IO', 'u')
    # outside right
    block(1510, 175, 190, 95, 'ext', T('Home network', 'Heimnetz'), [T('web page for PC', 'Webseite für PC'), T('and phone', 'und Handy')], 14, 16)
    wire([(1437, 222), (1508, 222)], 'usb', 5, '<>')
    text(1486, 208, 'RJ45', 13, color=DIM)
    block(1510, 310, 190, 115, 'ext', T('Card reader', 'Kartenleser'), [T('CF card, behind the', 'CF-Karte, hinter der'), T('housing cover', 'Gehäuseabdeckung')], 14, 16)
    wire([(1437, 367), (1508, 367)], 'usb', 5, '<>')
    text(1486, 353, 'USB-A', 13, color=DIM)
    block(1510, 465, 190, 75, 'ext', T('2nd USB-A port', '2. USB-A-Buchse'), [T('free, rescue stick', 'frei, Rettungsstick')], 14, 16)
    wire([(1437, 502), (1508, 502)], 'usb', 5, '<>')
    block(1510, 640, 190, 160, 'ext', T('Slot panel', 'Slotblech'), [T('LED READY (from FPGA)', 'LED READY (vom FPGA)'), T('LED CF', 'LED CF'), T('LED ATTENTION', 'LED ACHTUNG'), T('boot button', 'Boot-Taster')], 14, 16)
    wire([(1437, 720), (1508, 720)], 'v3', 3, '<>')
    block(1510, 850, 190, 95, 'ext', T('Logic analyser', 'Logikanalysator'), [T('5 pods, 40 channels', '5 Pods, 40 Kanäle')], 14, 16)
    wire([(1037, 872), (1508, 872)], 'v3', 5, '>')
    text(1105, 860, '40', 15, weight=700)
    legend(40, 1085, (('v5', T('signals 5 V', 'Signale 5 V'), 160), ('v3', T('signals 3.3 V', 'Signale 3,3 V'), 170), ('pwr', T('supply', 'Versorgung'), 150), ('i2c', T('I²C bus', 'I²C-Bus'), 130),
                      ('usb', T('network, USB', 'Netzwerk, USB'), 160)))
    text(1700, 1090, T('Draft: part numbers and numbers of lines are final after tasks C1 and E1 to E3.', 'Entwurf: Bauteile und Anzahl der Leitungen sind erst nach C1 und E1 bis E3 endgültig.'), 14, 'end', DIM)
    return 1720, 1110


W, H = {'linktest': linktest, 'card': card}[WHAT]()
print(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}" font-family="DejaVu Sans, Arial, sans-serif">'
      f'<rect width="{W}" height="{H}" fill="#ffffff"/>' + ''.join(out) + '</svg>')
