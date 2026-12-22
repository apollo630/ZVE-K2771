#/bin/bash

# assemble stuff for 8086
as86 -w- -0 -b v30ideboot.bin v30ideboot.asm
(($? != 0)) && { printf '%s\n' "as86 exited with non-zero"; exit 1; }

# print size
ls -l v30ideboot.bin

# extend v30ideboot.bin to disk image size of 653312 Bytes
cp v30ideboot.bin v30ideboot.img
dd if=/dev/null of=v30ideboot.img obs=653312 seek=1 2>/dev/null


