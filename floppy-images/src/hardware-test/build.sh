#!/bin/bash
# Builds hwtest.bin (the program) and hwtest.img (floppy image for a Gotek, 653312 bytes, track 0 side 0 FM, the others
# MFM). The program begins at the first byte. Needs as86 (Ubuntu package bin86).
cd "$(dirname "$0")" || exit 1
as86 -w- -0 -b hwtest.bin hwtest.asm || { echo "as86 failed"; exit 1; }
cp hwtest.bin hwtest.img
truncate -s 653312 hwtest.img
ls -l hwtest.bin hwtest.img
