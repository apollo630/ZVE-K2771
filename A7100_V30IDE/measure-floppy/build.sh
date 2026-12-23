#!/bin/bash
# Builds the two floppies: measure (measuring program) and boot15 (start of another floppy at 15 MHz).
# NAME.bin is the program, NAME.img the image of a floppy for a Gotek, 653312 bytes. Needs as86 (Ubuntu package bin86).
cd "$(dirname "$0")" || exit 1
for name in measure boot15; do
    as86 -w- -0 -b $name.bin $name.asm || { echo "as86 failed"; exit 1; }

    # The program begins at the first byte. More copies of it fill the first tracks, so that the read tests see changing data.
    for i in 1 2 3 4 5; do cat $name.bin; done > $name.img
    truncate -s 653312 $name.img
done
ls -l ./*.bin ./*.img
