#!/bin/bash -x
./applyIDAdif.py ZVE-K2771.10_patched.dif
./fixChkSum.py ZVE-K2771.10.rom.patched
./splitRom.py ZVE-K2771.10.rom.patched
cp ZVE-K2771.10-2*.rom ~/Data/Computers/A7100/A7100_Emulator/eproms/
