#!/bin/bash
# Builds cftest.bin (the program) and cftest.img (floppy image for a Gotek, 653312 bytes, track 0 side 0 FM, the others
# MFM). The program begins at the first byte. Needs as86 (Ubuntu package bin86).
cd "$(dirname "$0")" || exit 1
as86 -w- -0 -b cftest.bin cftest.asm || { echo "as86 failed"; exit 1; }
cp cftest.bin cftest.img
truncate -s 653312 cftest.img
ls -l cftest.bin cftest.img
