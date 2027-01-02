#!/usr/bin/env python3
"""Draws the two overview pictures of the bus document (../docs/Bus-Access.md): the K2771 in the original and with the Raspberry Pi card.

Usage: python3 gen_bus_overview.py original > ../pics/bus-overview-original.svg
       python3 gen_bus_overview.py raspi > ../pics/bus-overview-raspi.svg
Chips and positions: netlist of the K2771.10 (original/schematics/K2771.10/kicad/netlist); OPS: its manual, section 3."""
import sys

INK, DIM = '#1d2733', '#51606f'
SYS, LOC, CTL, DMA = '#c2571a', '#2a6aa8', '#51606f', '#b3261e'      # system bus, local bus, status lines, path of a byte of the KES
K = {  # kind of box: fill, edge, dashes
    'use': ('#ffffff', '#28435e', ''), 'obs': ('#fff3cf', '#a87a00', ''), 'part': ('#eef0f2', '#7b8794', '7 4'),
    'gone': ('#f4f4f4', '#b3261e', '7 4'), 'new': ('#dcebdc', '#2f7d43', ''), 'emu': ('#e6dcf3', '#6a3fa0', ''),
    'card': ('#e4e8ec', '#51606f', ''), 'ops': ('#fdeee3', '#c2571a', '')}
o = []


def t(x, y, s, z=14, a='middle', c=INK, w=400):
    """text"""
    o.append(f'<text x="{x}" y="{y}" font-size="{z}" text-anchor="{a}" fill="{c}" font-weight="{w}">{s}</text>')


def b(x, y, w, h, k, ti, ls=(), z=13, tz=15):
    """box of kind k with a title and lines of text in the middle"""
    f, e, d = K[k]
    o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="6" fill="{f}" stroke="{e}" stroke-width="2" stroke-dasharray="{d}"/>')
    y0 = y + (h - tz - len(ls) * (z + 4)) / 2 + tz - 2
    t(x + w / 2, y0, ti, tz, w=700)
    for i, s in enumerate(ls):
        t(x + w / 2, y0 + (i + 1) * (z + 4), s, z)


def l(p, c, w=3, e='>', d=''):
    """line through the points p; e: '>' arrow at the end, '<' at the start"""
    o.append('<path d="M' + ' L'.join(f'{x} {y}' for x, y in p) + f'" fill="none" stroke="{c}" stroke-width="{w}" stroke-dasharray="{d}"/>')
    for q, r0, on in ((p[-1], p[-2], '>' in e), (p[0], p[1], '<' in e)):
        if on:
            dx, dy, s = (q[0] > r0[0]) - (q[0] < r0[0]), (q[1] > r0[1]) - (q[1] < r0[1]), 3.5 + w * .45
            x1, y1, x2, y2 = (round(v, 2) for v in (q[0] - dx * 2 * s - dy * s, q[1] - dy * 2 * s - dx * s, q[0] - dx * 2 * s + dy * s, q[1] - dy * 2 * s + dx * s))
            o.append(f'<path d="M{q[0]} {q[1]} L{x1} {y1} L{x2} {y2} Z" fill="{c}"/>')


def r(x, y, w, h, f, e, sw=2, d=''):
    """frame"""
    o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="9" fill="{f}" stroke="{e}" stroke-width="{sw}" stroke-dasharray="{d}"/>')


def raspi():
    t(30, 38, 'CPU card K2771 with the Raspberry Pi card: local bus and system bus', 23, 'start', w=700)
    t(30, 62, 'Which chips of the K2771 still work, which functions are emulated, and where the memory is', 15, 'start', DIM)
    b(40, 82, 330, 98, 'card', 'KES, slot 5: bus master', ['own arbiter 8289, highest priority', 'DMA of the KES: 8 bit, /DAT0–/DAT7'])
    b(390, 82, 210, 98, 'card', 'KGS with ABG', ['ports 0200, 0202', 'unchanged'])
    b(620, 82, 170, 98, 'card', 'ASP', ['ports 0300–031F', 'unchanged'])
    b(1060, 82, 780, 98, 'gone', 'Memory card (OPS or SRAM): removed', ['the Raspberry Pi card answers at its addresses'])
    o.append(f'<rect x="30" y="212" width="1810" height="34" rx="6" fill="{SYS}"/>')
    t(600, 235, 'X1: SYSTEM BUS MMS 16 · /ADR0–/ADR13 (hex), /DAT0–/DATF, commands, /XACK, arbitration, /INT0–/INT7', 15, c='#fff', w=700)
    for x in (495, 705):
        l([(x, 182), (x, 210)], SYS, 5, '<>')
    l([(205, 182), (205, 210)], SYS, 5, '<>')
    r(30, 280, 980, 690, '#fbfcfd', '#28435e', 3)
    r(42, 310, 956, 172, '#fdeee3', 'none', 0)
    r(42, 500, 956, 458, '#e6f0fa', 'none', 0)
    t(152, 302, 'K2771 (ZVE), slot 3', 14, 'start', w=700)
    t(872, 332, 'system bus side', 14, 'end', SYS, 700)
    t(986, 520, 'local bus side', 14, 'end', LOC, 700)
    b(66, 362, 150, 90, 'use', 'ARB 8289', ['bus arbiter', 'FLDI'])
    b(236, 362, 160, 90, 'use', 'SBC 8288', ['/IORC, /IOWC, /INTA', '(no /MRDC, /MWTC)'])
    b(416, 362, 170, 90, 'use', '3 × 8287 data', ['AEAO, AEAW, BGAO', 'with byte swap'])
    b(606, 362, 170, 90, 'use', 'Address drivers', ['2 × 8287: BGBO, CIBG', '8226: CIAO'])
    b(796, 362, 185, 90, 'use', 'BTG 8284', ['/BCLK, /CCLK', '9.832 MHz'])
    for x, e in ((141, '<>'), (316, '>'), (501, '<>'), (691, '>'), (888, '>')):
        l([(x, 360), (x, 248)], SYS, 5, e)
    o.append(f'<line x1="42" y1="491" x2="998" y2="491" stroke="{INK}" stroke-width="3" stroke-dasharray="12 7"/>')
    o.append(f'<rect x="56" y="556" width="930" height="30" rx="6" fill="{LOC}"/>')
    t(520, 577, 'LOCAL BUS · address AB0–AB13 (hex), data DB0–DBF', 15, c='#fff', w=700)
    for x in (501, 691):
        l([(x, 454), (x, 554)], LOC, 5, '<>' if x == 501 else '<')
    L = [('obs', 'PIC 8259A', ['GHDS', 'interrupts']), ('use', 'PIT 8253', ['DLDS', 'timer, baud']), ('obs', 'USART 8251', ['CFDS', 'keyboard']), ('obs', 'PPI 8255', ['EODS', 'printer, tone']), ('part', '4 EPROMs', ['ROM V1.1', 'see note 1']), ('use', 'Decoders', ['74S571 and', 'port decoder'])]
    for i, (k, a, c) in enumerate(L):
        x = 56 + i * 124
        b(x, 622, 114, 84, k, a, c)
        l([(x + 57, 620), (x + 57, 588)], LOC, 4, '<>' if i < 4 else '>' if i == 4 else '<')
    b(806, 622, 86, 84, 'use', '3 × 8282', ['address', 'latch'])
    b(900, 622, 86, 84, 'use', '2 × 8286', ['data', 'driver'])
    l([(849, 620), (849, 588)], LOC, 4)
    l([(943, 620), (943, 588)], LOC, 4, '<>')
    b(56, 722, 238, 42, 'use', 'Interrupt matrix', ['/INT0–/INT7, timer, keys, printer'], 12, 13)
    l([(113, 720), (113, 708)], CTL, 3)
    b(66, 780, 170, 100, 'use', 'CTG 8284, READY', ['CLK 4.9152 MHz', 'RESET from /INIT'])
    b(252, 780, 170, 100, 'use', 'WAIT, time-out', ['74LS175: 1 wait state', '74LS123: 10 ms'])
    b(438, 780, 170, 100, 'use', 'LBC 8288', ['EODI: ALE,', '/IO-RD, /IO-WT'])
    b(690, 780, 296, 100, 'gone', '8086 removed: CPU socket', ['holds the socket board', 'with the cable to the Raspberry Pi card'])
    l([(849, 778), (849, 708)], LOC, 4)
    l([(943, 778), (943, 708)], LOC, 4, '<>')
    t(896, 750, 'AD0–AD19', 13, c=LOC)
    l([(760, 882), (760, 925), (49, 925), (49, 407), (64, 407)], CTL, 3)
    l([(523, 925), (523, 882)], CTL, 3)
    l([(49, 470), (316, 470), (316, 454)], CTL, 3)
    t(640, 918, '/S0–/S2', 13, c=DIM)
    t(345, 946, 'CPU status: the same signals as from an 8086, made by the FPGA', 13, c=DIM)
    r(1050, 280, 790, 690, '#f3f8f3', '#2f7d43', 3)
    t(1200, 304, 'Raspberry Pi card, slot 4', 16, 'start', '#2f7d43', 700)
    b(1070, 318, 225, 70, 'new', 'Level shifters X1', ['slave at X1, no arbiter'])
    l([(1182, 316), (1182, 248)], SYS, 6, '<>')
    r(1070, 410, 225, 360, '#dcebdc', '#2f7d43')
    t(1182, 432, 'FPGA', 17, w=700)
    b(1084, 446, 197, 98, 'use', 'Memory at X1', ['checks address, /XACK,', 'queue for 512 words'])
    b(1084, 558, 197, 84, 'use', 'Link', ['to the Raspberry Pi,', 'keeps the order'])
    b(1084, 656, 197, 98, 'use', 'CPU bus cycles', ['status, address, data', 'like an 8086'])
    b(1070, 790, 225, 80, 'new', 'Level shifters CPU', ['31 signals'])
    l([(988, 830), (1068, 830)], LOC, 7, '<>')
    t(1028, 815, 'cable', 13)
    l([(1182, 788), (1182, 772)], LOC, 5, '<>')
    l([(1182, 390), (1182, 408)], SYS, 5, '<>')
    r(1330, 318, 496, 552, '#f6f2fc', '#6a3fa0')
    t(1578, 340, 'Raspberry Pi 4B', 17, w=700)
    r(1342, 352, 472, 352, '#efe8f8', '#6a3fa0', 1.5, '5 4')
    t(1354, 371, 'CPU thread, on a core of its own', 13.5, 'start', '#6a3fa0', 700)
    b(1354, 382, 140, 92, 'emu', 'CPU', ['8086 or V30'], 12.5)
    for y, a, c in ((488, 'PIC: copy', ['knows its state']), (560, 'USART: keys', ['from the browser']), (632, 'PPI: port A', ['clock, soft reset'])):
        b(1354, y, 140, 62, 'obs', a, c, 12.5, 14)
    o.append('<rect x="1512" y="382" width="26" height="312" rx="5" fill="#6a3fa0"/><text transform="translate(1530 538) rotate(-90)" font-size="13" text-anchor="middle" fill="#fff" font-weight="700">INSIDE THE PROGRAM, NO BUS CYCLE</text>')
    for k, (a, c) in enumerate((('RAM, up to 992 KByte', 'in place of the OPS or SRAM card'), ('ROM V2.7 as a file', 'in place of the 4 EPROMs 2764'), ('IDE controller, 2 drives', 'in place of the IDE board, E000–EFFF'), ('Clock switch', '4.9 MHz or fast'), ('Parity registers of the OPS', '0000, 0002, 0040, for ROM V1.1'), ('Own ports E130–E13F', 'identification, time, status'))):
        b(1556, 382 + k * 53, 248, 47, 'emu', a, [c], 12, 13.5)
        l([(1539, 405 + k * 53), (1555, 405 + k * 53)], '#6a3fa0', 3, '')
    for y in (428, 519, 591, 663):
        l([(1495, y), (1511, y)], '#6a3fa0', 3, '')
    b(1342, 716, 228, 142, 'emu', 'Link thread', ['serves the KES before the CPU:', 'writes its bytes into the RAM,', 'reads them from the RAM;', 'passes on the orders of the CPU'], 12)
    b(1586, 716, 228, 142, 'emu', 'Linux, other cores', ['image of the IDE disk', 'CF card in the USB reader', 'web interface', 'debugger'], 12)
    l([(1297, 600), (1312, 600), (1312, 787), (1340, 787)], '#6a3fa0', 5, '<>')
    t(1066, 904, 'The RAM is on neither bus. The emulated CPU uses it inside the Raspberry Pi, without a bus cycle.', 13.5, 'start', w=700)
    t(1066, 928, 'For the KES the card is a memory card at the system bus.', 13.5, 'start', w=700)
    for n, (x, y) in enumerate(((356, 98), (1100, 229), (1086, 332), (1100, 462), (1804, 388)), 1):
        o.append(f'<circle cx="{x}" cy="{y}" r="13" fill="{DMA}" stroke="#fff" stroke-width="2"/>')
        t(x, y + 5, n, 14, c='#fff', w=700)
    x = 36
    for k, s, w in (('use', 'works as on the original', 222), ('obs', 'real chip, emulator watches it and steps in', 342), ('part', 'fitted, hardly used', 188), ('gone', 'removed', 112), ('new', 'new hardware', 142), ('emu', 'emulated in software', 192)):
        f, e, d = K[k]
        o.append(f'<rect x="{x}" y="992" width="30" height="18" rx="3" fill="{f}" stroke="{e}" stroke-width="2" stroke-dasharray="{d}"/>')
        t(x + 38, 1006, s, 13.5, 'start')
        x += w + 20
    o.append(f'<circle cx="1380" cy="1001" r="10" fill="{DMA}"/>')
    t(1380, 1006, '1', 12, c='#fff', w=700)
    t(1396, 1006, 'to 5: KES writes a byte', 13.5, 'start', DMA, 700)
    t(36, 1040, 'Codes such as FLDI or GHDS: position of the chip on the board.&#160;&#160; Note 1: one fetch for the RUN LED after HALT; as ROM only if "EPROMs" is selected in the settings.    X2 (ZPS, dual-port memory) stays unused and is not drawn.'.replace('    X2', '&#160;&#160; X2'), 13.5, 'start', DIM)


def original():
    t(30, 38, 'CPU card K2771 in the original: local bus and system bus', 23, 'start', w=700)
    t(30, 62, 'Which chips are on which bus, and where the memory is', 15, 'start', DIM)
    b(40, 82, 330, 98, 'card', 'KES, slot 5: bus master', ['own arbiter 8289, highest priority', 'DMA of the KES: 8 bit, /DAT0–/DAT7'])
    b(390, 82, 210, 98, 'card', 'KGS with ABG', ['ports 0200, 0202'])
    b(620, 82, 170, 98, 'card', 'ASP', ['ports 0300–031F'])
    b(1060, 82, 780, 98, 'part', '2nd and 3rd OPS (optional)', ['256 KByte each, next address ranges, for example slots 4 and 1'])
    o.append(f'<rect x="30" y="212" width="1810" height="34" rx="6" fill="{SYS}"/>')
    t(600, 235, 'X1: SYSTEM BUS MMS 16 · /ADR0–/ADR13 (hex), /DAT0–/DATF, commands, /XACK, arbitration, /INT0–/INT7', 15, c='#fff', w=700)
    for x in (205, 495, 705, 1450):
        l([(x, 182), (x, 210)], SYS, 5, '<>')
    r(30, 280, 980, 690, '#fbfcfd', '#28435e', 3)
    r(42, 310, 956, 172, '#fdeee3', 'none', 0)
    r(42, 500, 956, 458, '#e6f0fa', 'none', 0)
    t(152, 302, 'K2771 (ZVE), slot 3', 14, 'start', w=700)
    t(872, 332, 'system bus side', 14, 'end', SYS, 700)
    t(986, 520, 'local bus side', 14, 'end', LOC, 700)
    b(66, 362, 150, 90, 'use', 'ARB 8289', ['bus arbiter', 'FLDI'])
    b(236, 362, 160, 90, 'use', 'SBC 8288', ['GJDI: /MRDC, /MWTC,', '/IORC, /IOWC, /INTA'])
    b(416, 362, 170, 90, 'use', '3 × 8287 data', ['AEAO, AEAW, BGAO', 'with byte swap'])
    b(606, 362, 170, 90, 'use', 'Address drivers', ['2 × 8287: BGBO, CIBG', '8226: CIAO'])
    b(796, 362, 185, 90, 'use', 'BTG 8284', ['/BCLK, /CCLK', '9.832 MHz'])
    for x, e in ((141, '<>'), (316, '>'), (501, '<>'), (691, '>'), (888, '>')):
        l([(x, 360), (x, 248)], SYS, 5, e)
    o.append(f'<line x1="42" y1="491" x2="998" y2="491" stroke="{INK}" stroke-width="3" stroke-dasharray="12 7"/>')
    o.append(f'<rect x="56" y="556" width="930" height="30" rx="6" fill="{LOC}"/>')
    t(520, 577, 'LOCAL BUS · address AB0–AB13 (hex), data DB0–DBF', 15, c='#fff', w=700)
    for x in (501, 691):
        l([(x, 454), (x, 554)], LOC, 5, '<>' if x == 501 else '<')
    for i, (a, c) in enumerate([('PIC 8259A', ['GHDS', 'interrupts']), ('PIT 8253', ['DLDS', 'timer, baud']), ('USART 8251', ['CFDS', 'keyboard']), ('PPI 8255', ['EODS', 'printer, tone']), ('4 EPROMs', ['ROM V1.1', 'F8000–FFFFF']), ('Decoders', ['74S571 and', 'port decoder'])]):
        x = 56 + i * 124
        b(x, 622, 114, 84, 'use', a, c)
        l([(x + 57, 620), (x + 57, 588)], LOC, 4, '<>' if i < 4 else '>' if i == 4 else '<')
    b(806, 622, 86, 84, 'use', '3 × 8282', ['address', 'latch'])
    b(900, 622, 86, 84, 'use', '2 × 8286', ['data', 'driver'])
    l([(849, 620), (849, 588)], LOC, 4)
    l([(943, 620), (943, 588)], LOC, 4, '<>')
    b(56, 722, 238, 42, 'use', 'Interrupt matrix', ['/INT0–/INT7, timer, keys, printer'], 12, 13)
    l([(113, 720), (113, 708)], CTL, 3)
    b(66, 780, 170, 100, 'use', 'CTG 8284, READY', ['CLK 4.9152 MHz', 'RESET from /INIT'])
    b(252, 780, 170, 100, 'use', 'WAIT, time-out', ['74LS175: 1 wait state', '74LS123: 10 ms'])
    b(438, 780, 170, 100, 'use', 'LBC 8288', ['EODI: ALE,', '/IO-RD, /IO-WT'])
    b(690, 780, 296, 100, 'use', 'CPU 8086', ['AHDS, 4.9152 MHz', 'maximum mode'])
    l([(849, 778), (849, 708)], LOC, 4)
    l([(943, 778), (943, 708)], LOC, 4, '<>')
    t(896, 750, 'AD0–AD19', 13, c=LOC)
    l([(760, 882), (760, 925), (49, 925), (49, 407), (64, 407)], CTL, 3)
    l([(523, 925), (523, 882)], CTL, 3)
    l([(49, 470), (316, 470), (316, 454)], CTL, 3)
    t(640, 918, '/S0–/S2', 13, c=DIM)
    t(345, 946, 'CPU status: it tells the two bus controllers and the arbiter what to do', 13, c=DIM)
    r(1050, 280, 790, 690, '#fffaf6', '#c2571a', 3)
    t(1420, 306, '1st OPS K3571, slot 2: 256 KByte', 16, c='#c2571a', w=700)
    b(1070, 350, 225, 90, 'ops', '3 × 8287 data', ['even byte, odd byte', 'and byte swap'])
    b(1335, 350, 225, 90, 'ops', 'Address and commands', ['inverters; /MRDC, /MWTC,', '/IORC, /IOWC'])
    b(1600, 350, 220, 90, 'ops', 'Acknowledge', ['flip-flop, 8226: /XACK', '≤ 562 ns after the command'])
    l([(1182, 348), (1182, 248)], SYS, 6, '<>')
    l([(1447, 348), (1447, 318)], SYS, 5, '<')
    l([(1710, 348), (1710, 248)], SYS, 5)
    o.append(f'<path d="M1447 322 L1590 322 L1590 248" fill="none" stroke="{SYS}" stroke-width="5"/>')
    b(1335, 490, 225, 80, 'ops', 'Address selection', ['decoder 8205'])
    b(1600, 490, 220, 80, 'ops', 'Timing', ['2 × K531IR11, 18.9 MHz'])
    b(1335, 620, 225, 80, 'ops', 'Address multiplexer', ['4 × K531KP2'])
    b(1600, 620, 220, 80, 'ops', 'Refresh', ['74123 and 2 × 7493'])
    b(1335, 750, 485, 120, 'ops', 'DRAM', ['4 banks of 9 chips 64K × 1', '8 data bits and 1 parity bit per byte'])
    b(1070, 620, 225, 80, 'ops', 'Parity', ['2 × K531IP5'])
    b(1070, 490, 225, 80, 'ops', 'Parity error register', ['K531TM9; 0000, 0002, 0040', 'error: /INT0, NMI'])
    b(1070, 750, 225, 120, 'ops', 'Internal data lines', ['16 bit; when reading', 'over 2 × 8282'])
    A = '#c2571a'
    l([(1447, 442), (1447, 488)], A, 3)
    l([(1562, 530), (1598, 530)], A, 3)
    l([(1710, 488), (1710, 442)], A, 3)
    l([(1598, 660), (1562, 660)], A, 3)
    l([(1447, 702), (1447, 748)], A, 3)
    l([(1297, 810), (1333, 810)], A, 3, '<>')
    l([(1182, 748), (1182, 702)], A, 3, '<>')
    l([(1182, 618), (1182, 572)], A, 3)
    l([(1447, 572), (1447, 618)], A, 3)
    l([(1295, 395), (1315, 395), (1315, 785), (1297, 785)], A, 3, '<>')
    t(1066, 904, 'The RAM is at the system bus. CPU and KES share it: only one of them can use the bus at a time.', 13.5, 'start', w=700)
    t(1066, 928, 'Only the EPROMs and the ports of the ZVE are on the local bus.', 13.5, 'start', w=700)
    for n, (x, y) in enumerate(((356, 98), (1100, 229), (1086, 364), (1351, 504), (1351, 766)), 1):
        o.append(f'<circle cx="{x}" cy="{y}" r="13" fill="{DMA}" stroke="#fff" stroke-width="2"/>')
        t(x, y + 5, n, 14, c='#fff', w=700)
    x = 36
    for k, s, w in (('use', 'chips of the K2771', 170), ('card', 'other cards at the system bus', 240), ('ops', 'memory card', 120), ('part', 'optional', 90)):
        f, e, d = K[k]
        o.append(f'<rect x="{x}" y="992" width="30" height="18" rx="3" fill="{f}" stroke="{e}" stroke-width="2" stroke-dasharray="{d}"/>')
        t(x + 38, 1006, s, 13.5, 'start')
        x += w + 40
    o.append(f'<circle cx="{x + 10}" cy="1001" r="10" fill="{DMA}"/>')
    t(x + 10, 1006, '1', 12, c='#fff', w=700)
    t(x + 26, 1006, 'to 5: KES writes a byte', 13.5, 'start', DMA, 700)
    t(36, 1040, 'Codes such as FLDI or GHDS: position of the chip on the board.&#160;&#160; X2 (ZPS, dual-port memory) is at the local bus; it is not fitted and not drawn.', 13.5, 'start', DIM)


{'original': original, 'raspi': raspi}[sys.argv[1]]()
print('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1870 1060" width="1870" height="1060" font-family="DejaVu Sans, Arial, sans-serif">'
      '<rect width="1870" height="1060" fill="#ffffff"/>' + ''.join(o) + '</svg>')
