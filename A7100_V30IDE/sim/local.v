// EPROM and on-board I/O accesses at a chosen CPU clock, see README.md. Built by run_local.py, which adapts the models of original/sim.
`timescale 1ns / 100ps
`define CPU bp.dut.AHDS
module tests;
  real P = 203.45;                       // period of the CPU clock in ns
  integer XD = 466;                      // response time of a memory card, not used here
  integer fix = 1;                       // two inverters of the INTA glitch fix, not used here
  integer ide = 0; reg [15:0] dd = 0;    // IDE part of the piggyback board, not used here
  integer t_adr = 390, t_ce = 390;       // access time of the EPROMs from the address and from /CE in ns
  initial begin
    if ($value$plusargs("P=%f", P)); if ($value$plusargs("t_adr=%d", t_adr)); if ($value$plusargs("t_ce=%d", t_ce));
  end
  backplane bp();
  real rd0, rd_ns, wr0, wr_ns;           // length of the last strobe on the board
  always @(negedge bp.dut.IO_RD_n) rd0 = $realtime;
  always @(posedge bp.dut.IO_RD_n) rd_ns = $realtime - rd0;
  always @(negedge bp.dut.IO_WT_n) wr0 = $realtime;
  always @(posedge bp.dut.IO_WT_n) wr_ns = $realtime - wr0;
  reg [7:0] rom[0:32767];
  reg [15:0] d; integer i, a, f, bad, clocks;
  initial begin
    f = $fopen("rom.bin", "rb"); i = $fread(rom, f);
    #60000 `CPU.idle(4);
    bad = 0;
    for (i = 0; i < 400; i = i + 1) begin
      a = (i * 158) % 32768;
      `CPU.read(0, 20'hF8000 + a, 1, d);
      if (d !== {rom[a + 1], rom[a]}) bad = bad + 1;
    end
    clocks = `CPU.tw + 4;
    $display("EPROM: %0d clocks, %s (%0d of 400 words wrong)", clocks, bad ? "BAD" : "good", bad);
    `CPU.read(1, 20'h000C8, 0, d); clocks = `CPU.tw + 4; `CPU.idle(3);
    $display("input from a port of the board: %0d clocks, /RD %0.0f ns", clocks, rd_ns);
    `CPU.write(1, 20'h000D6, 0, 16'h0030); clocks = `CPU.tw + 4; `CPU.idle(3);
    $display("output to a port of the board: %0d clocks, /WR %0.0f ns", clocks, wr_ns);
    $finish(0);
  end
  initial #30_000_000 begin $display("no end"); $finish(0); end
endmodule
