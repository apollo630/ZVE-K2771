"""Crosstalk and ringing of the 50-wire CPU cable, and the GND shift in the sockets, of the Raspberry Pi board (raspi-adapter-plan.md).

Simplified model: flat cable as coupled lossless lines, all modes with the same speed, wire 0 is GND at both ends. 20 bus lines
switch at the same time, all other signals are quiet and driven through the same resistance. Far end: only capacitance, no clamp
diodes. Real drivers are less regular, so the results are only good for comparing arrangements of the wires.

Usage: python3 cable-noise.py      (needs numpy, a few seconds)"""
import numpy as np

PITCH, RADIUS = 1.27e-3, 0.19e-3        # 28 AWG stranded, 7 x 0.127 mm
SPEED = 2.998e8 * 0.69                  # data sheet of the cable 3M 3365: 69 %, 102 ohm between two GND wires
LENGTH = 0.20
DELAY = LENGTH / SPEED

BUS = [f'AD{i}' for i in range(16)] + ['A16', 'A17', 'A18', 'A19']

# Order of the pins at the 8086, all GND wires at the end
PIN_ORDER = ('G AD14 AD13 AD12 AD11 AD10 AD9 AD8 AD7 AD6 AD5 AD4 AD3 AD2 AD1 AD0 NMI INTR CLK G '
             'AD15 A16 A17 A18 A19 BHE RD RQ LOCK S2 S1 S0 QS TEST READY RESET AUXR' + ' G' * 13).split()
# Proposal: CLK between two GND, control lines in small groups, bus in groups of two and three. QS and RQ stand for QS0/1 and RQ/GT0.
GROUPED = ('G CLK G NMI INTR G READY RESET G S0 S1 G S2 RD G BHE LOCK RQ QS TEST AUXR G AD0 AD1 G AD2 AD3 G AD4 AD5 G AD6 AD7 G '
           'AD8 AD9 AD10 G AD11 AD12 AD13 G AD14 AD15 A16 G A17 A18 A19 G').split()


def impedance(n):
    """Impedance matrix of wires 1 to n-1 against wire 0."""
    d = lambda i, j: RADIUS if i == j else abs(i - j) * PITCH
    return SPEED * np.array([[2e-7 * np.log(d(i, 0) * d(j, 0) / (d(i, j) * RADIUS)) for j in range(1, n)] for i in range(1, n)])


def simulate(layout, rise, resistance, volts, load, end=80e-9):
    names = np.array(layout[1:])
    gnd, active = names == 'G', np.isin(names, BUS)
    z = impedance(len(layout))
    y = np.linalg.inv(z)
    m, k = len(names), 10
    dt = DELAY / k
    steps = int(end / dt)
    rs = np.where(gnd, 0.02, resistance)
    g = np.where(gnd, 0, 2 * load / dt)
    near = np.linalg.inv(np.eye(m) + rs[:, None] * y)
    far = np.linalg.inv(y + np.diag(np.where(gnd, 50.0, g)))
    vn, vf, i_n, i_f = np.zeros((4, steps, m))
    ic = np.zeros(m)
    for t in range(1, steps):
        hn = hf = np.zeros(m)
        if t >= k:                      # waves that left the other end one delay ago
            hn, hf = vf[t - k] + z @ i_f[t - k], vn[t - k] + z @ i_n[t - k]
        vn[t] = near @ (np.where(active, volts * min(t * dt / rise, 1), 0) + rs * (y @ hn))
        i_n[t] = y @ (vn[t] - hn)
        vf[t] = far @ (y @ hf + g * vf[t - 1] + ic)
        i_f[t] = y @ (vf[t] - hf)
        ic = np.where(gnd, 0, g * (vf[t] - vf[t - 1]) - ic)
    peak = np.abs(vf).max(0)
    quiet = ~gnd & ~active
    worst = np.argmax(np.where(quiet, peak, 0))
    bad = np.where(np.abs(vf[:, active] - volts).max(1) > 0.1 * volts)[0].max() * dt * 1e9
    return names[worst], peak[worst], peak[names == 'CLK'][0], bad


def ground_shift(rise, inductance, lines=20, volts=3.3, resistance=67, load=40e-12, dt=2e-11):
    """GND of the socket board against GND of the ZVE. The lines switch together, their return current flows through the common
    inductance of the two GND pins in the sockets; 8 nH in every signal pin."""
    current = voltage = peak = 0
    total = inductance + 8e-9 / lines
    for t in range(int(60e-9 / dt)):
        drop = volts * min(t * dt / rise, 1) - resistance / lines * current - voltage
        current += drop / total * dt
        voltage += current / (lines * load) * dt
        peak = max(peak, abs(drop) * inductance / total)
    return peak


print('impedance between two GND wires: %.0f ohm (data sheet 102)' % (1 / np.linalg.inv(impedance(3))[0, 0]))
for title, rise, driver, volts, load in (('card to ZVE, 3.3 V, 2 ns', 2e-9, 20, 3.3, 40e-12), ('ZVE to card, 3.5 V, 3 ns', 3e-9, 25, 3.5, 12e-12),
                                         ('ZVE to card, 3.5 V, 8 ns', 8e-9, 25, 3.5, 12e-12)):
    for name, layout in (('pin order', PIN_ORDER), ('grouped', GROUPED)):
        assert len(layout) == 50
        for series in (0, 33, 47):
            w, noise, clk, settled = simulate(layout, rise, driver + series, volts, load)
            print('%s, %-9s, series %2d ohm: noise %.2f V at %-4s, CLK %.2f V, bus settled after %.0f ns' % (title, name, series, noise, w, clk, settled))
for rise in (2e-9, 5e-9, 10e-9):        # estimated: 6 nH per GND pin in one socket, 11 nH with two spare sockets, 10 nH for a wire
    print('GND shift, edge %2.0f ns: ' % (rise * 1e9) + ', '.join('%s %.2f V' % (name, ground_shift(rise, value)) for name, value in (
        ('CPU socket only', 3e-9), ('two spare sockets', 5.5e-9), ('two spare sockets and a GND wire', 3.5e-9))))
