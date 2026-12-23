#!/bin/bash
# Builds the measuring floppy: measure.bin (program) and measure.img (image of a floppy for a Gotek, 653312 bytes).
# Needs as86 (Ubuntu package bin86).
cd "$(dirname "$0")" || exit 1
as86 -w- -0 -b measure.bin measure.asm || { echo "as86 failed"; exit 1; }

# The program begins at the first byte. More copies of it fill the first tracks, so that the read tests see changing data.
for i in 1 2 3 4 5; do cat measure.bin; done > measure.img
truncate -s 653312 measure.img
ls -l measure.bin measure.img
