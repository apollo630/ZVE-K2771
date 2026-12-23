# Build the ROM of the A7100_V30IDE
#
#   make            build build/v30ide.rom and the images of the four EPROMs, check the monitor against the original ROM
#   make clean
#
# Needs as86 (Debian/Ubuntu package bin86) and python3.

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

clean:
	rm -rf build

.PHONY: all clean
