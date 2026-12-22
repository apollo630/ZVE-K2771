#!/usr/bin/python3

# apply IDA diff files of the following format:
# This difference file has been created by IDA Pro
#
# ZVE-K2771.10.rom
# 00002DAF: 49 2E
# 00002DB0: 44 20
# 00002DB1: 45 54
# 00002DB2: 4E 45

from sys import argv

#### main() ####

# collect command line args
try:
  patchfile_name = argv[1]
except Exception:
  print("Usage: " + argv[0] + " <ida_patchfile.dif>")
  exit(8)

# open and process IDA patch file
try:
  patchfile = open(patchfile_name, "r")
except Exception:
  print("Cannot open IDA patchfile " + patchfile_name)
  exit(8)

for line in patchfile.readlines():
  lineArr = line.split()

  # name of original binary file
  if len(lineArr) == 1:
    # open binary, read it into content variable and close it
    try:
      binary_name = lineArr[0]
      binary = open(binary_name, "rb")
    except Exception:
      print("Cannot open binary input file " + binary_name)
      patchfile.close()
      exit(8)
    content = bytearray(binary.read())
    binary.close()

  # actual patch lines have 3 colums: <offser> <old value> <new value>
  # 00002DAF: 49 2E  
  if len(lineArr) == 3:
    offset = int(lineArr[0][:-1], 16)
    newval = int(lineArr[2], 16)
    content[offset] = newval

patchfile.close()

# write out updated content to new_binary
try:
  new_binary = open(binary_name + ".patched", "wb")
except Exception:
  print("Cannot open binary output file " + new_binary_name)
  exit(8)
new_binary.write(content)
new_binary.close()

exit(0)
