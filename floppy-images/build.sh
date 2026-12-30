#!/bin/bash
# Builds all floppy images from their sources and copies them here. Run it after every change of a floppy or of the ROM,
# then update the versions in README.md. Needs as86 (Ubuntu package bin86), python3 and make.
set -e
cd "$(dirname "$0")"
make -C ../A7100_V30IDE/rom/v30ide floppy
for dir in cf-test measure boot timer-test hardware-test; do (cd src/$dir && ./build.sh); done
cp ../A7100_V30IDE/rom/v30ide/build/v30ide-ram.img src/cf-test/cftest.img src/measure/measure.img src/measure/boot15.img \
   src/boot/v30ideboot.img src/timer-test/timertest.img src/hardware-test/hwtest.img .
sha256sum ./*.img
