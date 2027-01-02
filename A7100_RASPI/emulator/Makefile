# make: everything for the tests; make test: all tests without recordings (test/check.py --help); needs gcc, nasm, Python
# make bench: programs for bench/measure.py
CFLAGS = -std=gnu11 -O2 -Wall -Wextra -Wno-parentheses
CORE = build/cpu.o build/a7100.o build/debug.o
HEADERS = src/cpu.h src/a7100.h src/link.h test/cards.h
EMU = ../../A7100_V30IDE/sim/emu.c
ROMS = build/ports.rom build/keys.rom build/keys2.rom build/reset.rom build/prefix.rom build/prefix30.rom build/threads.rom

all: build/machine build/threads build/recorded $(ROMS)

build/%.o: src/%.c $(HEADERS) | build
	$(CC) $(CFLAGS) -c -o $@ $<
build/machine.o: test/machine.c $(HEADERS) | build
	$(CC) $(CFLAGS) -c -o $@ $<
build/cards.o: test/cards.c $(EMU) $(HEADERS) | build
	$(CC) $(CFLAGS) -Wno-unused-function -c -o $@ $<
build/machine: build/machine.o build/cards.o $(CORE)
	$(CC) -o $@ $^ -lm
build/threads: test/threads.c $(CORE)
	$(CC) $(CFLAGS) -pthread -o $@ $^
build/recorded: test/recorded.c build/cpu.o
	$(CC) $(CFLAGS) -o $@ $^
build/bench: bench/bench.c $(CORE)
	$(CC) $(CFLAGS) -pthread -o $@ $^
build/speed.rom: bench/speed.asm | build
	nasm -f bin -o $@ $<
build/keys2.rom: test/keys.asm | build
	nasm -DSPECIFIC -f bin -o $@ $<
build/prefix30.rom: test/prefix.asm | build
	nasm -DV30 -f bin -o $@ $<
build/%.rom: test/%.asm | build
	nasm -f bin -o $@ $<
build:
	mkdir -p build

bench: build/bench build/threads build/speed.rom build/threads.rom

test: all
	python3 test/check.py

clean:
	rm -rf build
.PHONY: all bench test clean
