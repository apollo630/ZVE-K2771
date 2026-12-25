#!/bin/bash
# Builds all floppy images from their sources and copies them here. Run it after every change of a floppy or of the ROM,
# then update the versions in README.md. Needs as86 (Ubuntu package bin86), python3 and make.
set -e
cd "$(dirname "$0")"
make -C ../rom/v30ide floppy
for dir in cf-test-floppy measure-floppy boot-floppy timer-test-floppy hardware-test-floppy; do (cd ../$dir && ./build.sh); done
cp ../rom/v30ide/build/v30ide-ram.img ../cf-test-floppy/cftest.img ../measure-floppy/measure.img ../measure-floppy/boot15.img \
   ../boot-floppy/v30ideboot.img ../timer-test-floppy/timertest.img ../hardware-test-floppy/hwtest.img .
sha256sum ./*.img
