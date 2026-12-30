// Behavioural models of the Intel-type LSI parts for the K2771 board simulation.
// (`TTL is defined in models_ttl.v, an open input reads as High.)
// Only the modes that the board and its firmware use are modelled; unsupported modes print a warning.
`timescale 1ns / 100ps

// ---------------------------------------------------------------- 8282 latch
module U282(input p01, input p02, input p03, input p04, input p05, input p06, input p07, input p08,
            input p09, input p11, output p12, output p13, output p14, output p15, output p16, output p17, output p18, output p19);
  reg [7:0] q;
  wire [7:0] d = {`TTL(p08), `TTL(p07), `TTL(p06), `TTL(p05), `TTL(p04), `TTL(p03), `TTL(p02), `TTL(p01)};
  always @(p11 or d) if (p11) q = d;
  assign #(20) {p12, p13, p14, p15, p16, p17, p18, p19} = p09 ? 8'bz : q;
endmodule

// ---------------------------------------------------------------- 8286 / 8287 transceivers (T=1: A->B), open inputs read as High
`define XCVR(NAME, INV) \
module NAME(inout p01, inout p02, inout p03, inout p04, inout p05, inout p06, inout p07, inout p08, \
            input p09, input p11, inout p12, inout p13, inout p14, inout p15, inout p16, inout p17, inout p18, inout p19); \
  wire [7:0] a = {`TTL(p08), `TTL(p07), `TTL(p06), `TTL(p05), `TTL(p04), `TTL(p03), `TTL(p02), `TTL(p01)}; \
  wire [7:0] b = {`TTL(p12), `TTL(p13), `TTL(p14), `TTL(p15), `TTL(p16), `TTL(p17), `TTL(p18), `TTL(p19)}; \
  assign #(20) {p12, p13, p14, p15, p16, p17, p18, p19} = (!p09 && p11) ? INV a : 8'bz; \
  assign #(20) {p08, p07, p06, p05, p04, p03, p02, p01} = (!p09 && !p11) ? INV b : 8'bz; \
endmodule
`XCVR(U286, )
`XCVR(U287, ~)

// ---------------------------------------------------------------- 8226 inverting bus driver
module U226(input p01, output p02, inout p03, input p04, output p05, inout p06, input p07,
            input p09, inout p10, output p11, input p12, inout p13, output p14, input p15);
  assign #(20) {p13, p10, p06, p03} = (!p01 && !p15) ? ~{p12, p09, p07, p04} : 4'bz;
  assign #(20) {p14, p11, p05, p02} = (!p01 && p15) ? ~{p13, p10, p06, p03} : 4'bz;
endmodule

// ---------------------------------------------------------------- 8284 clock generator
module U284(input p01, output p02, input p03, input p04, output p05, input p06, input p07, output p08,
            output p10, input p11, output p12, input p13, input p14, input p15, input p16, input p17);
  parameter HALF = 33.908;  // half crystal period in ns
  real half = HALF;         // cosim.v changes it for the "wrong crystal" scenario
  reg osc, pclk, ready, reset;
  reg [1:0] div;
  initial begin osc = 0; div = 0; pclk = 0; ready = 0; reset = 1; end
  always #(half) osc = ~osc;
  wire src = p13 ? p14 : osc;               // F/C: 1 = EFI
  always @(posedge src) if (p01 === 1'b1) div <= 0; else div <= (div == 2) ? 0 : div + 1;
  wire clk = (div == 2);                    // 1/3 High, 2/3 Low
  always @(posedge clk) pclk <= ~pclk;
  wire rdy = (p04 & ~p03) | (p06 & ~p07);
  always @(negedge clk) begin ready <= rdy; reset <= ~p11; end   // /ASYNC open: one sync stage
  assign #(8) p12 = osc;
  assign #(10) p08 = clk;
  assign #(20) p02 = pclk;
  assign #(18) p05 = ready;
  assign #(30) p10 = reset;
endmodule

// ---------------------------------------------------------------- 8288 bus controller (system bus mode, IOB = 0)
module U288(input p01, input p02, input p03, output p04, output p05, input p06, output p07, output p08, output p09,
            output p11, output p12, output p13, output p14, input p15, output p16, output p17, input p18, input p19);
  wire clk = p02, aen_n = p06, cen = p15;
  wire [2:0] s = {p18, p03, p19};
  reg [2:0] st;             // latched status of the running cycle
  reg [2:0] t;              // 0 idle, 1..4 T state (3 = T3/Tw)
  reg clk2;                 // second half (CLK High) of the current T state seen
  initial begin t = 0; st = 7; clk2 = 0; end
  wire act = (s != 3'b111);               // HALT (011) gives ALE only
  // The status may come after CLK has fallen, it only has to be valid 35 ns before CLK rises in T1 (data sheet: TSVCH).
  // So T1 starts with the Low phase in which the status is active, and is taken over with the rising edge.
  wire t1 = (t == 0) && act && !clk && !clk2;
  always @(negedge clk) begin
    clk2 <= 0;
    case (t)
      1: t <= 2;
      2: t <= 3;
      3: if (s == 3'b111) t <= 4;
      4: t <= 0;
    endcase
  end
  always @(posedge clk) begin clk2 <= 1; if (t == 0 && act) begin t <= 1; st <= s; end end
  wire rd = (st == 3'b000) || (st == 3'b001) || (st == 3'b100) || (st == 3'b101);
  wire wr = (st == 3'b010) || (st == 3'b110);
  wire inta = (st == 3'b000);
  // latched parts of the control signals
  assign #(15) p05 = t1;                                                  // ALE
  assign #(15) p17 = (t1 && s == 3'b000) || (inta && t == 1);              // MCE
  reg dtr; initial dtr = 1;
  wire rd1 = (t == 0) && ((s == 3'b000) || (s == 3'b001) || (s == 3'b100) || (s == 3'b101));
  always @(posedge clk) if (rd1) dtr <= 0; else if (t == 4 || t == 0) dtr <= 1;
  assign #(25) p04 = dtr;                                                 // DT/R
  // CEN and AEN enable DEN, too (data sheet: TCEVNV, TAEVNV): no data on the bus before the arbiter owns it
  wire den = cen && !aen_n && ((wr && ((t == 1 && clk2) || t == 2 || t == 3 || (t == 4 && !clk2))) ||
                     (rd && ((t == 2 && clk2) || t == 3)));
  assign #(20) p16 = den;                                                 // DEN
  wire early = (t == 2) || (t == 3), late = (t == 3);
  wire oe = !aen_n;
  // AEN must be active for about 115 ns before commands start
  reg en; initial en = 0;
  always @(aen_n) if (aen_n) en = 0; else begin : dly
    #115 if (!aen_n) en = 1;
  end
  wire g = cen & en;
  assign #(20) p07 = oe ? ~(g & early & ((st == 3'b100) || (st == 3'b101))) : 1'bz;  // /MRDC
  assign #(20) p09 = oe ? ~(g & late & (st == 3'b110)) : 1'bz;                       // /MWTC
  assign #(20) p08 = oe ? ~(g & early & (st == 3'b110)) : 1'bz;                      // /AMWC
  assign #(20) p13 = oe ? ~(g & early & (st == 3'b001)) : 1'bz;                      // /IORC
  assign #(20) p11 = oe ? ~(g & late & (st == 3'b010)) : 1'bz;                       // /IOWC
  assign #(20) p12 = oe ? ~(g & early & (st == 3'b010)) : 1'bz;                      // /AIOWC
  assign #(20) p14 = oe ? ~(g & early & inta) : 1'bz;                                // /INTA
endmodule

// ---------------------------------------------------------------- 8289 bus arbiter
// Strapping of this board: RESB = 1 and /IOB = 1 (single bus or resident bus mode, selected by SYSB/RESB).
module U289(input p01, input p02, input p03, input p04, input p05, input p06, output p07, output p08, input p09,
            inout p11, inout p12, output p13, input p14, input p15, input p16, input p17, input p18, input p19);
  wire [2:0] s = {p01, p19, p18};
  wire clk = p17, bclk_n = p05, init_n = p06, lock_n = p16;
  wire act = (s != 3'b111) && (s != 3'b011);
  reg [1:0] t; reg want, cyc, own, breq, busy_own;
  initial begin t = 0; want = 0; cyc = 0; own = 0; breq = 0; end
  initial #1000 if (p04 !== 1'b1 || p02 !== 1'b1) $display("U289: mode not modelled (RESB=%b IOB_N=%b)", p04, p02);
  // SYSB/RESB may glitch until T2, so it is evaluated in the CLK High phase of T2
  // The status only has to be valid 65 ns before CLK rises in T1 (data sheet: TSVCH), so T states are counted with that edge.
  reg pas; initial pas = 1;                            // status was passive at the last falling edge
  always @(negedge clk) pas <= !act;
  always @(posedge clk or negedge init_n)
    if (!init_n) begin t <= 0; want <= 0; cyc <= 0; end
    else begin
      t <= !act ? 0 : (t == 3) ? 3 : t + 1;
      if (t == 1 && act) begin want <= (p03 === 1'b1); cyc <= (p03 === 1'b1); end
      else if (!act) begin cyc <= 0; if (pas) want <= 0; end
    end
  wire others = (p12 === 1'b0) || (p09 !== 1'b0);     // somebody else asks for the bus
  always @(negedge bclk_n or negedge init_n)
    if (!init_n) begin breq <= 0; own <= 0; end
    else begin
      breq <= want | (own & ~others);
      if (!own) begin if (breq && want && p09 === 1'b0 && p11 !== 1'b0) own <= 1; end
      else if (!cyc && !want && lock_n && others && p14) own <= 0;
    end
  assign #(20) p07 = ~breq;
  assign #(20) p08 = ~(p09 === 1'b0 && !breq && !own);
  assign (strong0, highz1) #(20) p11 = ~own;
  assign (strong0, highz1) #(20) p12 = ~(want & ~own);
  assign #(25) p13 = ~own;
endmodule

// ---------------------------------------------------------------- 2764 EPROM
module Q212(input p01, input p02, input p03, input p04, input p05, input p06, input p07, input p08, input p09, input p10,
            output p11, output p12, output p13, output p15, output p16, output p17, output p18, output p19,
            input p20, input p21, input p22, input p23, input p24, input p25, input p26, input p27);
  parameter IMAGE = "";
  parameter TACC = 390;                    // slowest EPROM allowed by the manual (3.11.2)
  reg [7:0] mem[0:8191];
  integer f, n;
  initial if (IMAGE != "") begin
    f = $fopen(IMAGE, "rb");
    if (f == 0) $display("EPROM image %s not found", IMAGE);
    else begin n = $fread(mem, f); $fclose(f); end
  end
  wire [12:0] a = {p02, p23, p21, p24, p25, p03, p04, p05, p06, p07, p08, p09, p10};
  wire [7:0] q; assign #(TACC) q = (^a === 1'bx) ? 8'hxx : mem[a];
  assign #(60) {p19, p18, p17, p16, p15, p13, p12, p11} = (!p20 && !p22 && p27) ? q : 8'bz;
endmodule

// ---------------------------------------------------------------- 8253 timer (modes 0, 2, 3; binary)
module pit_counter(input clk, input gate, output out, input wr, input [7:0] d, input setmode, input [7:0] mode, output reg [7:0] rdata, input rd_done);
  reg [15:0] cr, ce, ol; reg [2:0] m; reg [1:0] rw; reg hi, loaded, o, pend, latched, rhi;
  initial begin o = 1; loaded = 0; pend = 0; hi = 0; m = 0; rw = 3; latched = 0; rhi = 0; cr = 0; ce = 0; end
  always @(posedge setmode)
    if (mode[5:4] == 0) begin if (!latched) begin ol = ce; latched = 1; end end
    else begin
      rw = mode[5:4]; m = (mode[3:1] > 5) ? mode[3:1] - 4 : mode[3:1]; hi = 0; rhi = 0; loaded = 0; pend = 0; latched = 0; o = (m != 0);
      if (m != 0 && m != 2 && m != 3) $display("8253: mode %0d not modelled", m);
      if (mode[0]) $display("8253: BCD not modelled");
    end
  always @(posedge wr) begin
    if (rw == 1) begin cr = {8'h0, d}; pend = 1; end
    else if (rw == 2) begin cr = {d, 8'h0}; pend = 1; end
    else if (!hi) begin cr[7:0] = d; hi = 1; if (m == 0) o = 0; end
    else begin cr[15:8] = d; hi = 0; pend = 1; end
  end
  always @(negedge clk) begin
    if (pend && (m == 0 || !loaded)) begin ce = cr; loaded = 1; pend = 0; if (m == 0) o = 0; if (m == 3) ce = {cr[15:1], 1'b0}; end
    else if (loaded && gate !== 1'b0) case (m)
      0: begin ce = ce - 1; if (ce == 0) o = 1; end
      2: if (ce == 2) begin ce = 1; o = 0; end else if (ce == 1) begin ce = cr; o = 1; pend = 0; end else ce = ce - 1;
      3: begin
        ce = ce - 2;
        if (ce == 0) begin o = ~o; pend = 0; ce = {cr[15:1], 1'b0}; if (cr[0] && o) ce = ce + 2; end
      end
      default: ;
    endcase
    if (gate === 1'b0 && (m == 2 || m == 3)) o = 1;
  end
  wire [15:0] v = latched ? ol : ce;
  always @(*) rdata = (rw == 1) ? v[7:0] : (rw == 2) ? v[15:8] : rhi ? v[15:8] : v[7:0];
  always @(posedge rd_done) begin
    if (rw == 3) begin if (rhi) latched = 0; rhi = ~rhi; end else latched = 0;
  end
  assign #(100) out = o;
endmodule
module Q335(inout p01, inout p02, inout p03, inout p04, inout p05, inout p06, inout p07, inout p08,
            input p09, output p10, input p11, output p13, input p14, input p15, input p16, output p17, input p18,
            input p19, input p20, input p21, input p22, input p23);
  wire [7:0] d = {p01, p02, p03, p04, p05, p06, p07, p08};
  wire [1:0] a = {p20, p19};
  wire wr = !p21 && !p23, rd = !p21 && !p22;
  reg [2:0] w, sm, rdn; reg [7:0] din; reg [1:0] al;
  initial begin w = 0; sm = 0; rdn = 0; end
  always @(posedge wr) al = a;
  always @(negedge p23) al = a;
  reg [7:0] dl; always @(*) if (wr) dl = d;
  always @(negedge wr) begin
    din = dl;
    if (al == 3) begin if (din[7:6] != 3) begin sm[din[7:6]] = 1; #1 sm = 0; end end
    else begin w[al] = 1; #1 w = 0; end
  end
  reg [1:0] ar; always @(*) if (rd) ar = a;
  always @(negedge rd) if (ar != 3) begin rdn[ar] = 1; #1 rdn = 0; end
  wire [7:0] r0, r1, r2;
  pit_counter c0(.clk(p09), .gate(p11), .out(p10), .wr(w[0]), .d(din), .setmode(sm[0]), .mode(din), .rdata(r0), .rd_done(rdn[0]));
  pit_counter c1(.clk(p15), .gate(p14), .out(p13), .wr(w[1]), .d(din), .setmode(sm[1]), .mode(din), .rdata(r1), .rd_done(rdn[1]));
  pit_counter c2(.clk(p18), .gate(p16), .out(p17), .wr(w[2]), .d(din), .setmode(sm[2]), .mode(din), .rdata(r2), .rd_done(rdn[2]));
  assign #(100) {p01, p02, p03, p04, p05, p06, p07, p08} = rd ? (a == 0 ? r0 : a == 1 ? r1 : a == 2 ? r2 : 8'hff) : 8'bz;
endmodule

// ---------------------------------------------------------------- 8251A USART (asynchronous mode)
module Q334(inout p01, inout p02, input p03, inout p05, inout p06, inout p07, inout p08, input p09, input p10, input p11,
            input p12, input p13, output p14, output p15, output p16, input p17, output p18, output p19, input p20, input p21,
            input p22, output p23, output p24, input p25, inout p27, inout p28);
  wire [7:0] d = {p08, p07, p06, p05, p02, p01, p28, p27};
  wire wr = !p11 && !p10, rd = !p11 && !p13;
  reg [7:0] mode, cmd, thr, rbr, dl; reg cl, need_mode, thr_full, rx_rdy, pe, oe, fe, brk, txd, tx_busy;
  integer factor;
  initial begin need_mode = 1; cmd = 0; mode = 0; rbr = 0; thr_full = 0; rx_rdy = 0; pe = 0; oe = 0; fe = 0; brk = 0; txd = 1; tx_busy = 0; factor = 16; end
  always @(*) if (wr) begin dl = d; cl = p12; end
  always @(posedge p21) begin need_mode = 1; cmd = 0; thr_full = 0; rx_rdy = 0; pe = 0; oe = 0; fe = 0; brk = 0; -> clear; end
  event clear;                                              // a reset also ends a character on its way
  always @(clear) begin disable frame; disable shift; txd = 1; tx_busy = 0; end
  always @(negedge wr) if (!p21) begin
    if (cl) begin
      if (need_mode) begin
        mode = dl; need_mode = 0; factor = (dl[1:0] == 1) ? 1 : (dl[1:0] == 2) ? 16 : 64;
        if (dl[1:0] == 0) $display("8251: synchronous mode not modelled");
      end else begin
        cmd = dl;
        if (dl[4]) begin pe = 0; oe = 0; fe = 0; end
        if (dl[6]) begin need_mode = 1; cmd = 0; thr_full = 0; rx_rdy = 0; brk = 0; -> clear; end
      end
    end else begin thr = dl; thr_full = 1; end
  end
  reg ra; always @(*) if (rd) ra = p12;
  always @(negedge rd) if (!ra) rx_rdy = 0;
  wire [3:0] bits = 5 + mode[3:2];
  wire par_en = mode[4], par_even = mode[5];
  // transmitter: shifts with /TXC falling edges
  reg [7:0] sh; integer i, k; reg p;
  always @(negedge p09) if (!tx_busy && thr_full && cmd[0] && !p17 && !need_mode) begin : shift
    sh = thr; thr_full = 0; tx_busy = 1; p = ~par_even;
    txd = 0; repeat (factor) @(negedge p09);
    for (i = 0; i < bits; i = i + 1) begin txd = sh[i]; p = p ^ sh[i]; repeat (factor) @(negedge p09); end
    if (par_en) begin txd = p; repeat (factor) @(negedge p09); end
    txd = 1; repeat (mode[7] ? 2 * factor - 1 : factor - 1) @(negedge p09);
    tx_busy = 0;
  end
  // receiver: samples with /RXC rising edges
  reg [7:0] rs; reg rp; integer brkcnt; initial brkcnt = 0;
  always @(posedge p25) begin : rx
    if (p03 === 1'b0) begin if (brkcnt < 2 * factor * (bits + 3)) brkcnt = brkcnt + 1; end else begin brkcnt = 0; brk = 0; end
    if (brkcnt >= 2 * factor * (bits + 2 + par_en)) brk = 1;
  end
  always @(negedge p03) if (cmd[2] && !need_mode) begin : frame
    repeat (factor / 2) @(posedge p25);
    if (p03 === 1'b0) begin
      rs = 0; rp = ~par_even;
      for (k = 0; k < bits; k = k + 1) begin repeat (factor) @(posedge p25); rs[k] = p03; rp = rp ^ p03; end
      if (par_en) begin repeat (factor) @(posedge p25); if (p03 !== rp) pe = 1; end
      repeat (factor) @(posedge p25);
      if (p03 !== 1'b1) fe = 1;
      if (rx_rdy) oe = 1;
      rbr = rs; rx_rdy = 1;
    end
  end
  wire txe = !thr_full && !tx_busy;
  wire [7:0] status = {~p22, brk, fe, oe, pe, txe, rx_rdy, ~thr_full};
  assign #(150) {p08, p07, p06, p05, p02, p01, p28, p27} = rd ? (p12 ? {(p22 === 1'bz) ? 1'b0 : status[7], status[6:0]} : rbr) : 8'bz;
  assign #(50) p19 = cmd[3] ? 1'b0 : txd;
  reg rxr, txr; initial begin rxr = 0; txr = 0; end         // status outputs change with CLK
  always @(posedge p20) begin rxr <= rx_rdy & cmd[2]; txr <= ~thr_full & cmd[0] & ~p17; end
  assign #(50) p14 = rxr;
  assign #(50) p15 = txr;
  assign #(50) p18 = txe;
  assign #(50) p16 = brk;
  assign #(50) p24 = ~cmd[1];
  assign #(50) p23 = ~cmd[5];
endmodule

// ---------------------------------------------------------------- 8255A PPI (mode 0; group B also strobed output, mode 1)
module Q337(inout p01, inout p02, inout p03, inout p04, input p05, input p06, input p08, input p09,
            inout p10, inout p11, inout p12, inout p13, inout p14, inout p15, inout p16, inout p17,
            inout p18, inout p19, inout p20, inout p21, inout p22, inout p23, inout p24, inout p25,
            inout p27, inout p28, inout p29, inout p30, inout p31, inout p32, inout p33, inout p34,
            input p35, input p36, inout p37, inout p38, inout p39, inout p40);
  wire [7:0] d = {p27, p28, p29, p30, p31, p32, p33, p34};
  wire [7:0] pa = {p37, p38, p39, p40, p01, p02, p03, p04};
  wire [7:0] pb = {p25, p24, p23, p22, p21, p20, p19, p18};
  wire [7:0] pc = {p10, p11, p12, p13, p17, p16, p15, p14};
  wire [1:0] a = {p08, p09};
  wire wr = !p06 && !p36, rd = !p06 && !p05;
  reg [7:0] oa, ob, oc, dl; reg [6:0] ctl; reg [1:0] al; reg inte, obf_n, intr;
  initial begin oa = 0; ob = 0; oc = 0; ctl = 7'h1b; inte = 0; obf_n = 1; intr = 0; end
  always @(*) if (wr) begin dl = d; al = a; end
  always @(posedge p35) begin ctl = 7'h1b; oa = 0; ob = 0; oc = 0; inte = 0; obf_n = 1; intr = 0; end
  wire m1 = ctl[2], b_in = ctl[1];
  always @(negedge wr) if (!p35) case (al)
    0: oa = dl;
    1: begin ob = dl; if (m1 && !b_in) begin obf_n = 0; intr = 0; end end
    2: oc = dl;
    3: if (dl[7]) begin
         ctl = dl[6:0]; oa = 0; ob = 0; oc = 0; obf_n = 1; inte = 0; intr = 0;
         if (dl[6:5] != 0) $display("8255: group A mode %b not modelled", dl[6:5]);
         if (dl[2] && dl[1]) $display("8255: group B strobed input not modelled");
       end else begin
         if (m1 && dl[3:1] == 2) begin inte = dl[0]; if (inte && obf_n && pc[2] === 1'b1) intr = 1; if (!inte) intr = 0; end
         else oc[dl[3:1]] = dl[0];
       end
  endcase
  always @(negedge pc[2]) if (m1) obf_n = 1;
  always @(posedge pc[2]) if (m1 && inte && obf_n) intr = 1;
  assign #(100) {p37, p38, p39, p40, p01, p02, p03, p04} = ctl[4] ? 8'bz : oa;
  assign #(100) {p25, p24, p23, p22, p21, p20, p19, p18} = ctl[1] ? 8'bz : ob;
  assign #(100) {p10, p11, p12, p13} = ctl[3] ? 4'bz : oc[7:4];
  assign #(100) p17 = ctl[0] ? 1'bz : oc[3];
  assign #(100) p16 = m1 ? 1'bz : ctl[0] ? 1'bz : oc[2];
  assign #(100) p15 = m1 ? obf_n : ctl[0] ? 1'bz : oc[1];
  assign #(100) p14 = m1 ? intr : ctl[0] ? 1'bz : oc[0];
  // open port inputs read as High (weak pull-up)
  wire [7:0] ia, ib, ic; genvar g;
  generate for (g = 0; g < 8; g = g + 1) begin : inp
    assign ia[g] = (pa[g] === 1'bz) ? 1'b1 : pa[g];
    assign ib[g] = (pb[g] === 1'bz) ? 1'b1 : pb[g];
    assign ic[g] = (g == 2 && m1) ? inte : (pc[g] === 1'bz) ? 1'b1 : pc[g];      // mode 1: bit 2 shows INTE B, not the pin
  end endgenerate
  assign #(150) {p27, p28, p29, p30, p31, p32, p33, p34} = rd ? (a == 0 ? ia : a == 1 ? ib : a == 2 ? ic : 8'hff) : 8'bz;
endmodule

// ---------------------------------------------------------------- 8259A interrupt controller (8086 mode, master)
module Q340(input p01, input p02, input p03, inout p04, inout p05, inout p06, inout p07, inout p08, inout p09, inout p10, inout p11,
            inout p12, inout p13, inout p15, inout p16, output p17, input p18, input p19, input p20, input p21, input p22,
            input p23, input p24, input p25, input p26, input p27);
  wire [7:0] d = {p04, p05, p06, p07, p08, p09, p10, p11};
  wire [7:0] ir = {p25, p24, p23, p22, p21, p20, p19, p18};
  wire wr = !p01 && !p02, rd = !p01 && !p03;
  reg [7:0] irr, isr, imr, icw1, icw2, icw3, icw4, dl; reg al, ready, ris, second; reg [2:0] step, lvl; reg spurious;
  initial begin irr = 0; isr = 0; imr = 0; icw1 = 0; icw2 = 0; icw3 = 0; icw4 = 0; ready = 0; ris = 0; second = 0; step = 0; lvl = 0; spurious = 0; end
  always @(*) if (wr) begin dl = d; al = p27; end
  integer j;
  function [3:0] top(input [7:0] v); integer q; begin top = 8; for (q = 7; q >= 0; q = q - 1) if (v[q]) top = q; end endfunction
  always @(negedge wr)
    if (!al && dl[4]) begin icw1 = dl; step = 2; imr = 0; isr = 0; irr = 0; icw4 = 0; ris = 0; ready = 0; second = 0; end
    else if (al && step == 2) begin icw2 = dl; step = icw1[1] ? (icw1[0] ? 4 : 0) : 3; if (step == 0) ready = 1; end
    else if (al && step == 3) begin icw3 = dl; step = icw1[0] ? 4 : 0; if (step == 0) ready = 1; end
    else if (al && step == 4) begin icw4 = dl; step = 0; ready = 1; if (!dl[0]) $display("8259: 8080 mode not modelled"); end
    else if (al) imr = dl;
    else if (dl[4:3] == 0) case (dl[7:5])
      3'b001: if (top(isr) < 8) isr[top(isr)] = 0;
      3'b011: isr[dl[2:0]] = 0;
      default: if (dl[5]) $display("8259: rotating EOI not modelled (%h)", dl);
    endcase
    else if (dl[4:3] == 1) begin if (dl[1]) ris = dl[0]; end
  generate genvar g; for (g = 0; g < 8; g = g + 1) begin : irq
    always @(posedge ir[g]) if (ready && !icw1[3]) irr[g] = 1;
    always @(negedge ir[g]) if (!second) irr[g] = 0;
  end endgenerate
  always @(*) if (icw1[3] && ready && !second) irr = ir;
  wire [7:0] req = irr & ~imr;
  wire pend = ready && (top(req) < top(isr));
  always @(negedge p26) if (ready) begin
    if (!second) begin
      spurious = !(top(req) < top(isr)); lvl = spurious ? 7 : top(req);
      if (!spurious) isr[lvl] = 1;
      second = 1;
    end else second = 0;
  end
  always @(posedge p26) if (ready) begin
    if (second) begin if (!icw1[3]) irr[lvl] = 0; end
    else if (icw4[1] && !spurious) isr[lvl] = 0;
  end
  wire slave_lvl = !icw1[1] && icw3[lvl];
  wire vec = ready && !p26 && !second && !slave_lvl;
  wire drv = rd || vec;
  assign #(120) {p04, p05, p06, p07, p08, p09, p10, p11} = rd ? (p27 ? imr : ris ? isr : irr) : vec ? {icw2[7:3], lvl} : 8'bz;
  assign #(60) p16 = (ready && icw4[3]) ? ~drv : 1'bz;                           // buffered mode: /EN
  assign #(60) {p15, p13, p12} = (ready && !icw1[1]) ? ((!p26 || second) && slave_lvl ? lvl : 3'b000) : 3'bzzz;
  assign #(150) p17 = pend && !(second);
endmodule
