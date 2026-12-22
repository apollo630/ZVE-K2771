// Build options, can be overridden with iverilog -D
`ifndef TIMEOUT_NS
`define TIMEOUT_NS 10_000_000
`endif
`ifndef ROMDIR
`define ROMDIR "../roms/ROM_A7100/ZVE-K2771.10/ZVE-K2771.10-"
`endif
`define ROM_ALL "../roms/ROM_A7100/ZVE-K2771.10/ZVE-K2771.10.rom"
`define ROM_CGCL {`ROMDIR, "262.rom"}
`define ROM_BOCL {`ROMDIR, "261.rom"}
`define ROM_AWCL {`ROMDIR, "260.rom"}
`define ROM_AHCL {`ROMDIR, "259.rom"}
