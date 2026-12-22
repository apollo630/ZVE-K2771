# Patched ROM of the A7100_V30IDE: builds the image from the commented sources of the original ROM and compares it with the image of Jens.
#   make          sources + source-changes.patch -> build/a7100.rom, comparison
#   make dif      the same image from the original ROM with the tools of Jens (IDA difference file, check sum, split)
#   make clean
# Needs as86 (package bin86), patch and python3.

ORIG = ../../original/roms/ROM_A7100
IMAGE = ZVE-K2771.10.rom.patched

all:
	rm -rf build/src && mkdir -p build
	cp -r $(ORIG)/src build/src
	rm -rf build/src/build
	patch -p1 -d build/src < source-changes.patch
	$(MAKE) -C build/src rom
	cp build/src/build/a7100.rom build/src/build/a7100.lst build/
	cmp build/a7100.rom $(IMAGE)
	@echo "build/a7100.rom is identical to $(IMAGE)"

dif:
	rm -rf build/dif && mkdir -p build/dif
	cp $(ORIG)/ZVE-K2771.10/ZVE-K2771.10.rom ZVE-K2771.10_patched.dif build/dif/
	cd build/dif && python3 ../../applyIDAdif.py ZVE-K2771.10_patched.dif
	cd build/dif && python3 ../../fixChkSum.py ZVE-K2771.10.rom.patched
	cd build/dif && python3 ../../splitRom.py ZVE-K2771.10.rom.patched
	cmp build/dif/$(IMAGE) $(IMAGE)
	for n in 259 260 261 262; do cmp build/dif/ZVE-K2771.10-$$n.rom ZVE-K2771.10-$$n.rom || exit 1; done
	@echo "the tools give the same images"

clean:
	rm -rf build

.PHONY: all dif clean
