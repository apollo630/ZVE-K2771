// Behavioural TTL models for the K2771 board simulation.
// Module names are the Robotron type codes used in the netlists, port pNN = package pin NN.
// Delays are typical data sheet values. An open TTL input reads as High.
`timescale 1ns / 100ps
`define TTL(x) (((x) === 1'bz) ? 1'b1 : (x))

// ---------------------------------------------------------------- quad 2-input gates (7400 pinout)
`define QUAD(NAME, D, OP, INV) \
module NAME(input p01, input p02, output p03, input p04, input p05, output p06, \
            output p08, input p09, input p10, output p11, input p12, input p13); \
  assign #(D) p03 = INV(`TTL(p01) OP `TTL(p02)); \
  assign #(D) p06 = INV(`TTL(p04) OP `TTL(p05)); \
  assign #(D) p08 = INV(`TTL(p09) OP `TTL(p10)); \
  assign #(D) p11 = INV(`TTL(p12) OP `TTL(p13)); \
endmodule
`QUAD(T500, 10, &, ~)
`QUAD(T508, 10, &, )
`QUAD(T308, 5, &, )

// 7438: open collector
module T138(input p01, input p02, output p03, input p04, input p05, output p06,
            output p08, input p09, input p10, output p11, input p12, input p13);
  assign (strong0, highz1) #(14) p03 = ~(`TTL(p01) & `TTL(p02));
  assign (strong0, highz1) #(14) p06 = ~(`TTL(p04) & `TTL(p05));
  assign (strong0, highz1) #(14) p08 = ~(`TTL(p09) & `TTL(p10));
  assign (strong0, highz1) #(14) p11 = ~(`TTL(p12) & `TTL(p13));
endmodule

// quad NOR (7402 pinout)
`define QNOR(NAME, D) \
module NAME(output p01, input p02, input p03, output p04, input p05, input p06, \
            input p08, input p09, output p10, input p11, input p12, output p13); \
  assign #(D) p01 = ~(`TTL(p02) | `TTL(p03)); \
  assign #(D) p04 = ~(`TTL(p05) | `TTL(p06)); \
  assign #(D) p10 = ~(`TTL(p08) | `TTL(p09)); \
  assign #(D) p13 = ~(`TTL(p11) | `TTL(p12)); \
endmodule
`QNOR(T502, 10)
`QNOR(T302, 4)

// hex inverter
`define HEXINV(NAME, D) \
module NAME(input p01, output p02, input p03, output p04, input p05, output p06, \
            output p08, input p09, output p10, input p11, output p12, input p13); \
  assign #(D) p02 = ~`TTL(p01); \
  assign #(D) p04 = ~`TTL(p03); \
  assign #(D) p06 = ~`TTL(p05); \
  assign #(D) p08 = ~`TTL(p09); \
  assign #(D) p10 = ~`TTL(p11); \
  assign #(D) p12 = ~`TTL(p13); \
endmodule
`HEXINV(T504, 10)
`HEXINV(T304, 3)

module T510(input p01, input p02, input p03, input p04, input p05, output p06,
            output p08, input p09, input p10, input p11, output p12, input p13);
  assign #(10) p12 = ~(`TTL(p01) & `TTL(p02) & `TTL(p13));
  assign #(10) p06 = ~(`TTL(p03) & `TTL(p04) & `TTL(p05));
  assign #(10) p08 = ~(`TTL(p09) & `TTL(p10) & `TTL(p11));
endmodule

`define NAND4(NAME, D) \
module NAME(input p01, input p02, input p04, input p05, output p06, \
            output p08, input p09, input p10, input p12, input p13); \
  assign #(D) p06 = ~(`TTL(p01) & `TTL(p02) & `TTL(p04) & `TTL(p05)); \
  assign #(D) p08 = ~(`TTL(p09) & `TTL(p10) & `TTL(p12) & `TTL(p13)); \
endmodule
`NAND4(T520, 10)
`NAND4(N140, 5)

module T330(input p01, input p02, input p03, input p04, input p05, input p06, output p08, input p11, input p12);
  assign #(5) p08 = ~(`TTL(p01) & `TTL(p02) & `TTL(p03) & `TTL(p04) & `TTL(p05) & `TTL(p06) & `TTL(p11) & `TTL(p12));
endmodule

// 74LS51
module T551(input p01, input p02, input p03, input p04, input p05, output p06,
            output p08, input p09, input p10, input p11, input p12, input p13);
  assign #(12) p08 = ~((`TTL(p01) & `TTL(p12) & `TTL(p13)) | (`TTL(p09) & `TTL(p10) & `TTL(p11)));
  assign #(12) p06 = ~((`TTL(p02) & `TTL(p03)) | (`TTL(p04) & `TTL(p05)));
endmodule

// 74LS74
module dff74(input clr_n, input d, input clk, input pre_n, output q, output q_n);
  reg r;
  always @(posedge clk or negedge clr_n or negedge pre_n)
    if (!clr_n) r <= 1'b0; else if (!pre_n) r <= 1'b1; else r <= d;
  assign #(18) q = r;
  assign #(18) q_n = ~r;
endmodule
module T574(input p01, input p02, input p03, input p04, output p05, output p06,
            output p08, output p09, input p10, input p11, input p12, input p13);
  dff74 a(.clr_n(`TTL(p01)), .d(`TTL(p02)), .clk(`TTL(p03)), .pre_n(`TTL(p04)), .q(p05), .q_n(p06));
  dff74 b(.clr_n(`TTL(p13)), .d(`TTL(p12)), .clk(`TTL(p11)), .pre_n(`TTL(p10)), .q(p09), .q_n(p08));
endmodule

// 74125
module M125(input p01, input p02, output p03, input p04, input p05, output p06,
            output p08, input p09, input p10, output p11, input p12, input p13);
  assign #(12) p03 = `TTL(p01) ? 1'bz : `TTL(p02);
  assign #(12) p06 = `TTL(p04) ? 1'bz : `TTL(p05);
  assign #(12) p08 = `TTL(p10) ? 1'bz : `TTL(p09);
  assign #(12) p11 = `TTL(p13) ? 1'bz : `TTL(p12);
endmodule

// 7423: dual 4-input NOR with strobe (expander inputs p01/p15 not used on this board)
module T123(input p01, input p02, input p03, input p04, input p05, input p06, output p07,
            output p09, input p10, input p11, input p12, input p13, input p14, input p15);
  assign #(13) p07 = ~(`TTL(p04) & (`TTL(p02) | `TTL(p03) | `TTL(p05) | `TTL(p06)));
  assign #(13) p09 = ~(`TTL(p12) & (`TTL(p10) | `TTL(p11) | `TTL(p13) | `TTL(p14)));
endmodule

// 74LS123: only section 2 is used. WIDTH = pulse width set by the RC network (retriggerable).
module K123(input p01, input p02, input p03, output p04, output p05, inout p06, inout p07,
            input p09, input p10, input p11, output p12, output p13, inout p14, inout p15);
  parameter WIDTH = 10_000_000;
  reg q;
  realtime t_end;
  initial begin q = 0; t_end = 0; end
  wire clr_n = `TTL(p11);
  wire trig = ~`TTL(p09) & `TTL(p10) & clr_n;
  always @(posedge trig) begin t_end = $realtime + WIDTH; q = 1; end
  always @(negedge clr_n) begin t_end = $realtime; q = 0; end
  always @(posedge q) begin
    while ($realtime < t_end) #(t_end - $realtime);
    q = 0;
  end
  assign #(25) p05 = q;
  assign #(25) p12 = ~q;
endmodule

// 74LS175
module K175(input p01, output p02, output p03, input p04, input p05, output p06, output p07,
            input p09, output p10, output p11, input p12, input p13, output p14, output p15);
  reg [4:1] q;
  wire clr_n = `TTL(p01), clk = `TTL(p09);
  always @(posedge clk or negedge clr_n)
    if (!clr_n) q <= 4'b0; else q <= {`TTL(p13), `TTL(p12), `TTL(p05), `TTL(p04)};
  assign #(18) {p15, p10, p07, p02} = q;
  assign #(18) {p14, p11, p06, p03} = ~q;
endmodule

// 74LS193
module K193(input p01, output p02, output p03, input p04, input p05, output p06, output p07,
            input p09, input p10, input p11, output p12, output p13, input p14, input p15);
  reg [3:0] q;
  wire up = `TTL(p05), down = `TTL(p04), load_n = `TTL(p11), clr = `TTL(p14);
  wire [3:0] d = {`TTL(p09), `TTL(p10), `TTL(p01), `TTL(p15)};
  always @(posedge up or posedge down or negedge load_n or posedge clr)
    if (clr) q <= 0; else if (!load_n) q <= d;
    else if (up && down) begin if (up_edge) q <= q + 1; else q <= q - 1; end
  reg up_edge; initial up_edge = 1;
  always @(negedge up) up_edge = 1;
  always @(negedge down) up_edge = 0;
  assign #(25) {p07, p06, p02, p03} = q;
  assign #(15) p12 = ~(~up & (q == 4'hF));
  assign #(15) p13 = ~(~down & (q == 4'h0));
endmodule

// 74155
module M155(input p01, input p02, input p03, output p04, output p05, output p06, output p07,
            output p09, output p10, output p11, output p12, input p13, input p14, input p15);
  wire [1:0] s = {`TTL(p03), `TTL(p13)};
  wire en1 = `TTL(p01) & ~`TTL(p02), en2 = ~`TTL(p15) & ~`TTL(p14);
  assign #(18) {p04, p05, p06, p07} = ~(en1 ? (4'b0001 << s) : 4'b0000);
  assign #(18) {p12, p11, p10, p09} = ~(en2 ? (4'b0001 << s) : 4'b0000);
endmodule

// 74S571 512x4 PROM, contents from manual appendix 4 (prom_cwcl.hex)
module Y622(input p01, input p02, input p03, input p04, input p05, input p06, input p07,
            output p09, output p10, output p11, output p12, input p13, input p14, input p15);
  reg [3:0] mem[0:511];
  initial $readmemh("prom_cwcl.hex", mem);
  wire [8:0] a = {`TTL(p14), `TTL(p15), `TTL(p01), `TTL(p02), `TTL(p03), `TTL(p04), `TTL(p07), `TTL(p06), `TTL(p05)};
  assign #(45) {p09, p10, p11, p12} = `TTL(p13) ? 4'bzzzz : ((^a === 1'bx) ? 4'bxxxx : mem[a]);
endmodule

// SN75450: only the two TTL gates. The transistors belong to the analogue part (see ifss.cir).
module P450(input p01, input p02, output p03, output p12, input p13);
  assign #(18) p03 = ~(`TTL(p01) & `TTL(p02));
  assign #(18) p12 = ~(`TTL(p01) & `TTL(p13));
endmodule
