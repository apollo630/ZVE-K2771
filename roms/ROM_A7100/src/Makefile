# Build the ROM of the A7100 (ZVE K2771.10) from the as86 sources
#
#   make            build build/a7100.rom, check the check sum and compare the
#                   image with the original ROM
#   make rom        build only (for changed sources, corrects the check sum)
#   make split      write the images of the four EPROMs to build/
#   make clean
#
# Needs as86 (Debian/Ubuntu package bin86) and python3.

AS86 = as86
PYTHON = python3
ORIG = ../ZVE-K2771.10/ZVE-K2771.10.rom
SPLIT = ../ZVE-K2771.10/splitrom.py
ROM = build/a7100.rom

all: compare

$(ROM): $(wildcard *.s) asm86_regreg.py
	mkdir -p build
	$(AS86) -0 -b build/a7100.bin -l build/a7100.lst a7100.s
	$(PYTHON) asm86_regreg.py build/a7100.bin build/a7100.lst $@

compare: $(ROM)
	$(PYTHON) rom_sum.py $(ROM)
	cmp $(ROM) $(ORIG)
	@echo "$(ROM) is identical to the original ROM"

rom: $(ROM)
	$(PYTHON) rom_sum.py --fix $(ROM)

split: $(ROM)
	cd build && $(PYTHON) ../$(SPLIT) a7100.rom

clean:
	rm -rf build

.PHONY: all compare rom split clean
