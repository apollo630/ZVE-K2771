# Board simulation of the ZVE K2771.10, see README.md
MODELS = config.vh models_ttl.v models_lsi.v cpu_bfm.v
IV = iverilog -g2012 -I .
NET = $(wildcard ../schematics/K2771.10/kicad/netlist/*.net.txt) jumpers_K2771.10.txt gen_verilog.py
PARTS = 1 2 3 4

test: $(PARTS:%=build/part%.log)
	@cat $^ | grep -E "FAIL|passed|fight|error" ; ! grep -qE "FAIL|bus fight" $^

build/board.v: $(NET)
	@mkdir -p build
	python3 gen_verilog.py > $@ 2> build/notes.txt

build/tests.vvp: build/board.v $(MODELS) backplane.v tests.v prom_cwcl.hex
	$(IV) -s tests -o $@ $(MODELS) build/board.v backplane.v tests.v

build/part%.log: build/tests.vvp
	vvp -n $< +part=$* > $@

coverage: build/board.v
	python3 coverage.py

clean:
	rm -rf build

.PHONY: test coverage clean
.PRECIOUS: build/part%.log
