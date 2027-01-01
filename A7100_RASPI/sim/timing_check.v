// Measures the times at the CPU socket and at the chips behind it during all tests of ../../original/sim/tests.v, and
// compares the smallest value with the limit of the data sheet. Second top-level module, reads the signals of tests.bp.
`timescale 1ns / 100ps
`ifndef DOE
`define DOE doe_d
`endif
module timing_check;
  `define D tests.bp.dut
  wire clk = `D.CLK, rst = `D.RESET;
  wire [2:0] s = {`D.S2_n, `D.S1_n, `D.S0_n};
  wire act = (s != 3'b111);
  wire [19:0] a = {`D.AD13, `D.AD12, `D.AD11, `D.AD10, `D.ADF, `D.ADE, `D.ADD, `D.ADC, `D.ADB, `D.ADA, `D.AD9, `D.AD8,
                   `D.AD7, `D.AD6, `D.AD5, `D.AD4, `D.AD3, `D.AD2, `D.AD1, `D.AD0};
  wire on = tests.bp.watch === 1'b1 && !rst;
  localparam N = 17;
  real m [0:N-1]; real lim [0:N-1]; reg [8*62-1:0] name [0:N-1]; integer i;
  real CLK_LOW_LOSS;                      // the 8284 may shorten the Low phase by 15 ns (data sheet)
  initial begin
    CLK_LOW_LOSS = 15;
    for (i = 0; i < N; i = i + 1) begin m[i] = 1.0e9; name[i] = ""; lim[i] = 0; end
    name[0] = "status active before CLK rises in T1 (8289 TSVCH)";            lim[0] = 65;
    name[1] = "status passive before CLK falls (8289 TSHCL)";                 lim[1] = 50;
    name[2] = "status stays passive after CLK rises (8289 THVCH)";            lim[2] = 10;
    name[3] = "status stays active after CLK falls (8289 THVCL)";             lim[3] = 10;
    name[4] = "address valid before ALE falls (8282 TIVSL, less 15)";         lim[4] = 0;
    name[5] = "address stays after ALE falls (8282 TSLIX)";                   lim[5] = 25;
    name[6] = "/LB-ADR valid before T2 (8289 TCLSR1)";                        lim[6] = 0;
    name[7] = "write data valid before /IO-WT falls";                         lim[7] = 0;
    name[8] = "write data valid before /IO-WT rises (8253 tDW)";                    lim[8] = 300;
    name[9] = "write data stay after /IO-WT rises (8253, 8255 at most 40)";   lim[9] = 40;
    name[10] = "read data valid before CLK falls, T4 (8086 TDVCL)";           lim[10] = 30;
    name[11] = "read data stay after CLK falls, T4 (8086 TCLDX)";             lim[11] = 10;
    name[12] = "card off AD before the ZVE drives AD (read)";                 lim[12] = 0;
    name[13] = "card off AD before the cascade address (INTA)";               lim[13] = 0;
    name[14] = "ZVE off AD before the card drives AD";                        lim[14] = 0;
    name[15] = "/LOCK active before CLK falls (8289 TCLLL2)";                 lim[15] = 40;
    name[16] = "/BHE unchanged after the status is passive, until T4";        lim[16] = 0;
  end
  integer show; initial if (!$value$plusargs("show=%d", show)) show = -1;      // +show=N prints where value N gets smaller
  task put(input integer n, input real v);
    if (on && v < m[n]) begin m[n] = v; if (n == show) $display("%t SHOW %0.0f  status %b latched /S2-/S0 %b%b%b address %h", $time, v, s, `D.ADV_IO_ADR_n, `D.S1L_n, `D.S0L_n, tests.bp.ab); end
  endtask

  time r, f, sa, sp, av, ale_f, lb, wv, wt_r, bh, rdv; reg t1, t4; reg io_w;
  initial begin r = 0; f = 0; sa = 0; sp = 0; av = 0; ale_f = 0; lb = 0; wv = 0; wt_r = 0; bh = 0; t1 = 0; t4 = 0; io_w = 0; end
  always @(posedge act) begin sa = $time; t1 = 1; put(2, $time - r); end
  always @(negedge act) begin sp = $time; put(3, $time - f); end
  always @(posedge clk) begin r = $time; if (act && t1) begin put(0, $time - sa); t1 = 0; end end
  always @(negedge clk) begin
    if (!act && t4) begin put(1, $time - sp); if (rd_cyc) begin put(10, $time - av); e_hold = 1; rdv = $time; end t4 = 0; end
    if (act && s !== 3'b011 && !t1) t4 = 1;
    f = $time;
  end
  wire rd_cyc = (`D.DB_CS_n === 1'b0) && (`D.DB_DIR === 1'b1);
  reg e_hold; initial e_hold = 0;
  always @(a[15:0]) begin
    if (e_hold && $time > rdv) begin put(11, $time - rdv); e_hold = 0; end
    if (ale_f != 0) begin put(5, $time - ale_f); ale_f = 0; end
    if (wt_r != 0) begin put(9, $time - wt_r); wt_r = 0; end
    av = $time;
  end
  always @(negedge `D.LBC_ALE) if (s !== 3'b000 && s !== 3'b011) begin put(4, $time - av - CLK_LOW_LOSS); ale_f = $time; end
  // /LB-ADR: time from its last change to the falling edge at the start of T2, only if it is needed (a memory or port cycle)
  reg q; initial q = 0;
  always @(posedge `D.LBC_ALE) q = 1;
  always @(`D.LB_ADR_n) lb = $time;
  always @(negedge clk) if (q && `D.LBC_ALE === 1'b0) begin
    q = 0;
    begin : late reg v0; time tf; v0 = `D.LB_ADR_n; tf = $time; if (tf - lb < 200) put(6, tf - lb);
      fork : w #150; @(`D.LB_ADR_n) begin put(6, 0.0 - ($time - tf)); end join_any disable w; end
  end
  always @(negedge `D.IO_WT_n) begin io_w = 1; put(7, $time - av); end
  always @(posedge `D.IO_WT_n) if (io_w) begin put(8, $time - av); wt_r = $time; io_w = 0; end
  // who drives AD
  wire card = (tests.bp.dut.AHDS.`DOE === 1'b1);
  wire zve = rd_cyc, mce = (`D.LBC_MCE === 1'b1);
  time c_off, z_off; initial begin c_off = 0; z_off = 0; end
  always @(negedge card) c_off = $time;
  always @(negedge zve or negedge mce) z_off = $time + 25;          // 8286: disable time 25 ns at most
  always @(posedge zve) put(12, card ? -1.0 : $time - c_off);
  always @(posedge mce) put(13, card ? -1.0 : $time - c_off);
  always @(posedge card) put(14, $time * 1.0 - z_off);
  always @(negedge `D.LOCK_n) begin : lck time t; t = $time; @(negedge clk) put(15, $time - t); end
  always @(`D.BHE_n) if (act && `D.LBC_ALE !== 1'b1) put(16, -1.0); else put(16, $time - f);

  final begin
    $display("TIMES (ns)                                                       smallest  limit  reserve");
    for (i = 0; i < N; i = i + 1) if (m[i] < 1.0e8) $display("  %-62s %8.0f %6.0f %8.0f%0s", name[i], m[i], lim[i], m[i] - lim[i], m[i] < lim[i] ? "  <--" : "");
  end
endmodule
