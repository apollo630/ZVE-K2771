#!/usr/bin/python3

# take a 32 KiB ROM image as imput and write four 8 KiB ROM images as output
# for use with Robotron A7100

# lower 16k
#echo "writing lower 16k ROMS ${LOWER_EVEN} and ${LOWER_ODD}.."
#for ((i = 0; i < 8192; i++)) ; do
#    dd bs=1 count=1 <&3 >> ${LOWER_EVEN} 2> /dev/null
#    dd bs=1 count=1 <&3 >> ${LOWER_ODD} 2> /dev/null
#done

# upper 16k
#echo "writing upper 16k ROMS ${UPPER_EVEN} and ${UPPER_ODD}.."
#for ((i = 0; i < 8192; i++)) ; do
#    dd bs=1 count=1 <&3 >> ${UPPER_EVEN} 2> /dev/null
#    dd bs=1 count=1 <&3 >> ${UPPER_ODD} 2> /dev/null
#done

from sys import argv

#### main() ####

# collect command line args
try:
  filename = argv[1]
except Exception:
  print("Usage: " + argv[0] + " ZVE-K2771.rom")
  exit(8)

# open and read file into content variable
try:
  file = open(filename, "rb")
except Exception:
  print("Cannot open " + filename)
  exit(8)

# read file content
content = bytearray(file.read())

# check for correct size
if len(content) != 32768:
  print("File size != 32768")
  file.close()
  exit(8)

# open 4 splitrom files for write
# ZVE-K2771.10-259.rom: upper 16k, odd addresses (bit 8..15)
# ZVE-K2771.10-260.rom: lower 16k, odd addresses (bit 8..15)
# ZVE-K2771.10-261.rom: upper 16k, even addresses (bit 0..7)
# ZVE-K2771.10-262.rom: lower 16k, even addresses (bit 0..7)
try:
  lower_even = open("ZVE-K2771.10-262.rom", "wb")
  lower_odd = open("ZVE-K2771.10-260.rom", "wb")
  upper_even = open("ZVE-K2771.10-261.rom", "wb")
  upper_odd = open("ZVE-K2771.10-259.rom", "wb")
except Exception:
  print("Cannot open splitrom files")
  file.close()
  exit(8)

# write out splitrom content
halfRomSize = 16384

# lower 16k roms
for i in range(0, halfRomSize, 2):
  lower_even.write(content[i].to_bytes(1,"little"))
  lower_odd.write(content[i+1].to_bytes(1,"little"))
# upper 16k roms
for i in range(0, halfRomSize, 2):
  upper_even.write(content[halfRomSize+i].to_bytes(1,"little"))
  upper_odd.write(content[halfRomSize+i+1].to_bytes(1,"little"))

# close files
file.close()
lower_even.close()
lower_odd.close()
upper_even.close()
upper_odd.close()
exit(0)
