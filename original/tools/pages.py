"""Placement of all parts of the ZVE K2771.10 on the pages of the schematic.

The pages follow the functional groups of the original drawing. Signals run from left to right, labels of other pages are at
the left and right edge. put("FNAO.08", x, y) places the unit with pin 08 of the IC at position FNAO so that this pin is at
(x, y), in steps of 1.27 mm; see page.py for the other calls. Connections are not given here, they come from the netlists.
"""
import page
from page import CONST, Page, fx, q, uid

LX, RX = 44, 288      # columns of the labels at the left and right edge


class P(Page):
    def L(self, net, y, x=LX):
        self.lab(net, x, y, "L")

    def R(self, net, y, x=RX):
        self.lab(net, x, y, "R")

    def vert(self, spec, x, y):
        """Two-pin part standing upright, the given pin on top."""
        self.put(spec, x, y, 270 if spec.endswith(".1") else 90)

    def wpin(self, spec, x, y, wire="R"):
        """Wire-wrap pin at (x, y); the wire leaves on the given side."""
        self.put(spec + ".1", x, y, {"R": 0, "U": 90, "L": 180, "D": 270}[wire])


# ---------------------------------------------------------------- original sheet 1
def clock(d):
    p = P(d, "clock", "Clock, reset and ready logic", "sheet 1, columns 1-6")
    p.put("DLBG.17", 196, 36)
    p.put("C601.2", 180, 18)
    p.put("V5.1", 180, 26, 180)
    p.vert("R2.2", 168, 30)
    p.vert("R1.2", 184, 30)
    p.put("DPCO.13", 154, 42)
    p.L("/SEL-EFI", 40)
    p.put("GPEV.05", 62, 36)
    p.L("EFI", 48)
    p.put("DIAU.05", 62, 44)
    p.L("CSYN", 57)
    p.wpin("X728", 110, 57, "L")
    p.wpin("X727", 118, 57)
    p.wpin("X726", 118, 63)
    p.L("/RDY1C", 72)
    p.put("DIAU.07", 62, 68)
    p.put("DPBO.13", 90, 72)
    # reset
    p.L("/AUX-RESET", 78)
    p.vert("V401.1", 152, 70)
    p.vert("R15.2", 162, 70)
    p.vert("C3.1", 170, 86)
    # ready
    p.L("/CTIME", 100)
    p.put("DIAU.03", 62, 96)
    p.wpin("X724", 76, 96, "D")
    p.wpin("X725", 82, 96)
    p.L("TIME-OUT", 104)
    p.put("FNAO.08", 104, 102)
    p.L("/F-INTA-ACK", 113)
    p.L("/LB-INTA-DEN", 115)
    p.put("FNBG.08", 134, 112)
    p.put("GNBG.02", 146, 112)
    p.L("/PROM-IO", 126)
    p.L("/LB-ZPS-ACK", 130)
    p.put("DIAU.09", 62, 134)
    p.put("FNAO.03", 84, 128)
    p.L("T2", 140)
    p.put("FNAO.06", 104, 130)
    p.L("/RDY2C", 154)
    p.put("DIAU.06", 62, 150)
    p.put("DPBO.01", 90, 154)
    p.L("/XACK", 162)
    p.put("ENBG.13", 134, 156)
    p.put("GNBG.12", 146, 156)
    p.L("/SB-AEN", 104, 188)
    # outputs
    p.R("OSC", 36)
    p.R("CLK", 42)
    p.R("C-PCL", 44)
    p.R("READY", 50)
    p.R("INIT", 56)
    p.put("FNAW.03", 240, 64)
    p.R("/INIT", 64)
    p.put("GLAW.05", 256, 60)
    p.put("FNCW.03", 246, 74)
    p.R("RESET", 74)
    p.put("FNCW.05", 264, 86)
    p.R("/RESET", 86)
    p.text(196, 78, "Wait states: RDY1 = local bus (EPROM, ZPS, interrupt", 1.27)
    p.text(196, 80, "acknowledge, time-out), RDY2 = system bus (/XACK).", 1.27)
    return p


def cpu(d):
    p = P(d, "cpu", "CPU, bus controllers and bus arbiter", "sheet 1, columns 6-13")
    p.put("AHDS.16", 84, 34)
    p.bus("AD", [(66, 62), (66, 16), (128, 16), (128, 38)])
    p.bus("AD", [(128, 16), (150, 16)], [(150, 16, "R")])
    p.tobus("AD", 66, "AHDS")
    p.tobus("AD", 128, "AHDS")
    for net, y in (("CLK", 68), ("RESET", 70), ("READY", 72), ("/TEST", 74), ("NMI", 76), ("INTR", 78)):
        p.L(net, y)
    p.tag("AHDS.34", "AHDS.25", "AHDS.24", "AHDS.31", "AHDS.29")
    # bus controllers
    p.put("GJDI.19", 170, 48)
    p.put("EODI.19", 170, 104)
    p.put("FLDI.18", 252, 48)
    for i in range(3):
        p.L("/S%d" % i, 104 + 2 * i, 128)
    p.tag("GJDI.02", "EODI.02", "EODI.15", "GJDI.06")
    p.tag("GJDI.07", "GJDI.09", "GJDI.13", "GJDI.11", "GJDI.14", "GJDI.16")
    p.tag("EODI.07", "EODI.08", "EODI.13", "EODI.11", "EODI.14", "EODI.04", "EODI.16", "EODI.17", "EODI.05")
    p.tag("GJDI.15", "FLDI.03", "FLDI.16", "FLDI.06", "FLDI.17", "FLDI.05", "FLDI.13", "FLDI.07", "FLDI.11")
    p.text(170, 38, "SBC: system bus", 1.6, True)
    p.text(170, 94, "LBC: local bus", 1.6, True)
    # jumper pins of the arbiter
    p.wpin("X739", 238, 104)
    p.wpin("X738", 230, 104, "L")
    p.wpin("X737", 238, 112)
    p.wpin("X736", 230, 112, "L")
    p.lab("/BPRN", 256, 118, "R")
    p.wpin("X824", 274, 78, "L")
    p.wpin("X808", 282, 78)
    p.lab("/BPRO", 286, 78, "R")
    p.wpin("X735", 274, 86, "L")
    p.wpin("X734", 282, 86)
    p.lab("/CBRQ", 286, 86, "R")
    p.wpin("X733", 282, 92)
    p.lab("ALE", 214, 146, "L")
    p.wpin("X741", 220, 146, "L")
    p.wpin("X740", 228, 146)
    p.lab("ALE_X1", 234, 146, "R")
    p.text(222, 98, "ANYRQST and bus priority", 1.27)
    p.text(204, 140, "ALE to the system bus connector", 1.27)
    return p


def address(d):
    p = P(d, "address", "Address latches and address drivers", "sheet 1, columns 10-15")
    p.put("BGBW.01", 100, 32)
    p.put("AEBO.01", 100, 74)
    p.put("AEBW.01", 100, 116)
    p.bus("AD", [(60, 18), (80, 18), (80, 120)], [(60, 18, "L")])
    p.tobus("AD", 80, "BGBW", "AEBO", "AEBW")
    p.put("BGBO.01", 180, 32)
    p.put("CIBG.01", 180, 74)
    p.put("CIAO.04", 180, 116)
    p.bus("AB", [(150, 128), (150, 18), (164, 18)], [(164, 18, "R")])
    p.tobus("AB", 150, "BGBW", "AEBO", "AEBW", "BGBO", "CIBG", "CIAO")
    p.bus("ADR", [(226, 126), (226, 18), (250, 18)], [(250, 18, "R")])
    p.tobus("ADR", 226, "BGBO", "CIBG", "CIAO")
    p.tag("AEBW.05", "AEBW.06", "AEBW.07", "AEBW.08", "AEBW.15", "AEBW.14", "AEBW.13")
    p.tag("BGBW.11", "AEBO.11", "AEBW.11")
    # control
    p.L("/CSC-ADR", 160)
    p.put("CKCH.02", 62, 156)
    p.put("BMBG.06", 90, 162)
    p.L("/SB-AEN", 176)
    p.L("/SB-RAM-MODE", 184)
    p.put("GLAW.01", 62, 188)
    p.put("ENBW.08", 160, 180)
    p.put("DPBO.05", 80, 198)
    p.R("SB-RAM-MODE", 198, 200)
    p.L("/ABENC", 208)
    p.put("CKCH.04", 62, 212)
    p.put("FNAO.11", 130, 208)
    p.R("/SB-MODE-C", 208, 200)
    p.put("ENCG.13", 100, 147)
    p.tag("ENCG.13")
    p.R("ADV-IO-ADR", 147, 114)
    return p


def control(d):
    p = P(d, "control", "Control of the data and address drivers, /BHEN", "sheet 1, columns 2-13 (lower half)")
    # local data bus
    p.L("/CSC-DB", 30)
    p.put("DIAU.08", 62, 26)
    p.put("DPBO.11", 90, 30)
    p.L("LBC-DEN", 38)
    p.put("ENBG.10", 134, 32)
    p.R("/DB-CS", 32)
    # system data bus
    p.L("SBC-DEN", 50)
    p.L("/LB-INTA-DEN", 54)
    p.put("ENAO.03", 90, 52)
    p.L("/SB-RAM-DATA-EN", 62)
    p.put("DIAU.10", 62, 66)
    p.put("ENAO.06", 118, 54)
    p.L("/LB-INTA", 78)
    p.L("AB0", 82)
    p.put("BMBG.03", 118, 80)
    p.put("ENAO.11", 156, 70)
    p.R("/SW-CS", 70)
    p.put("ENAO.08", 190, 56)
    p.R("/SB-DA-CS", 56)
    # directions
    p.L("LBC-DT/R", 98)
    p.put("FNCW.01", 80, 98)
    p.R("DB-DIR", 98)
    p.L("SB-RAM-MODE", 110)
    p.L("/SB-RAM-RD", 114)
    p.put("CKCH.05", 62, 118)
    p.L("/SB-RAM-MODE", 122)
    p.put("CKAW.08", 160, 116)
    p.R("SB-DA-DIR", 116)
    p.put("CKAW.06", 160, 140)
    p.R("ZPS-DIR", 140)
    p.L("/LB-ZPS-REQ", 158)
    p.put("BMBG.08", 160, 156)
    p.R("/ZPS-CS", 156)
    # byte high enable
    p.L("/BHE", 174)
    p.put("COBO.06", 90, 176)
    p.L("/SB-AEN", 194)
    p.put("FNBW.04", 126, 178)
    p.tag("FNBW.06")
    p.put("GNCG.11", 134, 178)
    p.put("COBO.03", 172, 180)
    p.R("/BHEN", 180, 226)
    p.put("COBO.08", 204, 192)
    p.R("/MBHEN", 192, 226)
    return p


def cycle(d):
    p = P(d, "cycle", "Wait states, ALE, interrupt cycle, bus lock, NMI", "sheet 1, columns 3-9")
    # wait state generator
    p.L("/S0", 26)
    p.L("/S1", 30)
    p.put("ENBO.03", 100, 28)
    p.put("FLBO.04", 130, 28)
    p.L("CLK", 44)
    p.put("ENBO.06", 100, 46)
    p.L("/SB-RAM-MODE", 60)
    p.put("ENBW.03", 100, 58)
    p.L("/SB-AEN", 68)
    p.R("T2", 18)
    p.put("ENBG.01", 196, 32)
    p.put("ENCG.11", 206, 32)
    p.R("/AENC", 32)
    p.R("T4", 42)
    p.put("ENBO.08", 216, 52)
    p.R("/CLK-T4", 52)
    # address latch enable
    p.L("LBC-ALE", 84)
    p.L("/ALEC", 92)
    p.put("DIAU.04", 62, 96)
    p.put("DPBO.09", 80, 92)
    p.put("FNBW.01", 120, 90)
    p.R("/ALE", 78)
    p.put("GNCG.09", 134, 90)
    p.R("ALE", 90)
    p.put("FNAW.06", 200, 100)
    p.put("GLAW.04", 220, 96)
    p.R("/ALES", 100)
    # interrupt acknowledge cycle and lock
    p.L("LBC-MCE", 118)
    p.put("FNCW.09", 80, 118)
    p.L("/LBC-INTA", 126)
    p.put("ENBW.06", 120, 120)
    p.R("/LBC-MCE", 112)
    p.R("/INTA-CYCLE", 120)
    p.L("/LOCK", 132)
    p.L("/OVERRIDE", 134)
    p.put("FNCO.12", 160, 132)
    p.put("FNCW.11", 170, 132)
    p.R("/ARLOCK", 132)
    # NMI
    p.L("/PFIN", 154)
    p.wpin("X744", 66, 154, "L")
    p.wpin("X743", 74, 154)
    p.wpin("X742", 66, 160, "L")
    p.L("/NMIOR", 165)
    p.L("/SBNMI", 167)
    p.L("/ZPS-NMI", 178)
    p.put("DIAU.02", 62, 174)
    p.put("FNBG.06", 120, 166)
    p.L("/NMI-DIS", 186)
    p.put("ENBW.11", 160, 168)
    p.R("NMI", 168, 230)
    return p


# ---------------------------------------------------------------- original sheet 2
def decoder(d):
    p = P(d, "decoder", "Address decoder: EPROM, ZPS, I/O", "sheet 2, columns 1-5")
    p.bus("AB", [(50, 14), (62, 14), (62, 188), (180, 188), (180, 142)], [(50, 14, "L")])
    p.bus("AB", [(130, 188), (130, 147)])
    # memory decoder
    p.put("CWCL.05", 94, 46)
    p.tobus("AB", 62, "CWCL")
    p.wpin("X722", 82, 68)
    p.wpin("X723", 74, 68, "L")
    p.wpin("X720", 82, 74)
    p.wpin("X721", 74, 74, "L")
    p.L("/SB-MODE-C", 83, 50)
    p.L("/ADV-IO-ADR", 87, 50)
    p.put("ENBO.11", 88, 85)
    p.L("/ALE", 23, 50)
    p.L("/PROM-LOCK", 25, 50)
    p.put("CKCH.03", 88, 33)
    p.put("FNCO.06", 110, 25)
    p.tobus("AB", 62, "FNCO.05", dy=2)
    p.put("CKCH.07", 132, 42)
    p.put("CKCH.08", 132, 66)
    p.put("CKCH.06", 132, 74)
    p.put("DPCO.04", 156, 27)
    p.put("GNCG.01", 164, 27)
    p.put("GNCW.11", 204, 25)
    p.R("/PROM-IO", 25)
    p.put("ENCO.03", 190, 42)
    p.R("/PCS1", 42)
    p.put("ENCO.06", 220, 50)
    p.R("/PCS0", 50)
    p.put("DPCO.10", 170, 64)
    p.put("DPCO.01", 170, 78)
    p.put("ENCG.09", 156, 92)
    p.tag("ENCG.09")
    p.put("DPCG.08", 210, 72)
    p.tag("DPCG.01")
    p.R("/LB-ZPS-REQ", 72)
    p.put("GNCW.08", 250, 62)
    p.R("/LB-ADR", 62)
    p.L("/ZPS-PR", 100, 122)
    p.put("CKCH.10", 132, 104)
    p.L("ZPS-LOCK", 110, 122)
    p.put("CKCH.09", 132, 114)
    # I/O decoder
    p.put("CMBW.02", 90, 116)
    p.put("CMBW.10", 90, 144)
    p.put("ENCG.01", 90, 174)
    p.tobus("AB", 62, "CMBW", "ENCG.01")
    p.put("DPBW.08", 154, 146)
    p.tobus("AB", 130, "DPBW", dy=2)
    p.L("ADV-IO-ADR", 196)
    p.L("/INTA-CYCLE", 200)
    p.put("DNDI.13", 200, 140)
    p.tobus("AB", 180, "DNDI", dy=2)
    p.tag("DNDI.09", "DNDI.10", "DNDI.11", "DNDI.12")
    return p


def eprom(d):
    p = P(d, "eprom", "EPROM 32 Kbyte", "sheet 2, columns 6-9")
    for pos, x, y in (("CGCL", 90, 34), ("BOCL", 90, 96), ("AWCL", 200, 34), ("AHCL", 200, 96)):
        p.put(pos + ".10", x, y)
    p.bus("AB", [(50, 18), (182, 18), (182, 120)], [(50, 18, "L")])
    p.bus("AB", [(72, 18), (72, 166)])
    p.tobus("AB", 72, "CGCL", "BOCL")
    p.tobus("AB", 182, "AWCL", "AHCL")
    p.bus("DB", [(126, 34), (126, 178), (262, 178)], [(262, 178, "R")])
    p.bus("DB", [(236, 34), (236, 178)])
    p.tobus("DB", 126, "CGCL", "BOCL", dy=2)
    p.tobus("DB", 236, "AWCL", "AHCL", dy=2)
    p.L("/PCS0", 148, 150)
    p.L("/PCS1", 152, 150)
    p.wpin("X717", 88, 168, "L")
    p.tobus("AB", 72, "X717.1")
    p.wpin("X715", 96, 168)
    p.wpin("X718", 88, 180, "L")
    p.wpin("X716", 96, 180)
    p.wpin("X719", 88, 186, "L")
    p.text(92, 24, "Low byte (even addresses)", 1.6, True)
    p.text(202, 24, "High byte (odd addresses)", 1.6, True)
    p.text(74, 194, "Socket pins 23 and 26 lead to wire-wrap pins, so that 24-pin EPROMs (2716, 2732) fit, too (manual, tables 7-9 and 7-10). Factory setting: pin 26 (X716) open.", 1.27)
    return p


def timer(d):
    p = P(d, "timer", "Bus clock, divider, timer 8253", "sheet 2, columns 2-6")
    p.put("DLAW.17", 78, 44)
    p.put("C602.2", 62, 24)
    p.put("V6.1", 62, 32, 180)
    p.vert("R3.2", 50, 36)
    p.vert("R4.2", 66, 36)
    p.put("DJCI.03", 112, 44)
    p.put("DJCI.01", 112, 54)
    p.L("CLK-TEST", 62, 108)
    p.put("DNCW.15", 152, 34)
    p.put("ELCW.15", 152, 68)
    p.L("INIT", 94, 130)
    # system bus clock
    p.put("W103.1", 60, 124)
    p.put("GNCW.03", 96, 130)
    p.put("ENAW.08", 130, 124)
    p.put("ENAW.06", 130, 140)
    p.tag("W103.1", "W103.3", "DNCW.03", n=4, local=True)
    p.wpin("X836", 144, 124, "L")
    p.wpin("X837", 152, 124)
    p.R("/BCLK", 124, 158)
    p.wpin("X804", 144, 140, "L")
    p.wpin("X820", 152, 140)
    p.R("/CCLK", 140, 158)
    p.text(56, 112, "Clocks of the system bus (9.83 MHz; 4.92 MHz with the solder link W103 in position 3)", 1.27)
    # clock selection
    for i, (a, b) in enumerate((("X902", "X903"), ("X926", "X927"), ("X904", "X905"), ("X915", "X916"), ("X913", "X914"), ("X924", None))):
        y = 70 + 6 * i
        p.wpin(a, 204, y, "L")
        if b:
            p.wpin(b, 212, y)
    p.tag("X916.1")
    p.put("DxDS_PIT.09", 246, 70)
    p.bus("DB", [(232, 56), (232, 26), (216, 26)], [(216, 26, "L")])
    p.tobus("DB", 232, "DxDS_PIT")
    p.tag("DxDS_PIT.19", "DxDS_PIT.20", "DxDS_PIT.22", "DxDS_PIT.23", "DxDS_PIT.21", "DxDS_PIT.11")
    p.R("TMR0-INTR", 70)
    p.R("TMR1-INTR", 76)
    p.R("C-BAUD", 82)
    return p


def serial(d):
    p = P(d, "serial", "Serial interface 8251, IFSS", "sheet 2, columns 1-10 (lower part)")
    p.put("CxDS_USART.27", 84, 28)
    p.bus("DB", [(66, 40), (66, 16), (56, 16)], [(56, 16, "L")])
    p.tobus("DB", 66, "CxDS_USART")
    p.tag("CxDS_USART.12", "CxDS_USART.13", "CxDS_USART.10", "CxDS_USART.11", "CxDS_USART.20", "CxDS_USART.21")
    p.tag("CxDS_USART.15", "CxDS_USART.14", "CxDS_USART.16")
    p.tag("CxDS_USART.19", "CxDS_USART.03")
    p.lab("C-BAUD", 114, 35, "R")
    # test loop
    p.put("ENBG.04", 146, 42)
    p.put("ENCG.03", 156, 42)
    p.put("DPCG.06", 204, 34)
    p.tag("DPCG.03")
    p.put("ENCG.05", 214, 34)
    p.tag("ENCG.06")
    p.text(130, 20, "Test loop: DTR and RTS both active: transmitter off, TXD back to RXD", 1.27)
    # connector and jumper field
    p.put("X3.1", 26, 118)
    p.tag("X3.1", n=12)
    p.tag("X3.10", "X3.12", "X3.19", "X3.21", local=True)
    # receiver
    p.put("W101.1", 60, 124)
    p.vert("R401.1", 74, 126)
    p.put("R5.1", 80, 124)
    p.vert("V301.1", 96, 126)
    p.put("V101.01", 106, 124)
    p.vert("R9.1", 126, 123)
    p.vert("R8.2", 132, 134)
    p.put("R402.1", 138, 131)
    p.put("ECEK.03", 164, 133)
    p.put("ECEK.12", 186, 135)
    p.put("R11.1", 158, 124)
    for i, (a, b) in enumerate((("X705", "X703"), ("X707", "X704"), ("X708", "X706"))):
        p.wpin(a, 56, 150 + 7 * i, "L")
        p.wpin(b, 64, 150 + 7 * i)
    p.vert("R1201.2", 100, 160)
    p.put("ECEK.10", 100, 174, mirror=True)
    p.put("ECEK.04", 118, 170)
    p.vert("R1001.2", 118, 180)
    p.text(40, 104, "Receiver", 1.6, True)
    p.text(134, 172, "Current source 20 mA of the receiver: the second", 1.27)
    p.text(134, 174, "transistor senses the current over R1001.", 1.27)
    # transmitter
    p.put("ESEK.03", 220, 70)
    p.tag("ESEK.02")
    p.put("ESEK.12", 220, 82)
    p.tag("ESEK.13")
    p.vert("R14.2", 232, 52)
    p.put("V102.01", 238, 66)
    p.vert("R7.1", 256, 65)
    p.put("V2.2", 264, 75)
    p.vert("R6.1", 256, 77)
    p.vert("V302.1", 280, 72)
    p.put("W102.1", 278, 92)
    p.lab("SD+", 290, 92, "R", None, True)
    p.vert("R1202.1", 216, 112)
    p.put("ESEK.04", 216, 128, mirror=True)
    p.put("ESEK.11", 230, 124)
    p.vert("R1002.2", 234, 132)
    for i, (a, b) in enumerate((("X712", "X714"), ("X713", "X710"), ("X709", "X711"))):
        p.wpin(a, 270, 116 + 7 * i, "L")
        p.wpin(b, 278, 116 + 7 * i)
        p.tag(b + ".1", local=True)
    p.via("SDD", (264, 123))
    p.text(208, 58, "Transmitter", 1.6, True)
    p.text(200, 150, "Current source 20 mA of the transmitter", 1.27)
    return p


def parallel(d):
    p = P(d, "parallel", "Parallel interface 8255, printer", "sheet 2, columns 8-12")
    p.put("EDDS.34", 80, 44)
    p.bus("DB", [(62, 56), (62, 22), (52, 22)], [(52, 22, "L")])
    p.tobus("DB", 62, "EDDS")
    p.tag("EDDS.09", "EDDS.08", "EDDS.05", "EDDS.36", "EDDS.06", "EDDS.35")
    p.put("X5.1", 300, 60, mirror=True)
    p.R("/HIGH", 24, 134)
    p.put("GLAW.02", 128, 20)
    p.R("/LOW", 34, 134)
    p.put("GLAW.03", 128, 30)
    for i, (rn, c) in enumerate((("GPEV.04", "C704"), ("GPEV.03", "C701"), ("GPEV.01", "C702"), ("GPEV.02", "C703"))):
        p.put({"GPEV.04": "GPEV.04", "GPEV.03": "GPEV.02", "GPEV.01": "GPEV.01", "GPEV.02": "GPEV.03"}[rn], 236, 14 + 8 * i)
        p.put(c + ".2", 262, 14 + 8 * i)
    # port B
    p.put("FKEK.01", 134, 62)
    for i in range(8):
        p.put("GPES.%02d" % (9 - i), 168 + 7 * i, 56, 270)
    # port C
    rows = (("X929", "X928", "PB-INTR"), ("X909", "X908", "SB-INTR-OUT"), ("X932", "X933", None), ("X918", "X917", None),
            ("X907", "X906", "/OVERRIDE"), ("X930", "X931", "SET-DC-OFF"), ("X919", "X920", "TONE"), ("X901", "X923", "/NMI-DIS"))
    for i, (a, b, lab) in enumerate(rows):
        y = 116 + 8 * i + (6 if i > 2 else 0)
        p.wpin(a, 140, y, "L")
        p.wpin(b, 150, y)
        if lab:
            p.R(lab, y, 172)
    p.wpin("X912", 150, 186)
    p.tag("X912.1")
    p.put("GPEV.07", 166, 150)
    p.put("R16.1", 166, 141, 180)
    p.put("GNCG.05", 176, 146)
    p.put("C705.2", 240, 126)
    p.put("GPEV.06", 262, 126)
    p.wpin("X732", 80, 128, "D")
    p.wpin("X730", 80, 114, "L")
    p.wpin("X729", 80, 120, "L")
    p.wpin("X731", 88, 114)
    p.put("GNCG.13", 230, 108)
    p.wpin("X910", 212, 170, "L")
    p.wpin("X922", 220, 170)
    p.L("GATE0-CTL", 170, 208)
    p.wpin("X911", 212, 178, "L")
    p.wpin("X925", 220, 178)
    p.L("/TEST", 178, 208)
    p.wpin("X921", 220, 186)
    p.tag("X921.1")
    return p


# ---------------------------------------------------------------- original sheet 3
def interrupt(d):
    p = P(d, "interrupt", "Interrupt field and controller 8259", "sheet 3, columns 1-9")
    rows = (("X838", "GNAO.01", "X807"), ("X819", "GNAO.13", "X803"), ("X845", "GNBW.13", "X813"), ("X818", "GNAO.11", "X826"),
            ("X821", "GNAO.03", "X806"), ("X846", "GNBW.11", "X812"), ("X805", "GNAO.05", "X835"), ("X802", "GNAO.09", "X827"))
    for i, (a, g, b) in enumerate(rows):
        y = 30 + 12 * i
        p.L("/INT%d" % i, y)
        p.wpin(a, 58, y, "D")
        p.put(g, 72, y)
        p.wpin(b, 100, y, "L")
    # sources on the board and destinations; the factory wiring runs straight
    for s, y in (("X848", 48), ("X842", 60), ("X809", 72), ("X830", 96)):
        p.wpin(s, 146, y, "L")
        p.tag(s + ".1")
    for s, y in (("X841", 140), ("X840", 146), ("X844", 152), ("X839", 158), ("X834", 164)):
        p.wpin(s, 146, y, "L")
    p.tag("X841.1", "X840.1", "X844.1", "X839.1")
    p.wpin("BKEJ", 130, 164)
    p.text(60, 164, "Wire pin BKEJ, note on the drawing: \"MINT (f. Garry Kont.)\"", 1.27)
    p.wpin("X832", 146, 186, "L")
    p.wpin("X831", 146, 192, "L")
    for s, y in (("X815", 30), ("X823", 42), ("X843", 48), ("X829", 60), ("X810", 66), ("X825", 72), ("X828", 90), ("X814", 96), ("X811", 114),
                 ("X817", 140), ("X833", 146), ("X801", 154), ("X816", 186)):
        p.wpin(s, 184, y)
    p.L("SB-INTR-OUT", 174)
    p.put("FNAW.08", 100, 176)
    p.wpin("X822", 146, 176, "L")
    p.put("GLAW.06", 206, 26)
    p.put("GNBW.09", 218, 30)
    p.R("/SBNMI", 30)
    p.put("FNBW.13", 214, 142)
    p.put("DPBO.03", 222, 142)
    p.R("/NMIOR", 186, 204)
    p.put("GHDS_PIC.18", 232, 100)
    p.tag("GHDS_PIC.27", "GHDS_PIC.03", "GHDS_PIC.02", "GHDS_PIC.01", "GHDS_PIC.26")
    p.bus("DB", [(270, 112), (270, 88), (278, 88)], [(278, 88, "R")])
    p.tobus("DB", 270, "GHDS_PIC")
    p.tag("GHDS_PIC.12", "GHDS_PIC.13", "GHDS_PIC.15", "GHDS_PIC.16", "GHDS_PIC.17")
    p.text(100, 20, "Wire-wrap field: sources left, destinations right.", 1.27)
    p.text(100, 22, "Dashed: factory wiring for the A7100 (CPU card manual, table 7-21).", 1.27)
    return p


def databus(d):
    p = P(d, "databus", "Data bus drivers", "sheet 3, columns 9-15")
    p.put("BGAW.19", 90, 40, mirror=True)
    p.put("AEBG.19", 90, 86, mirror=True)
    p.bus("AD", [(56, 22), (72, 22), (72, 98)], [(56, 22, "L")])
    p.tobus("AD", 72, "BGAW", "AEBG")
    p.bus("DB", [(150, 144), (150, 22), (160, 22)], [(160, 22, "R")])
    p.tobus("DB", 150, "BGAW", "AEBG")
    p.put("AEAO.01", 180, 40)
    p.put("BGAO.01", 180, 86)
    p.put("AEAW.01", 180, 132)
    p.tobus("DB", 150, "AEAO", "BGAO", "AEAW")
    p.bus("DAT", [(222, 144), (222, 22), (240, 22)], [(240, 22, "R")])
    p.tobus("DAT", 222, "AEAO", "BGAO", "AEAW")
    p.tag("BGAW.09", "BGAW.11", "AEBG.09", "AEBG.11", "AEAO.09", "AEAO.11", "BGAO.09", "BGAO.11", "AEAW.09", "AEAW.11")
    p.text(82, 28, "CPU (AD) - local data bus (DB)", 1.6, True)
    p.text(172, 28, "byte swap: DB8-DBF - /DAT0-7", 1.6, True)
    p.text(172, 74, "low byte: DB0-DB7 - /DAT0-7", 1.6, True)
    p.text(172, 120, "high byte: DB8-DBF - /DAT8-F", 1.6, True)
    p.text(82, 176, "The byte swap driver connects the high half of the local bus with /DAT0-7: a byte at an odd address and 8 bit cards", 1.27)
    p.text(82, 178, "use only /DAT0-7 of the system bus.", 1.27)
    return p


def inta(d):
    p = P(d, "inta", "Interrupt acknowledge, bus time-out", "sheet 3, columns 5-11")
    # acknowledge
    p.L("/INTA", 38)
    p.L("/SB-AEN", 42)
    p.put("FNBW.10", 80, 40)
    p.put("GNCG.03", 96, 28)
    p.R("/LB-INTA", 28)
    p.put("FNCG.02", 116, 60)
    p.tag("FNCG.01")
    p.L("/PIC-DEN", 90)
    p.put("GLAW.07", 62, 86)
    p.put("GNBW.01", 80, 90)
    p.put("ENCO.08", 190, 88)
    p.R("/LB-INTA-DEN", 88)
    p.put("ENCO.11", 190, 62)
    p.R("/F-INTA-ACK", 62)
    # cascade address
    p.L("CAS0", 120)
    p.L("CAS1", 134)
    p.L("CAS2", 148)
    p.L("/LBC-MCE", 160)
    p.put("GVEK.08", 110, 122)
    p.put("GVEK.11", 110, 136)
    p.put("GVEK.03", 110, 150)
    p.R("AD8", 122, 130)
    p.R("AD9", 136, 130)
    p.R("ADA", 150, 130)
    p.text(120, 114, "The interrupt controller puts the cascade address on AD8-ADA during MCE.", 1.27)
    # time-out
    p.L("ALE", 180)
    p.put("GLBO.09", 100, 180)
    p.put("C4.2", 78, 188, 180)
    p.put("V402.1", 86, 196, 180)
    p.put("R17.1", 60, 200, 180)
    p.R("TIME-OUT", 182, 140)
    p.text(60, 168, "Bus time-out, about 10 ms: every ALE starts the one-shot again; /Q ends a cycle that gets no answer.", 1.27)
    return p


def connectors(d):
    p = P(d, "connectors", "Connectors X1, X2, X4", "sheets 1-3, edges")
    for i, c in enumerate(("X1.A01", "X1.B01", "X1.C01", "X2.A01", "X2.B02", "X2.C01")):
        p.put(c, 24 + 52 * i, 24 if c != "X2.B02" else 24)
    p.put("X4.A01", 24, 110)
    p.put("X4.B01", 76, 110)
    for k, (x, y, side, net) in list(p.pins.items()):
        if net not in CONST and net != "NC":
            p.tag(k)
    p.text(14, 14, "X1: system bus (MMS 16)", 1.8, True)
    p.text(170, 14, "X2: local bus extension (ZPS memory)", 1.8, True)
    p.text(14, 102, "X4: test connector", 1.8, True)
    p.text(130, 110, "X3 (serial interface) and X5 (printer) are drawn on the pages of these interfaces.", 1.27)
    return p


def supply(d):
    """Constants, decoupling, supply pins and everything that is not used."""
    p = P(d, "supply", "Supply, constant levels, unused gates", "sheet 3, columns 1-6 (lower part)")
    x = 24
    for g in ("GNBW.05", "FNCW.13", "GNBW.03"):
        p.put(g, x, 26)
        x += 26
    for i, c in enumerate(("C101", "C502", "C201")):
        p.vert(c + ".1", 116 + 14 * i, 22)
    p.wpin("X702", 180, 24)
    p.tag("X702.1")
    p.wpin("X701", 180, 32)
    p.text(14, 14, "Constant High", 1.6, True)
    p.text(104, 14, "Decoupling (C101 ... C105, C502 ... C551, C201, C202)", 1.6, True)
    p.text(176, 14, "Shield of X3", 1.6, True)
    # supply units
    p.text(14, 44, "Supply pins of the ICs", 1.6, True)
    n = 0
    for part in d.plist:
        ul = d.units(part)
        if ul[-1].kind == "supply":
            pin = ul[-1].pins[0]
            p.put("%s.%s" % (part.key, pin.num), 20 + 13 * (n % 22) + pin.x, 60 + 18 * (n // 22) + pin.y)
            n += 1
    # units that are left over
    p.text(14, 130, "Not used on the card (not in the original drawing)", 1.6, True)
    x, y = 24, 144
    for part in d.plist:
        for i, u in enumerate(d.units(part), 1):
            if (part.key, i) not in d.placed:
                out = u.pins[-1] if u.kind != "block" else u.pins[0]
                w = 8 if u.kind == "rn" else u.body[2] - u.body[0] + 6
                if x + w > 290:
                    x, y = 24, y + 24
                p.put("%s.%s" % (part.key, out.num), x + (w if u.kind != "block" else 0), y)
                x += w + 14
    return p


PAGES = (clock, cpu, address, databus, control, cycle, decoder, eprom, timer, serial, parallel, interrupt, inta, connectors, supply)


def build(d):
    for f in PAGES:
        d.pages.append(f(d))


# ---------------------------------------------------------------- overview (root sheet)
# Block diagram: page key -> x, y, width, height (mm), contents
BOXES = {
    "clock": (20, 32, 80, 36, ("8284 for the CPU (14.7456 MHz), reset,", "wait requests of both buses")),
    "cpu": (115, 32, 80, 36, ("8086 in maximum mode", "8288 for the system bus, 8288 for the local bus", "8289 bus arbiter")),
    "address": (210, 32, 80, 36, ("3 x 8282: AD to AB", "2 x 8287, 8226: AB to /ADR")),
    "cycle": (20, 92, 80, 36, ("wait state generator, ALE, /ALES", "bus lock, collection of the NMI sources")),
    "control": (115, 92, 80, 36, ("enable and direction of all bus drivers", "/BHEN and byte swap")),
    "databus": (210, 92, 80, 36, ("2 x 8286: AD to DB", "3 x 8287: DB to /DAT, one for the byte swap")),
    "connectors": (325, 32, 70, 96, ("X1: system bus MMS 16", "X2: local bus extension", "(dual-port memory ZPS)", "X4: test connector")),
    "decoder": (20, 172, 58, 34, ("PROM 74S571 for EPROM and ZPS", "chip selects of 00C0-00DE")),
    "eprom": (84, 172, 58, 34, ("4 x 2764", "F8000-FFFFF")),
    "timer": (148, 172, 58, 34, ("8284 for /BCLK and /CCLK", "divider, 8253")),
    "serial": (212, 172, 58, 34, ("8251", "X3: 20 mA current loop")),
    "parallel": (276, 172, 58, 34, ("8255", "X5: printer", "control bits of port C")),
    "interrupt": (340, 172, 58, 34, ("8259, wire-wrap field", "/INT0-/INT7 of the system bus")),
    "inta": (20, 226, 58, 28, ("cascade address on AD8-ADA", "one-shot 10 ms")),
    "supply": (84, 226, 58, 28, ("+5 V, +12 V, H1-H3", "unused gates")),
}
BLUE, GREEN, OLIVE = "0 0 132 1", "0 120 60 1", "150 90 0 1"
LINES = (  # name, colour, lines, places of the name
    ("AD", BLUE, (((195, 50), (210, 50)), ((202, 50), (202, 110), (210, 110))), ((203, 48.5),)),
    ("AB", GREEN, (((290, 58), (310, 58), (310, 146)), ((30, 146), (355, 146), (355, 128)), ((49, 146), (49, 172)), ((103, 146), (103, 172)),
                   ((167, 146), (167, 172)), ((231, 146), (231, 172)), ((295, 146), (295, 172)), ((359, 146), (359, 172)), ((355, 146), (359, 146))), ((292, 56.5), (31, 144.5))),
    ("DB", OLIVE, (((290, 118), (303, 118), (303, 156)), ((94, 156), (379, 156)), ((370, 156), (370, 128)), ((123, 156), (123, 172)), ((187, 156), (187, 172)),
                   ((251, 156), (251, 172)), ((315, 156), (315, 172)), ((379, 156), (379, 172))), ((292, 116.5), (95, 154.5))),
    ("/ADR", GREEN, (((290, 42), (325, 42)),), ((300, 40.5),)),
    ("/DAT", OLIVE, (((290, 100), (325, 100)),), ((312, 98.5),)),
    ("CLK", "120 120 120 1", (((100, 50), (115, 50)),), ((103, 48.5),)),
)
NOTES = (
    "Reading the pages",
    "Signals run from left to right. A signal name in a frame continues on other pages: their numbers follow in",
    "brackets, then the contact of the connector, for example  /XACK [15] X1:B10.",
    "Every gate shows designator, type and the position code of the original drawing (FNAO, DLBG ...).",
    "Constant levels: H1, H2, H3 are the outputs of three inverters (page 16).",
    "Dashed orange lines: jumpers as set in the factory for the A7100. They are drawn only, not connected.",
    "The connections come from netlist/sheet1-3.net.txt; tools/check_kicad.py compares them with this drawing.",
)
NOTES_AT = (150, 226, 4.5)
HEADING = "ZVE K2771.10: block diagram and contents"


def overview(d):
    out = []

    def text(x, y, s, size=1.5, bold=False, col="60 60 60 1"):
        out.append("(text %s (at %s %s 0) %s (uuid %s))" % (q(s), x, y, fx(size, "left", extra="%s (color %s)" % (" bold" if bold else "", col)), uid("ovtext", x, y)))
    for i, p in enumerate(d.pages):
        x, y, w, h, lines = BOXES[p.key]
        out.append('(sheet (at %d %d) (size %d %d) (fields_autoplaced) (stroke (width 0.25) (type solid)) (fill (color 0 0 0 0)) (uuid %s)' % (x, y, w, h, uid("sheetbox", p.key)))
        out.append('(property "Sheetname" %s (at %d %s 0) %s)' % (q(p.title), x + 2, y + 10.5, fx(1.5, just="left", extra=" bold")))
        out.append('(property "Sheetfile" %s (at %d %s 0) %s)' % (q(p.key + ".kicad_sch"), x, y + h + 0.6, fx(just="left top", hide=True)))
        out.append('(instances (project %s (path %s (page %s)))))' % (q(page.PROJECT), q("/" + uid("root")), q(i + 2)))
        text(x + 2, y + 5, "page %d" % (i + 2), 2.5, True)
        for k, s in enumerate(lines):
            text(x + 2, y + 15.5 + 4 * k, s)
    for name, col, lines, places in LINES:
        for pts in lines:
            out.append("(polyline (pts %s) (stroke (width %s) (type solid) (color %s)) (fill (type none)) (uuid %s))"
                       % (" ".join("(xy %s %s)" % a for a in pts), 0.3 if name == "CLK" else 1, col, uid("ovline", name, pts)))
        for x, y in places:
            text(x, y, name, 1.8, True, col)
    text(20, 20, HEADING, 3, True)
    for k, s in enumerate(NOTES):
        text(NOTES_AT[0], NOTES_AT[1] + NOTES_AT[2] * k, s, 1.8 if k == 0 else 1.5, k == 0)
    return out
