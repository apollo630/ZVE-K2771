"""Part database for ZVE K2771 (Robotron type code -> pinout).

Each entry: (description/equivalent, pin count, {pin: name}, supply {pin: net}).
Pins without a name are named by their number. Pin numbers are two-digit as in the drawing.
Robotron type code scheme (verified with the Robotron 1715 service manual, "Schaltkreisuebersicht"):
  T1xx = 74xx standard TTL, T2xx = 74Hxx, T3xx = 74Sxx, T5xx = 74LSxx (DDR DL0xx),
  K = 74LS MSI (K175 = 74LS175), M = 74 standard MSI (M125 = 74125), N = 74S MSI (N140 = 74S140),
  P = 75xxx interface (P450 = SN75450), U = Intel 82xx bus parts (U282 = 8282), Q = LSI peripherals.
"""


def _p(spec):
    """'1:1A 2:1B ...' -> {'01': '1A', ...}"""
    out = {}
    for tok in spec.split():
        n, name = tok.split(":", 1)
        out["%02d" % int(n)] = name
    return out


DIP14 = {"14": "+5V", "07": "GND"}
DIP16 = {"16": "+5V", "08": "GND"}
DIP20 = {"20": "+5V", "10": "GND"}

G00 = _p("1:1A 2:1B 3:1Y 4:2A 5:2B 6:2Y 8:3Y 9:3A 10:3B 11:4Y 12:4A 13:4B")
G02 = _p("1:1Y 2:1A 3:1B 4:2Y 5:2A 6:2B 8:3A 9:3B 10:3Y 11:4A 12:4B 13:4Y")
G04 = _p("1:1A 2:1Y 3:2A 4:2Y 5:3A 6:3Y 8:4Y 9:4A 10:5Y 11:5A 12:6Y 13:6A")
G10 = _p("1:1A 2:1B 3:2A 4:2B 5:2C 6:2Y 8:3Y 9:3A 10:3B 11:3C 12:1Y 13:1C")
G20 = _p("1:1A 2:1B 4:1C 5:1D 6:1Y 8:2Y 9:2A 10:2B 12:2C 13:2D")
G30 = _p("1:A 2:B 3:C 4:D 5:E 6:F 8:Y 11:G 12:H")
G51 = _p("1:1A 2:2A 3:2B 4:2C 5:2D 6:2Y 8:1Y 9:1D 10:1E 11:1F 12:1B 13:1C")
G74 = _p("1:1CLR 2:1D 3:1CLK 4:1PRE 5:1Q 6:1Q_N 8:2Q_N 9:2Q 10:2PRE 11:2CLK 12:2D 13:2CLR")
G125 = _p("1:1OE_N 2:1A 3:1Y 4:2OE_N 5:2A 6:2Y 8:3Y 9:3A 10:3OE_N 11:4Y 12:4A 13:4OE_N")
G123 = _p("1:1A 2:1B 3:1CLR 4:1Q_N 5:2Q 6:2Cx 7:2RxCx 9:2A 10:2B 11:2CLR 12:2Q_N 13:1Q 14:1Cx 15:1RxCx")
G155 = _p("1:1C 2:1G_N 3:B 4:1Y3 5:1Y2 6:1Y1 7:1Y0 9:2Y0 10:2Y1 11:2Y2 12:2Y3 13:A 14:2G_N 15:2C_N")
G175 = _p("1:CLR_N 2:1Q 3:1Q_N 4:1D 5:2D 6:2Q_N 7:2Q 9:CLK 10:3Q 11:3Q_N 12:3D 13:4D 14:4Q_N 15:4Q")
G193 = _p("1:B 2:QB 3:QA 4:DOWN 5:UP 6:QC 7:QD 9:D 10:C 11:LOAD_N 12:CO_N 13:BO_N 14:CLR 15:A")

PARTS = {
    # Robotron code: (equivalent, pins, pin names, supply)
    "T138": ("7438 (4x NAND2 OC buffer)", 14, G00, DIP14),
    "T302": ("74S02 (4x NOR2)", 14, G02, DIP14),
    "T304": ("74S04 (6x INV)", 14, G04, DIP14),
    "T308": ("74S08 (4x AND2)", 14, G00, DIP14),
    "T330": ("74S30 (NAND8)", 14, G30, DIP14),
    "T500": ("74LS00 / DL000 (4x NAND2)", 14, G00, DIP14),
    "T502": ("74LS02 / DL002 (4x NOR2)", 14, G02, DIP14),
    "T504": ("74LS04 / DL004 (6x INV)", 14, G04, DIP14),
    "T508": ("74LS08 / DL008 (4x AND2)", 14, G00, DIP14),
    "T510": ("74LS10 / DL010 (3x NAND3)", 14, G10, DIP14),
    "T520": ("74LS20 / DL020 (2x NAND4)", 14, G20, DIP14),
    "T551": ("74LS51 / DL051 (AOI)", 14, G51, DIP14),
    "T574": ("74LS74 / DL074 (2x D-FF)", 14, G74, DIP14),
    "M125": ("74125 (4x tri-state buffer)", 14, G125, DIP14),
    "N140": ("74S140 (2x NAND4 50-ohm line driver)", 14, G20, DIP14),
    "P450": ("SN75450 / K155LP7 (dual peripheral driver)", 14, _p("1:G 2:1A 3:1Y 4:1B 5:1C 6:1E 9:2E 10:2C 11:2B 12:2Y 13:2A"), DIP14),
    "T123": ("7423 (2x NOR4 with strobe, expander)", 16, _p("1:1X_N 2:1A 3:1B 4:1G 5:1C 6:1D 7:1Y 9:2Y 10:2A 11:2B 12:2G 13:2C 14:2D 15:1X"), DIP16),
    "K123": ("74LS123 / DL123 (2x retriggerable one-shot)", 16, G123, DIP16),
    "K175": ("74LS175 / DL175 (4x D-FF)", 16, G175, DIP16),
    "K193": ("74LS193 / DL193 (4-bit up/down counter)", 16, G193, DIP16),
    "M155": ("74155 (dual 2-to-4 decoder)", 16, G155, DIP16),
    "U226": ("8226 (bus driver 4-bit inv.)", 16,
             _p("1:CS_N 2:DO0 3:DB0 4:DI0 5:DO1 6:DB1 7:DI1 9:DI2 10:DB2 11:DO2 12:DI3 13:DB3 14:DO3 15:DIEN_N"), DIP16),
    "Y622": ("74S571 (PROM 512x4)", 16,
             _p("1:A6 2:A5 3:A4 4:A3 5:A0 6:A1 7:A2 9:O4 10:O3 11:O2 12:O1 13:CS_N 14:A8 15:A7"), DIP16),
    "U284": ("8284 / K1810GF84 (clock generator)", 18,
             _p("1:CSYNC 2:PCLK 3:AEN1_N 4:RDY1 5:READY 6:RDY2 7:AEN2_N 8:CLK 10:RESET 11:RES_N 12:OSC 13:F/C 14:EFI 15:ASYNC_N 16:X2 17:X1"),
             {"18": "+5V", "09": "GND"}),
    "U282": ("8282 (latch)", 20,
             _p("1:DI0 2:DI1 3:DI2 4:DI3 5:DI4 6:DI5 7:DI6 8:DI7 9:OE_N 11:STB 12:DO7 13:DO6 14:DO5 15:DO4 16:DO3 17:DO2 18:DO1 19:DO0"), DIP20),
    "U286": ("8286 (bus transceiver)", 20,
             _p("1:A0 2:A1 3:A2 4:A3 5:A4 6:A5 7:A6 8:A7 9:OE_N 11:T 12:B7 13:B6 14:B5 15:B4 16:B3 17:B2 18:B1 19:B0"), DIP20),
    "U287": ("8287 (bus transceiver inv.)", 20,
             _p("1:A0 2:A1 3:A2 4:A3 5:A4 6:A5 7:A6 8:A7 9:OE_N 11:T 12:B7 13:B6 14:B5 15:B4 16:B3 17:B2 18:B1 19:B0"), DIP20),
    "U288": ("8288 / KR580WG88 (bus controller)", 20,
             _p("1:IOB 2:CLK 3:S1_N 4:DT/R_N 5:ALE 6:AEN_N 7:MRDC_N 8:AMWC_N 9:MWTC_N 11:IOWC_N 12:AIOWC_N 13:IORC_N 14:INTA_N 15:CEN 16:DEN 17:MCE/PDEN_N 18:S2_N 19:S0_N"), DIP20),
    "U289": ("8289 / KR580WG89 (bus arbiter)", 20,
             _p("1:S2_N 2:IOB_N 3:SYSB/RESB_N 4:RESB 5:BCLK_N 6:INIT_N 7:BREQ_N 8:BPRO_N 9:BPRN_N 11:BUSY_N 12:CBRQ_N 13:AEN_N 14:ANYRQST 15:CRQLCK_N 16:LOCK_N 17:CLK 18:S0_N 19:S1_N"), DIP20),
    "Q330": ("8086 / K1810WM86 (CPU)", 40,
             _p("2:AD14 3:AD13 4:AD12 5:AD11 6:AD10 7:AD9 8:AD8 9:AD7 10:AD6 11:AD5 12:AD4 13:AD3 14:AD2 15:AD1 16:AD0 "
                "17:NMI 18:INTR 19:CLK 21:RESET 22:READY 23:TEST_N 24:QS1 25:QS0 26:S0_N 27:S1_N 28:S2_N 29:LOCK_N "
                "30:RQ/GT1 31:RQ/GT0 32:RD_N 33:MN/MX_N 34:BHE/S7_N 35:A19/S6 36:A18/S5 37:A17/S4 38:A16/S3 39:AD15"),
             {"40": "+5V", "01": "GND", "20": "GND"}),
    "Q335": ("8253 / KR580WI53 (PIT)", 24,
             _p("1:D7 2:D6 3:D5 4:D4 5:D3 6:D2 7:D1 8:D0 9:CLK0 10:OUT0 11:GATE0 13:OUT1 14:GATE1 15:CLK1 16:GATE2 17:OUT2 18:CLK2 19:A0 20:A1 21:CS_N 22:RD_N 23:WR_N"),
             {"24": "+5V", "12": "GND"}),
    "Q334": ("8251 / KR580WW51A (USART)", 28,
             _p("1:D2 2:D3 3:RXD 5:D4 6:D5 7:D6 8:D7 9:TXC_N 10:WR_N 11:CS_N 12:C/D_N 13:RD_N 14:RXRDY 15:TXRDY 16:SYNDET/BD 17:CTS_N 18:TXE 19:TXD 20:CLK 21:RESET 22:DSR_N 23:RTS_N 24:DTR_N 25:RXC_N 27:D0 28:D1"),
             {"26": "+5V", "04": "GND"}),
    "Q337": ("8255 / KR580WW55A (PPI)", 40,
             _p("1:PA3 2:PA2 3:PA1 4:PA0 5:RD_N 6:CS_N 8:A1 9:A0 10:PC7 11:PC6 12:PC5 13:PC4 14:PC0 15:PC1 16:PC2 17:PC3 "
                "18:PB0 19:PB1 20:PB2 21:PB3 22:PB4 23:PB5 24:PB6 25:PB7 27:D7 28:D6 29:D5 30:D4 31:D3 32:D2 33:D1 34:D0 "
                "35:RESET 36:WR_N 37:PA7 38:PA6 39:PA5 40:PA4"),
             {"26": "+5V", "07": "GND"}),
    "Q340": ("8259A / KR580WN59A (PIC)", 28,
             _p("1:CS_N 2:WR_N 3:RD_N 4:D7 5:D6 6:D5 7:D4 8:D3 9:D2 10:D1 11:D0 12:CAS0 13:CAS1 15:CAS2 16:SP/EN_N "
                "17:INT 18:IR0 19:IR1 20:IR2 21:IR3 22:IR4 23:IR5 24:IR6 25:IR7 26:INTA_N 27:A0"),
             {"28": "+5V", "14": "GND"}),
    "Q212": ("EPROM 2764 / K573RF4 (28-pin socket)", 28,
             _p("1:VPP 2:A12 3:A7 4:A6 5:A5 6:A4 7:A3 8:A2 9:A1 10:A0 11:D0 12:D1 13:D2 15:D3 16:D4 17:D5 18:D6 19:D7 "
                "20:CE_N 21:A10 22:OE_N 23:A11 24:A9 25:A8 26:NC/A13 27:PGM_N"),
             {"28": "+5V", "14": "GND"}),
    "V4": ("Optocoupler", 6, _p("1:A 2:K 3:NC 4:E 5:C 6:B"), {}),
    "CONN": ("Connector", 0, {}, {}),
    "PIN": ("Solder/wire-wrap pin", 1, {"1": "1"}, {}),
    "R": ("Resistor", 2, {"1": "1", "2": "2"}, {}),
    "C": ("Capacitor", 2, {"1": "1", "2": "2"}, {}),
    "D": ("Diode", 2, {"1": "K", "2": "A"}, {}),
    "Y": ("Crystal", 2, {"1": "1", "2": "2"}, {}),
    "Q": ("Transistor", 3, {"1": "E", "2": "B", "3": "C"}, {}),
    "SW": ("DIP switch", 0, {}, {}),
    "W3": ("Solder link, 3 pads", 3, {"1": "1", "2": "2", "3": "3"}, {}),
    # Resistor networks: R1xx type 10-pin (common pin 01), R2/R3 type 8-pin (common pin 08)
    "R101": ("Resistor network SIL10", 10, {}, {}),
    "R102": ("Resistor network SIL10", 10, {}, {}),
    "R103": ("Resistor network SIL10", 10, {}, {}),
    "R1": ("Resistor network SIL10", 10, {}, {}),
    "R2": ("Resistor network SIL8", 8, {}, {}),
    "R3": ("Resistor network SIL8", 8, {}, {}),
    "R12": ("Resistor network SIL8", 8, {}, {}),
}
