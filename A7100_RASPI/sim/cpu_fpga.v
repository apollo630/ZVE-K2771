// The FPGA card in the CPU socket of the ZVE, seen from the socket. Replaces ../../original/sim/cpu_bfm.v and has the same
// tasks, so all tests of the board run with it. Rules and limits: ../bus-cycles.md.
// It is a state machine with a free-running 100 MHz clock, like the later design: CLK, READY and AD are only known as
// samples taken every 10 ns, and every output changes OUT ns after a clock edge of the FPGA.
`timescale 1ns / 100ps
`ifndef IN_NS
`define IN_NS 11
`endif
`ifndef OUT_NS
`define OUT_NS 19
`endif
`ifndef FILTER
`define FILTER 2
`endif
`ifndef READY_WAIT
`define READY_WAIT 2
`endif
module Q330(inout p02, inout p03, inout p04, inout p05, inout p06, inout p07, inout p08, inout p09, inout p10,
            inout p11, inout p12, inout p13, inout p14, inout p15, inout p16, input p17, input p18, input p19,
            input p21, input p22, input p23, output p24, output p25, output p26, output p27, output p28,
            output p29, inout p30, inout p31, output p32, input p33, output p34, output p35, output p36,
            output p37, output p38, inout p39);
  parameter real IN = `IN_NS;            // socket -> FPGA register: series resistor, cable, level shifter
  parameter real OUT = `OUT_NS;          // FPGA clock -> socket: output register, level shifter, resistor, cable
  parameter integer FILTER = `FILTER;    // equal samples needed before an edge of CLK is accepted (>= 2)
  parameter integer READY_WAIT = `READY_WAIT;  // samples after the accepted falling edge before READY is evaluated
  parameter integer PAST = FILTER + 2;   // read data are taken this many samples before the accepted edge: 10 to 20 ns before CLK falls
  localparam INTA = 3'd0, IOR = 3'd1, IOW = 3'd2, HALT = 3'd3, FETCH = 3'd4, MEMR = 3'd5, MEMW = 3'd6, PASSIVE = 3'd7;
  wire [15:0] ad = {p39, p02, p03, p04, p05, p06, p07, p08, p09, p10, p11, p12, p13, p14, p15, p16};

  // ---- registers of the outputs
  reg [15:0] dout; reg doe; reg [3:0] hi; reg [2:0] s; reg bhe_n, lock_n;
  wire [15:0] dout_d; wire doe_d; wire [3:0] hi_d; wire [2:0] s_d; wire bhe_d, lock_d, off;
  assign #(OUT) dout_d = dout; assign #(OUT) doe_d = doe; assign #(OUT) hi_d = hi; assign #(OUT) s_d = s;
  assign #(OUT) bhe_d = bhe_n; assign #(OUT) lock_d = lock_n;
  assign off = p21;                      // RESET switches the drivers off without a clock
  assign {p39, p02, p03, p04, p05, p06, p07, p08, p09, p10, p11, p12, p13, p14, p15, p16} = (doe_d && !off) ? dout_d : 16'bz;
  assign {p35, p36, p37, p38} = off ? 4'bz : hi_d;
  assign (strong0, pull1) {p28, p27, p26} = off ? 3'b111 : s_d;
  assign p34 = off ? 1'bz : bhe_d;
  assign p29 = off ? 1'bz : lock_d;
  assign p32 = 1'b1;
  assign {p24, p25} = 2'b00;             // not connected on the card, Low here only to satisfy the netlist
  pullup(p30); pullup(p31);
  // floating AD bus: +float0 / +float1 pull it to one level, otherwise it keeps its last level (line capacitance)
  reg [15:0] keep; reg f0, f1; initial begin keep = 0; f0 = $test$plusargs("float0") != 0; f1 = $test$plusargs("float1") != 0; end
  always @(ad) if (!doe_d) #1 keep = ad; else keep = dout_d;
  wire [15:0] k = f0 ? 16'h0000 : f1 ? 16'hffff : keep;
  buf (weak0, weak1) (p16, k[0]); buf (weak0, weak1) (p15, k[1]); buf (weak0, weak1) (p14, k[2]);
  buf (weak0, weak1) (p13, k[3]); buf (weak0, weak1) (p12, k[4]); buf (weak0, weak1) (p11, k[5]);
  buf (weak0, weak1) (p10, k[6]); buf (weak0, weak1) (p09, k[7]); buf (weak0, weak1) (p08, k[8]);
  buf (weak0, weak1) (p07, k[9]); buf (weak0, weak1) (p06, k[10]); buf (weak0, weak1) (p05, k[11]);
  buf (weak0, weak1) (p04, k[12]); buf (weak0, weak1) (p03, k[13]); buf (weak0, weak1) (p02, k[14]);
  buf (weak0, weak1) (p39, k[15]);

  // ---- samples, one every 10 ns; h[0] is the newest
  reg fclk; initial begin fclk = 0; #3.7 forever #5 fclk = ~fclk; end
  wire clk_i, rdy_i; wire [15:0] ad_i;
  assign #(IN) clk_i = p19; assign #(IN) rdy_i = p22; assign #(IN) ad_i = ad;
  reg [7:0] ch, rh; reg [15:0] ah [0:7]; reg clk_f; integer i;
  event rise, fall, tick;
  initial begin ch = 0; rh = 0; clk_f = 0; for (i = 0; i < 8; i = i + 1) ah[i] = 0; end
  wire [7:0] ones = (1 << FILTER) - 1;
  always @(posedge fclk) begin
    ch = {ch[6:0], clk_i}; rh = {rh[6:0], rdy_i};
    for (i = 7; i > 0; i = i - 1) ah[i] = ah[i-1];
    ah[0] = ad_i;
    // one more sample against metastability (ch[1] is the first one that may be used)
    if (!clk_f && ((ch >> 1) & ones) == ones) begin clk_f = 1; -> rise; end
    else if (clk_f && ((ch >> 1) & ones) == 0) begin clk_f = 0; -> fall; end
    -> tick;
  end

  // ---- book-keeping for the tests
  integer tw, tw1, cycles; reg nmi_seen; reg [15:0] last; time t_valid, t_setup, min_setup, t_fall;
  initial begin
    doe = 0; dout = 0; hi = 0; s = PASSIVE; bhe_n = 1; lock_n = 1; tw = 0; tw1 = 0; cycles = 0; nmi_seen = 0; min_setup = 1000000;
    #1 if (p33 !== 1'b0) $display("8086: pin 33 must be Low (maximum mode)");
  end
  always @(posedge p17) nmi_seen = 1;
  always @(ad) t_valid = $time;
  always @(negedge p19) begin t_fall = $time; end

  task wait_idle(input integer n); repeat (n) @(fall); endtask

  // One bus cycle; called directly after the falling edge that starts T4 or an idle state.
  task cycle(input [2:0] st, input [19:0] a, input b_n, input [15:0] wd, output [15:0] rd);
    begin : cyc
      reg ok;
      cycles = cycles + 1; tw = 0;
      @(rise); doe = 0; s = st;                               // T4 or Ti: status, write data of the last cycle end
      @(fall);                                                // T1: address
      if (st != INTA) begin dout = a[15:0]; doe = 1; hi = a[19:16]; bhe_n = b_n; end
      else begin hi = $test$plusargs("float1") ? 4'hf : 4'h0; bhe_n = $test$plusargs("inta_bhe1") ? 1'b1 : 1'b0; end
      @(fall);                                                // T2: write data or turn-round
      if (st == IOW || st == MEMW) dout = wd; else doe = 0;
      hi = 4'b0010;
      @(fall);                                                // T3
      ok = 0;
      while (!ok) begin
        repeat (READY_WAIT) @(tick);
        if (rh[1] === 1'bx) $display("%t 8086: READY undefined", $time);
        ok = (rh[1] === 1'b1);
        if (ok) s = PASSIVE;                                  // the status ends in the last T3 or Tw
        @(fall);
        if (!ok) tw = tw + 1;
      end
      rd = ah[PAST]; last = rd; t_setup = t_fall - t_valid;   // start of T4
      if ((st == IOR || st == MEMR || st == FETCH) && t_setup < min_setup) min_setup = t_setup;
    end
  endtask

  // HALT: only the status code, about 1.5 clocks long
  task halt; begin @(rise); doe = 0; s = HALT; @(fall); @(fall); s = PASSIVE; @(fall); end endtask

  // idle states after a cycle; also removes the write data from the bus
  task idle(input integer n);
    if (n > 0) begin @(rise); doe = 0; repeat (n) @(fall); end
  endtask

  // transfers of 1 or 2 bytes, split into two cycles at odd word addresses like the 8086 does
  task read(input io, input [19:0] a, input word, output [15:0] d);
    reg [15:0] r, r2;
    if (!word) begin cycle(io ? IOR : MEMR, a, ~a[0], 0, r); d = a[0] ? r[15:8] : r[7:0]; end
    else if (!a[0]) begin cycle(io ? IOR : MEMR, a, 1'b0, 0, r); d = r; end
    else begin cycle(io ? IOR : MEMR, a, 1'b0, 0, r); cycle(io ? IOR : MEMR, a + 20'd1, 1'b1, 0, r2); d = {r2[7:0], r[15:8]}; end
  endtask
  task write(input io, input [19:0] a, input word, input [15:0] d);
    reg [15:0] r;
    if (!word) cycle(io ? IOW : MEMW, a, ~a[0], {d[7:0], d[7:0]}, r);
    else if (!a[0]) cycle(io ? IOW : MEMW, a, 1'b0, d, r);
    else begin cycle(io ? IOW : MEMW, a, 1'b0, {d[7:0], d[15:8]}, r); cycle(io ? IOW : MEMW, a + 20'd1, 1'b1, {d[7:0], d[15:8]}, r); end
  endtask

  // interrupt acknowledge: AD released one clock before, two INTA cycles, /LOCK from T2 of the first to T2 of the second
  task intack(output [7:0] vec);
    reg [15:0] r;
    begin
      idle(1);
      fork
        cycle(INTA, 0, 1'b1, 0, r);
        begin @(fall); @(fall); lock_n = 0; end
      join
      tw1 = tw;
      idle(3);
      fork
        cycle(INTA, 0, 1'b1, 0, r);
        begin @(fall); @(fall); lock_n = 1; end
      join
      vec = r[7:0];
    end
  endtask
endmodule
