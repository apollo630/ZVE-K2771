#!/usr/bin/python3

#F800:4144 [B9] MOV CX,3FFFh
#
#F800:4147 [8A] MOV DL,ES:[BP]0 (00h)
#F800:414B [03] ADD AX,DX (0000h+0000h->0000h)
#F800:414D [45] INC BP (->0001h)
#F800:414E [8A] MOV DL,ES:[BP]0 (FFh)
#F800:4152 [03] ADD BX,DX (0000h+00FFh->00FFh)
#F800:4154 [45] INC BP (->0002h)
#F800:4155 [E2] LOOP -16 (F800:4146)
#F800:4147 [8A] MOV DL,ES:[BP]0 (FFh)
#:
#F800:4147 [8A] MOV DL,ES:[BP]0 (FFh)
#F800:414B [03] ADD AX,DX (7BFAh+00FFh->7CF9h)
#F800:414D [45] INC BP (->7FFDh)
#F800:414E [8A] MOV DL,ES:[BP]0 (FFh)
#F800:4152 [03] ADD BX,DX (E774h+00FFh->E873h)
#F800:4154 [45] INC BP (->7FFEh)
#F800:4155 [E2] LOOP -16 (F800:4146)
#
#F800:4157 [02] ADD AH,AL (7Ch+F9h->175h)
#F800:4159 [02] ADD BH,BL (E8h+73h->15Bh)
#
#F800:415B [8A] MOV BL,AH (75h)
#F800:415D [89] MOV DS:06A0h,BX (5B75h)
#F800:4161 [3A] CMP BL,ES:[BP]0 (75h,75h)
#F800:4165 [75] JNZ 18 (F800:4179)
#F800:4167 [3A] CMP BH,ES:[BP]+1 (5Bh,5Bh)
#F800:416B [75] JNZ 12 (F800:4179)
#F800:416D [5D] POP BP (09C8h)
#F800:416E [8D] LEA AX,2DEDh (2DEDh)
#F800:4172 [50] PUSH AX (2DEDh)
#F800:4173 [E8] CALL -3551 (F800:3397)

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
  file = open(filename, "rb+")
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

# There are 32766 Bytes to calculate the checksum from
# The 2 very last bytes contain the checksum itself
numBytes = 32768 - 2

# sum up even and odd bytes seperately
evenSum = 0
oddSum = 0
for i in range(0, numBytes, 2):
  evenSum += content[i]
  oddSum += content[i+1]

# split evenSum and oddSum into they low bytes and high bytes
evenLow = evenSum & 0xff
evenHigh = (evenSum >> 8) & 0xff
oddLow = oddSum & 0xff
oddHigh = (oddSum >> 8) & 0xff

# checksum = lowByte(lowByte + highByte)
evenChkSum = (evenLow + evenHigh) & 0xff
oddChkSum = (oddLow + oddHigh) & 0xff

print("evenChkSum: " + hex(evenChkSum))
print("oddChkSum: " + hex(oddChkSum))

# update file with correct checksum
file.seek(32766)
file.write(evenChkSum.to_bytes(1,"little"))
file.write(oddChkSum.to_bytes(1,"little"))

# close file
file.close()
exit(0)
