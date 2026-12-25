#!/bin/bash
# Builds timertest.bin (the program) and timertest.img (floppy image for a Gotek, 653312 bytes, track 0 side 0 FM, the
# others MFM). The program begins at the first byte. Needs as86 (Ubuntu package bin86).
cd "$(dirname "$0")" || exit 1
as86 -w- -0 -b timertest.bin timertest.asm || { echo "as86 failed"; exit 1; }
cp timertest.bin timertest.img
truncate -s 653312 timertest.img
ls -l timertest.bin timertest.img
