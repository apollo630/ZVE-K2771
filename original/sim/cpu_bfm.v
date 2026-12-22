// Bus functional model of the 8086 in maximum mode (pin 33 = GND).
// It has no instruction set of its own: the testbench calls the tasks below (or cosim.v feeds it with
// the bus cycles of an instruction set simulator). Bus timing follows the 8086 data sheet, 5 MHz version.
`timescale 1ns / 100ps
module Q330(inout p02, inout p03, inout p04, inout p05, inout p06, inout p07, inout p08, inout p09, inout p10,
            inout p11, inout p12, inout p13, inout p14, inout p15, inout p16, input p17, input p18, input p19,
            input p21, input p22, input p23, output p24, output p25, output p26, output p27, output p28,
            output p29, inout p30, inout p31, output p32, input p33, output p34, output p35, output p36,
            output p37, output p38, inout p39);
  localparam INTA = 3'd0, IOR = 3'd1, IOW = 3'd2, HALT = 3'd3, FETCH = 3'd4, MEMR = 3'd5, MEMW = 3'd6, PASSIVE = 3'd7;
  // The real 8086 is said to give S7 on pin 34 in T2..T4, the data sheet does not define its value.
  // The board uses pin 34 without a latch, so it relies on S7 = /BHE. S7_IS_BHE = 0 shows what happens otherwise.
  parameter S7_IS_BHE = 1;
  wire clk = p19, reset = p21, ready = p22;
  wire [15:0] ad = {p39, p02, p03, p04, p05, p06, p07, p08, p09, p10, p11, p12, p13, p14, p15, p16};
  reg [15:0] dout; reg doe; reg [3:0] hi; reg [2:0] s; reg bhe_n, lock_n;
  integer tw;                 // wait states of the last cycle
  integer cycles;             // number of cycles run
  reg nmi_seen; reg [15:0] last;
  time t_valid, t_setup, min_setup;  // set-up time of read data before the sampling edge
  initial begin
    doe = 0; dout = 0; hi = 0; s = PASSIVE; bhe_n = 1; lock_n = 1; tw = 0; cycles = 0; nmi_seen = 0; min_setup = 1000000;
    #1 if (p33 !== 1'b0) $display("8086: pin 33 must be Low (maximum mode)");
  end
  assign {p39, p02, p03, p04, p05, p06, p07, p08, p09, p10, p11, p12, p13, p14, p15, p16} = doe ? dout : 16'bz;
  assign {p35, p36, p37, p38} = reset ? 4'bz : hi;
  assign (strong0, pull1) {p28, p27, p26} = s;
  // a floating AD bus keeps its last level for a while (line capacitance)
  reg [15:0] keep; initial keep = 0;
  always @(ad) if (!doe) #1 keep = ad; else keep = dout;
  buf (weak0, weak1) (p16, keep[0]); buf (weak0, weak1) (p15, keep[1]); buf (weak0, weak1) (p14, keep[2]);
  buf (weak0, weak1) (p13, keep[3]); buf (weak0, weak1) (p12, keep[4]); buf (weak0, weak1) (p11, keep[5]);
  buf (weak0, weak1) (p10, keep[6]); buf (weak0, weak1) (p09, keep[7]); buf (weak0, weak1) (p08, keep[8]);
  buf (weak0, weak1) (p07, keep[9]); buf (weak0, weak1) (p06, keep[10]); buf (weak0, weak1) (p05, keep[11]);
  buf (weak0, weak1) (p04, keep[12]); buf (weak0, weak1) (p03, keep[13]); buf (weak0, weak1) (p02, keep[14]);
  buf (weak0, weak1) (p39, keep[15]);
  assign p34 = reset ? 1'bz : bhe_n;
  assign p29 = reset ? 1'bz : lock_n;
  assign p32 = 1'b1;
  assign {p24, p25} = 2'b00;
  pullup(p30); pullup(p31);
  always @(posedge p17) nmi_seen = 1;
  always @(ad) t_valid = $time;

  task wait_idle(input integer n); repeat (n) @(negedge clk); endtask

  // one bus cycle; called directly after the CLK falling edge that starts T4 or an idle state
  task cycle(input [2:0] st, input [19:0] a, input b_n, input [15:0] wd, output [15:0] rd);
    begin
      cycles = cycles + 1; tw = 0;
      @(posedge clk); #20 doe = 0; #20 s = st;               // status becomes active in T4/Ti
      @(negedge clk); #60;                                    // T1
      if (st != INTA) begin dout = a[15:0]; doe = 1; hi = a[19:16]; bhe_n = b_n; end
      @(negedge clk);                                        // T2
      if (st == IOW || st == MEMW) begin #15 dout = ~wd; #50 dout = wd; end
      else begin #40 doe = 0; #25; end
      hi = 4'b0010; bhe_n = S7_IS_BHE ? b_n : 1'b1;
      @(negedge clk);                                        // T3
      begin : t3
        forever begin
          #80; if (ready === 1'b1) s = PASSIVE;
          @(posedge clk);
          if (ready === 1'b1) begin #10 s = PASSIVE; disable t3; end
          if (ready === 1'bx) $display("%t 8086: READY undefined", $time);
          @(negedge clk); tw = tw + 1;
        end
      end
      @(negedge clk);                                        // T4: data sampled here
      rd = ad; last = ad; t_setup = $time - t_valid;
      if ((st == IOR || st == MEMR || st == FETCH) && t_setup < min_setup) min_setup = t_setup;
    end
  endtask

  // HALT: passive bus, only the status code appears for two clocks
  task halt; begin @(posedge clk); #20 doe = 0; #20 s = HALT; @(negedge clk); @(negedge clk); #40 s = PASSIVE; @(negedge clk); end endtask

  // idle states after a cycle; also removes the write data from the bus
  task idle(input integer n);
    if (n > 0) begin @(posedge clk); #20 doe = 0; repeat (n) @(negedge clk); end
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
  // interrupt acknowledge: two INTA cycles, /LOCK active from T2 of the first to T2 of the second
  integer tw1;
  task intack(output [7:0] vec);
    reg [15:0] r;
    begin
      fork
        cycle(INTA, 0, 1'b1, 0, r);
        begin @(negedge clk); @(negedge clk); #40 lock_n = 0; end
      join
      tw1 = tw;
      idle(3);
      fork
        cycle(INTA, 0, 1'b1, 0, r);
        begin @(negedge clk); @(negedge clk); #40 lock_n = 1; end
      join
      vec = r[7:0];
    end
  endtask
endmodule
