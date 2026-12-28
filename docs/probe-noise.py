"""Leads of the logic analyser at the measuring header of the Raspberry Pi card (raspi-adapter-plan.md).

One pod: 8 signal leads and 1 or 2 GND leads of 25 cm, as coupled inductances (0.28 uH each, coupling 0.6), input of the
analyser 10 pF against the GND of the pod. Buffer 3.3 V, 20 ohm, edges of 1.5 ns. The quiet line is held Low by its buffer.
Inductance, coupling and input capacitance are estimates, so the results are only good for comparing series resistors.

Usage: python3 probe-noise.py      (needs numpy, about 10 seconds)"""
import numpy as np

LEAD, COUPLING, INPUT, VOLTS, RISE, DRIVER = 0.28e-6, 0.6, 10e-12, 3.3, 1.5e-9, 20
DT, END, START = 2e-11, 150e-9, 5e-9


def simulate(series, grounds, switching):
    """Nodal analysis, trapezoidal rule. Nodes: 0-7 driver side, 8-15 analyser side, 16 GND of the pod."""
    nodes, leads = 17, 8 + grounds
    ends = [(i, i + 8) for i in range(8)] + [(16, None)] * grounds
    caps = [(i, None, 5e-12) for i in range(8)] + [(i + 8, 16, INPUT) for i in range(8)] + [(16, None, 20e-12)]
    m = np.zeros((nodes + leads, nodes + leads))
    for i in range(8):
        m[i, i] += 1 / (DRIVER + series)
    for a, b, c in caps:
        g = 2 * c / DT
        m[a, a] += g
        if b is not None:
            m[b, b] += g
            m[a, b] -= g
            m[b, a] -= g
    lm = LEAD * (COUPLING + (1 - COUPLING) * np.eye(leads))
    for i, (a, b) in enumerate(ends):
        m[a, nodes + i] = m[nodes + i, a] = 1
        if b is not None:
            m[b, nodes + i] = m[nodes + i, b] = -1
    m[nodes:, nodes:] = -2 * lm / DT
    inv = np.linalg.inv(m)
    x, i_c, v_l = np.zeros(nodes + leads), np.zeros(len(caps)), np.zeros(leads)
    diff = lambda x, a, b: x[a] - (x[b] if b is not None else 0)
    out = np.zeros((int(END / DT), 8))
    for t in range(len(out)):
        rhs = np.zeros(nodes + leads)
        rhs[:switching] += VOLTS * min(max((t * DT - START) / RISE, 0), 1) / (DRIVER + series)
        for n, (a, b, c) in enumerate(caps):
            h = 2 * c / DT * diff(x, a, b) + i_c[n]
            rhs[a] += h
            if b is not None:
                rhs[b] -= h
        rhs[nodes:] = -(2 * lm / DT @ x[nodes:]) - v_l
        y = inv @ rhs
        i_c = np.array([2 * c / DT * (diff(y, a, b) - diff(x, a, b)) - i_c[n] for n, (a, b, c) in enumerate(caps)])
        v_l = np.array([diff(y, a, b) for a, b in ends])
        x = y
        out[t] = x[8:16] - x[16]
    return out


for grounds in (1, 2):
    for switching in (1, 3, 7):
        for series in (0, 47, 100, 220, 330):
            r = simulate(series, grounds, switching)
            line = r[:, 0]
            settled = (np.where(np.abs(line - VOLTS) > 0.2 * VOLTS)[0].max() * DT - START) * 1e9
            print('%d GND, %d lines switch, series %3d ohm: quiet line %.2f V, switching line at most %.1f V, within 20 %% after %s ns' % (
                grounds, switching, series, np.abs(r[:, 7]).max(), line.max(), '%.0f' % settled if settled < 140 else 'more than 140'))
