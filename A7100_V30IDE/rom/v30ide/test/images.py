"""Disk images for test_rom.py: floppies and IDE devices with the test programs of this folder. No third-party software."""
import os
import struct
import subprocess

HERE = os.path.dirname(os.path.abspath(__file__))
BLOCK = 1024                                        # of the V7 file system
FLOPPY = 653312                                     # track 0 side 0: 16 * 128 bytes, 159 tracks with 16 * 256 bytes


def assemble(name, build):
    out = os.path.join(build, name)
    subprocess.run(["as86", "-0", "-b", out + ".bin", "-l", out + ".lst", name + ".s"], cwd=HERE, check=True)
    code = bytearray(open(out + ".bin", "rb").read())
    return code + bytes(len(code) & 1)


def words(count, seed=1):
    """Different words as test data."""
    return b"".join(struct.pack("<H", (0x1234 + (i + seed) * 0x6F35) & 0xFFFF) for i in range(count))


def total(data):
    return sum(struct.unpack("<%dH" % (len(data) // 2), data)) & 0xFFFF


def kernel(build, text_size=50048, data_size=30000):
    """Kernel file: header with the magic number 0411 (octal), text and data. The default sizes are like those of MUTOS."""
    text = assemble("kernel", build)
    text += words((text_size - len(text)) // 2)
    data = b"\xEE" * 0x1006 + words((data_size - 0x1006) // 2, 7)
    struct.pack_into("<4H", text, 2, (len(text) - 10) // 2, (data_size - 0x1006) // 2, total(text[10:]), total(data[0x1006:]))
    return struct.pack("<8H", 0o411, len(text), len(data), 0x400, 0, 0, 0, 0) + bytes(text) + data


def long(v):                                        # high word first
    return struct.pack("<HH", v >> 16, v & 0xFFFF)


def file_system(files, blocks=1200, first_node=3):
    """V7 file system with the root directory and these files (name: contents). first_node: i-node of the first file."""
    image = bytearray(blocks * BLOCK)
    nodes = max(first_node + len(files), 16)
    free = 2 + (nodes + 15) // 16                   # block 1: super block, from 2 on: i-nodes

    def store(node, mode, data):
        nonlocal free
        used = []
        for at in range(0, len(data), BLOCK):
            part = data[at:at + BLOCK]
            if any(part):
                image[free * BLOCK:free * BLOCK + len(part)] = part
                used.append(free)
                free += 1
            else:
                used.append(0)                      # a block with zeros is not stored
        numbers = (used[:10] + [0] * 10)[:10] + [0, 0, 0]
        if len(used) > 10:
            numbers[10] = free
            table = b"".join(long(n) for n in used[10:])
            image[free * BLOCK:free * BLOCK + len(table)] = table
            free += 1
        packed = b"".join(bytes([n >> 16]) + struct.pack("<H", n & 0xFFFF) for n in numbers)
        entry = struct.pack("<4H", mode, 1, 0, 0) + long(len(data)) + packed + bytes(13)
        image[2 * BLOCK + (node - 1) * 64:2 * BLOCK + node * 64] = entry
        assert len(entry) == 64

    root = [(2, "."), (2, ".."), (0, "deleted")]
    for node, (name, data) in enumerate(files.items(), first_node):
        root.append((node, name))
        store(node, 0o100755, data)
    store(2, 0o40777, b"".join(struct.pack("<H14s", n, name.encode()) for n, name in root))
    image[BLOCK:BLOCK + 6] = struct.pack("<H", 2 + (nodes + 15) // 16) + long(blocks)
    assert free <= blocks
    return bytes(image)


def partition(image, start=63):
    """Device with a partition table and the file system in the first partition."""
    mbr = bytearray(512)
    struct.pack_into("<BBBBBBBBHHHH", mbr, 0x1BE, 0x80, 1, 1, 0, 1, 1, 1, 1, start & 0xFFFF, start >> 16, len(image) // 512, 0)
    mbr[0x1FE:] = b"\x55\xAA"
    return bytes(mbr) + bytes((start - 1) * 512) + image


def old_boot_sector(image, start):
    """File system on the whole device, with a rest of an old MBR in its first sector: signature and first partition entry."""
    mbr = bytearray(512)
    struct.pack_into("<HH", mbr, 0x1BE + 8, start & 0xFFFF, start >> 16)
    mbr[0x1FE:] = b"\x55\xAA"
    return bytes(mbr) + image[512:]


def floppy(build):
    """Floppy with a boot label at 180H. From block 6 on every block contains its number."""
    image = assemble("floppy", build)
    assert len(image) <= 6 * 256
    image += bytes(6 * 256 - len(image))
    for block in range(6, FLOPPY // 256):
        image += struct.pack("<H", block) * 128
    return bytes(image)


def program_floppy(build, size=0x3000, segment=0x0200):
    """Floppy with a program file in the format of SCP 1700 and CP/K from block 0 on."""
    code = assemble("program", build)
    code += words((size - len(code)) // 2)
    struct.pack_into("<2H", code, 2, (size - 6) // 2, total(code[6:]))
    header = bytearray(128)
    struct.pack_into("<BHH", header, 0, 1, size // 16, segment)
    header[0x0B] = 0x0F                             # label: valid, 5.25 inch, 2 sides, MFM
    struct.pack_into("<H", header, 0x1D, 0x0100)    # size of a block
    image = bytes(header) + bytes(code)
    return image + bytes(FLOPPY - len(image))
