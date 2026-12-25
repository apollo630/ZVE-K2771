# Build the ROM of the A7100_V30IDE
#
#   make            build build/v30ide.rom and the images of the four EPROMs, check the monitor against the original ROM
#   make test       run it in the simulation: all cases of test/test_rom.py and 400 starts with random delays (2 minutes)
#   make floppy     build/v30ide-ram.img: boot floppy that runs the ROM in the RAM, see ram-floppy/
#   make doc        doc/ACT-Monitor-Vx.y.pdf from doc/ACT-Monitor.md, with the version of the ROM in its name; needs the Python package markdown and Chromium
#   make clean
#
# Needs as86 (Debian/Ubuntu package bin86) and python3, make test also a C compiler.

AS86 = as86
PYTHON = python3
ORIGINAL = ../../../original/roms/ROM_A7100
ROM = build/v30ide.rom

all: $(ROM)

$(ROM): $(wildcard *.s) $(wildcard $(ORIGINAL)/src/*.s) rom_image.py $(ORIGINAL)/src/asm86_regreg.py
	mkdir -p build
	$(AS86) -0 -b build/v30ide.bin -l build/v30ide.lst -s build/v30ide.sym v30ide.s
	$(PYTHON) $(ORIGINAL)/src/asm86_regreg.py build/v30ide.bin build/v30ide.lst build/v30ide.tmp
	$(PYTHON) rom_image.py build/v30ide.tmp build/v30ide.sym $(ORIGINAL)/ZVE-K2771.10/ZVE-K2771.10.rom $@

floppy: $(ROM)
	$(PYTHON) ram-floppy/make_floppy.py

doc:
	$(PYTHON) doc/make_pdf.py

test: floppy
	$(PYTHON) test/test_rom.py
	$(PYTHON) test/test_rom.py --random 400

clean:
	rm -rf build

.PHONY: all floppy doc test clean
