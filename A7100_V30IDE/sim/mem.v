// Memory accesses over the system bus at a chosen CPU clock, see README.md. Built by run_mem.py, which adapts the models of original/sim.
`timescale 1ns / 100ps
`define CPU bp.dut.AHDS
module tests;
  real P = 203.45;                       // period of the CPU clock in ns
  integer XD = 466;                      // response time of the memory card, /MRDC to /XACK, in ns
  integer we = 0;                        // 0 = read, 1 = write
  integer fix = 1;                       // two inverters of the INTA glitch fix, not used here
  integer ide = 0; reg [15:0] dd = 0;    // IDE part of the piggyback board, not used here
  initial begin
    if ($value$plusargs("P=%f", P)); if ($value$plusargs("xack=%d", XD)); if ($value$plusargs("we=%d", we));
  end
  backplane bp();
  real t1, t_ale, t_aen, t_cmd, t_ack, t_rdy;
  reg on = 0;
  always @(posedge bp.dut.ALE) if (on) t_ale = $realtime - t1;
  always @(negedge bp.dut.GJDI.p06) if (on) t_aen = $realtime - t1;       // /AENC, input /AEN of the bus controller SBC
  always @(negedge bp.dut.MRDC_n or negedge bp.dut.MWTC_n) if (on) t_cmd = $realtime - t1;
  always @(negedge bp.dut.XACK_n) if (on) t_ack = $realtime - t1;
  always @(posedge bp.dut.READY) if (on) t_rdy = $realtime - t1;
  reg [15:0] d; integer i;
  initial begin
    #60000 `CPU.idle(4);
    for (i = 0; i < 4; i = i + 1) begin
      fork
        if (we) `CPU.write(0, 20'h20000 + 2 * i, 1, 16'h1234); else `CPU.read(0, 20'h20000 + 2 * i, 1, d);
        begin @(posedge `CPU.clk); @(negedge `CPU.clk); t1 = $realtime; on = 1; end
      join
      on = 0;
      if (i == 3) $display("%0s %0d clocks, %0d wait states, %0.0f ns; from T1: /AENC %0.0f  command %0.0f  /XACK %0.0f  READY %0.0f; arbiter /AEN %b",
                           we ? "write" : "read", `CPU.tw + 4, `CPU.tw, ($realtime - t1) + P, t_aen, t_cmd, t_ack, t_rdy, bp.dut.SB_AEN_n);
    end
    $finish(0);
  end
  initial #30_000_000 begin $display("no end"); $finish(0); end
endmodule
