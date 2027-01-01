#!/usr/bin/env python3
"""Files for a price at JLCPCB (KiCad 10 Python): fab.py BOARD OUTDIR writes the parts list and the positions of all SMD parts.
Numbers of LCSC: looked up on 2027-01-01, for a PRICE only. Before an order every part, its pins, its rotation and its stock are checked again."""
import collections
import csv
import os
import sys

import pcbnew

PARTS = {  # value -> (type, number of LCSC)
    "LCMXO2-7000HC-4TG144C": ("LCMXO2-7000HC-4TG144C", "C7296622"), "SN74LVC16244ADGG": ("SN74LVC16244ADGGR", "C7822"), "SN74LVC16245ADGG": ("SN74LVC16245ADGGR", "C7824"),
    "74LVC273APW": ("74LVC273PW", "C548525"), "74LVC06APW": ("74LVC06APW,118", "C131311"), "74LVC1G125": ("SN74LVC1G125DBVR", "C23654"), "AO3400A": ("AO3400A", "C20917"),
    "DS3231SN": ("DS3231SN#T&R", "C9866"), "TCA9534PW": ("TCA9534PWR", "C783615"), "ADS1115": ("ADS1115IDGSR", "C37593"), "LM75B": ("LM75BD,118", "C34565"),
    "eFuse, TPS2595 or TPS25947": ("TPS259571DSGR", "C471038"), "TLV1117LV33": ("TLV1117LV33DCYR", "C15578"), "SMBJ5.0A": ("SMBJ5.0A-13-F", "C110528"),
    "100 MHz, 3.3 V": ("OT3225100MJBA4SL", "C4353707"), "330u polymer": ("6SVPC330M", "C139569"), "CR2032": ("Keystone 3034", ""),
    "33": ("0603WAF330JT5E", "C23140"), "47": ("0603WAF470JT5E", "C23182"), "100": ("0603WAF1000T5E", "C22775"), "470": ("0603WAF4700T5E", "C23179"), "1k": ("0603WAF1001T5E", "C21190"),
    "2k2": ("0603WAF2201T5E", "C4190"), "4k7": ("0603WAF4701T5E", "C23162"), "10k": ("0603WAF1002T5E", "C25804"), "15k": ("0603WAF1502T5E", "C22809"), "100k": ("0603WAF1003T5E", "C25803"),
    "0": ("1206W4F0000T5E", "C17888"), "100n": ("CC0603KRX7R9BB104", "C14663"), "10n": ("0603B103K500NT", "C57112"), "10u": ("CL21A106KAYNNNE", "C15850"), "22u": ("CL21A226MAQNNNE", "C45783"),
}
ARRAYS = {"33": ("4D03WGJ0330T5E", "C25508"), "330": ("4D03WGJ0331T5E", "C12018")}

b, out = pcbnew.LoadBoard(sys.argv[1]), sys.argv[2]
groups, pos, hand = collections.defaultdict(list), [], collections.defaultdict(list)
for f in b.GetFootprints():
    ref, value = f.GetReference(), f.GetValue()
    if f.GetAttributes() & pcbnew.FP_EXCLUDE_FROM_BOM or ref.startswith("TP") and "Loop" not in f.GetFPIDAsString():
        continue
    fp = str(f.GetFPID().GetLibItemName())
    if all(p.GetAttribute() != pcbnew.PAD_ATTRIB_SMD for p in f.Pads()) or value == "CR2032":      # leaded parts and the battery holder by hand
        hand[value, fp].append(ref)
        continue
    mpn, lcsc = (ARRAYS if ref.startswith("RN") else PARTS)[value]
    groups[mpn, fp, lcsc].append(ref)
    c = f.GetPosition()
    pos.append((ref, "%.3fmm" % pcbnew.ToMM(c.x), "%.3fmm" % -pcbnew.ToMM(c.y), "Top", "%g" % (f.GetOrientationDegrees() % 360)))
key = lambda r: (r.rstrip("0123456789"), int("0" + r.lstrip("ABCDEFGHIJKLMNOPQRSTUVWXYZ")))
with open(os.path.join(out, "bom-jlcpcb.csv"), "w", newline="") as f:
    w = csv.writer(f)
    w.writerow(["Comment", "Designator", "Footprint", "LCSC Part #"])
    for (mpn, fp, lcsc), refs in sorted(groups.items(), key=lambda x: key(x[1][0])):
        w.writerow([mpn, ",".join(sorted(refs, key=key)), fp, lcsc])
with open(os.path.join(out, "cpl-jlcpcb.csv"), "w", newline="") as f:
    w = csv.writer(f)
    w.writerow(["Designator", "Mid X", "Mid Y", "Layer", "Rotation"])
    w.writerows(sorted(pos, key=lambda p: key(p[0])))
print("fitted by the manufacturer: %d parts of %d types; by hand: %d parts" % (len(pos), len(groups), sum(len(v) for v in hand.values())))
for (value, fp), refs in hand.items():
    print("  by hand:", value, ",".join(refs))
