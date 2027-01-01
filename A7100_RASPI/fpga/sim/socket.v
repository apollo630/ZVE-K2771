// The card in the CPU socket of the ZVE for the simulation: FPGA (../rtl), level shifters, cable, and the Raspberry Pi with its
// link thread. Takes the place of ../../../original/sim/cpu_bfm.v and has the same tasks, so all tests of the board run with it.
`timescale 1ns / 100ps
`ifndef IN_NS
`define IN_NS 11
`endif
`ifndef OUT_NS
`define OUT_NS 19
`endif
`ifndef STORE_NS
`define STORE_NS 10
`endif
`ifndef LOAD_NS
`define LOAD_NS 150
`endif
module Q330(inout p02, inout p03, inout p04, inout p05, inout p06, inout p07, inout p08, inout p09, inout p10,
            inout p11, inout p12, inout p13, inout p14, inout p15, inout p16, input p17, input p18, input p19,
            input p21, input p22, input p23, output p24, output p25, output p26, output p27, output p28,
            output p29, inout p30, inout p31, output p32, input p33, output p34, output p35, output p36,
            output p37, output p38, inout p39);
  parameter real IN = `IN_NS;            // socket -> FPGA input: series resistor, cable, level shifter
  parameter real OUT = `OUT_NS;          // FPGA clock -> socket: output register, level shifter, resistor, cable
  parameter real SW = 6;                 // enable and direction of a level shifter, without the way through FPGA and cable
  localparam INTA = 3'd0, IOR = 3'd1, IOW = 3'd2, HALT = 3'd3, FETCH = 3'd4, MEMR = 3'd5, MEMW = 3'd6, PASSIVE = 3'd7;
  wire [15:0] ad = {p39, p02, p03, p04, p05, p06, p07, p08, p09, p10, p11, p12, p13, p14, p15, p16};

  // ---- FPGA. Lines of X1 are driven by the module x1_side.
  // may_sleep = 1 (self test only): clock and link stand still while nothing happens, this saves most of the computing time
  reg asleep, may_sleep; initial begin asleep = 0; may_sleep = 0; end
  reg osc; initial begin osc = 0; #3.7 forever begin #5 osc = ~osc; if (asleep) wait (!asleep); end end
  wire [15:0] fad; wire ad_dir, cpu_oe_n; wire [3:0] ah; wire [2:0] s_n; wire fbhe, flock;
  wire zclk, ready, reset, intr, nmi;
  wire [19:0] xb; wire adr_oe_n, dat_oe_n, dat_dir, slow_oe_n, int_clk, xack_oe_n, init_drv;
  wire [11:0] xi;                        // {init, xack, bclk, cbrq, inta, busy, iowc, iorc, mwtc, mrdc, bhen} from x1_side
  wire [15:0] pd; reg prd_n, pwr_n; reg [1:0] pa; wire attn, wake; wire [2:0] dbg; wire ide_led;
  pullup(wake);
  card #(.MS(`ifdef MS_US `MS_US `else 1000 `endif)) fpga(.osc(osc), .ad(fad), .ad_dir(ad_dir), .cpu_oe_n(cpu_oe_n), .ah(ah), .s_n(s_n), .bhe_n(fbhe), .lock_n(flock),
    .zclk(zclk), .ready(ready), .reset(reset), .intr(intr), .nmi(nmi), .xb(xb), .adr_oe_n(adr_oe_n), .dat_oe_n(dat_oe_n), .dat_dir(dat_dir),
    .slow_oe_n(slow_oe_n), .int_clk(int_clk), .bhen_n(xi[0]), .mrdc_n(xi[1]), .mwtc_n(xi[2]), .iorc_n(xi[3]), .iowc_n(xi[4]), .busy_n(xi[5]),
    .inta_n(xi[6]), .cbrq_n(xi[7]), .bclk_n(xi[8]), .xack_n(xi[9]), .init_n(xi[10]), .xack_oe_n(xack_oe_n), .init_drv(init_drv),
    .pd(pd), .prd_n(prd_n), .pwr_n(pwr_n), .pa(pa), .attn(attn), .wake(wake), .dbg(dbg), .ide_led(ide_led));

  // ---- level shifters and cable of the socket
  wire doe_d, soe_d; wire [15:0] dout_d;
  // one assignment per line: in a common one, a change of one line would delay the others again
  assign #(IN) zclk = p19; assign #(IN) ready = p22; assign #(IN) reset = p21; assign #(IN) intr = p18; assign #(IN) nmi = p17;
  assign #(SW + OUT - 9, SW + OUT - 9) doe_d = ad_dir & ~cpu_oe_n;
  assign #(SW + OUT - 9, SW + OUT - 9) soe_d = ~cpu_oe_n;
  reg [15:0] fk; integer b; initial fk = 0;            // a line of the card that nobody drives for a few ns keeps its level
  always @(fad) for (b = 0; b < 16; b = b + 1) if (fad[b] !== 1'bz) fk[b] = fad[b];
  assign #(OUT) dout_d = fk;
  wire [15:0] ad_late; wire fdir; assign #(SW) fdir = ad_dir;
  genvar gi; generate for (gi = 0; gi < 16; gi = gi + 1) begin : lsin
    assign #(IN) ad_late[gi] = ad[gi];
    assign fad[gi] = (ad_dir | fdir) ? 1'bz : ad_late[gi];
  end endgenerate
  assign {p39, p02, p03, p04, p05, p06, p07, p08, p09, p10, p11, p12, p13, p14, p15, p16} = doe_d ? dout_d : 16'bz;
  wire [3:0] hi_d; wire [2:0] s_d; wire bhe_d, lock_d;
  assign #(OUT) hi_d = ah; assign #(OUT) s_d = s_n; assign #(OUT) bhe_d = fbhe; assign #(OUT) lock_d = flock;
  assign {p35, p36, p37, p38} = soe_d ? hi_d : 4'bz;
  assign (strong0, pull1) {p28, p27, p26} = soe_d ? s_d : 3'b111;
  assign p34 = soe_d ? bhe_d : 1'bz;
  reg lock_n; initial lock_n = 1;        // set by a test to hold /LOCK
  assign p29 = soe_d ? (lock_d & lock_n) : 1'bz;
  assign p32 = 1'b1;
  assign {p24, p25} = 2'b00;             // not connected on the card, Low here only to satisfy the netlist
  pullup(p30); pullup(p31);
  wire [2:0] s = {p28, p27, p26};
  // conflict between FPGA and level shifter on the card itself
  integer onboard; initial onboard = 0; time tfx;
  always @(fad) if (^fad === 1'bx && fpga.ad_oe && !ad_dir) onboard = onboard + 1;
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

  // ---- Raspberry Pi: registers of the GPIO block. A store takes STORE_NS, a load LOAD_NS, its value is from 2/3 of this time.
  integer STORE, LOAD; initial begin STORE = `STORE_NS; LOAD = `LOAD_NS; end
  reg pdrive; reg [15:0] pout; integer link_fights; initial begin pdrive = 0; pout = 0; link_fights = 0; prd_n = 1; pwr_n = 1; pa = 0; end
  assign #3 pd = pdrive ? pout : 16'hzzzz;
  always @(posedge osc) if (pdrive && fpga.pd_oe) link_fights = link_fights + 1;
  reg [15:0] ld;
  task store; #(STORE); endtask
  task load(output [15:0] v, output a); begin #(LOAD * 2 / 3) v = pd; a = attn; #(LOAD - LOAD * 2 / 3); end endtask
  // data lines stay outputs while several words are written
  task bus_out; if (!pdrive) begin prd_n = 1; store; store; store; store; pdrive = 1; store; end endtask      // RD# off, three GPFSEL
  task bus_in; if (pdrive) begin store; store; store; pdrive = 0; end endtask
  task pw(input [1:0] a, input [15:0] v);
    begin bus_out; pa = a; pout = v; store; store; pwr_n = 0; while_low; pwr_n = 1; store; store; store; end
  endtask
  task while_low; begin : w integer t; t = 0; while (t < 40) begin store; t = t + STORE; end end endtask
  task pr(input [1:0] a, output [15:0] v, output at);
    begin bus_in; pa = a; prd_n = 0; store; if (LOAD < 75) #(75 - LOAD); load(v, at); end
  endtask
  task pr_end; begin prd_n = 1; store; store; store; end endtask           // ends the read: the queue moves on, the result is taken

  // ---- the link thread: serves the KES first, then the order of the CPU thread, never waits for anything
  reg [7:0] mem [0:1048575]; reg [19:0] ma; integer kes_reads, kes_writes, kes_io, jitter; reg stop_link; reg alive_on;
  reg order, answered; reg [2:0] ok_kind; reg ok_word; reg [19:0] ok_addr; reg [15:0] ok_data; reg [2:0] rc; reg [15:0] rv;
  reg [15:0] status; reg busy, seen_reset, nmi_seen; time t_alive; reg at; reg [15:0] hw, aw, dw; integer retries; reg norepeat;
  reg [15:0] set_q; reg set_go; reg pi_intr, pi_reset;
  initial begin
    ma = 0; kes_reads = 0; kes_writes = 0; kes_io = 0; jitter = 0; stop_link = 0; alive_on = 1; order = 0; answered = 0; busy = 0;
    seen_reset = 0; nmi_seen = 0; t_alive = 0; retries = 0; norepeat = 0; set_go = 0; rc = 0; rv = 0; pi_intr = 0; pi_reset = 1;
  end
  task signon; begin pw(2, 16'h5A37); pw(2, 16'hC8A1); pw(2, 16'h3E96); pw(2, 16'h7100); t_alive = $time; end endtask
  task setting(input [15:0] v); begin while (set_go) #20; set_q = v; set_go = 1; while (set_go) #20; end endtask
  event io_seen; reg io_wr; reg [15:0] io_port, io_val, io_ans; initial io_ans = 16'h0000;
  task serve;                                                     // one entry of the queue, its first word is in hw
    begin
      pr_end;
      case (hw[15:14])
        2'b00: begin ma = ma + 1; mem[ma] = hw[7:0]; kes_writes = kes_writes + 1; end
        2'b01: begin ma = ma + hw[1:0]; pw(1, {mem[ma + 20'd1], mem[ma]}); kes_reads = kes_reads + 1; end
        default: begin
          pr(1, aw, at); pr_end; dw = {8'h00, hw[7:0]};
          if (hw[13] && hw[12]) begin pr(1, dw, at); pr_end; end
          if (hw[14]) begin                                       // port
            kes_io = kes_io + 1; io_wr = hw[13]; io_port = aw; io_val = dw; -> io_seen;
            if (!hw[13]) pw(1, io_ans);
          end else begin
            ma = {hw[11:8], aw};
            if (hw[13]) begin mem[ma] = dw[7:0]; if (hw[12]) mem[ma | 20'd1] = dw[15:8]; kes_writes = kes_writes + 1; end
            else begin pw(1, {mem[ma + 20'd1], mem[ma]}); kes_reads = kes_reads + 1; end
          end
        end
      endcase
    end
  endtask
  initial begin
    #2000 signon; pw(3, 16'h6002);                                // ATTN shows only the queue
    forever begin
      if (may_sleep) begin if (calm < 40) calm = calm + 1; else doze; end
      if (stop_link) begin pdrive = 0; prd_n = 1; pwr_n = 1; wait (!stop_link); signon; pw(3, 16'h6002); end
      if (jitter > 0 && ($urandom % 4000) == 0) #(jitter);
      pr(0, status, at);
      if (status[15:14] !== 2'b10) begin $display("%t link: wrong status %h", $time, status); #1000; end
      pi_intr = status[2]; pi_reset = status[4];
      if (status[0]) begin pr(1, hw, at); serve; pr(1, hw, at); while (at) begin serve; pr(1, hw, at); end end
      else begin
        if (status[3]) begin nmi_seen = 1; pw(3, 16'h0001); end
        if (status[5] && !status[4]) begin seen_reset = 1; pw(3, 16'h0002); end
        if (busy && status[1]) begin
          pr(2, rv, at); pr_end; rc = status[8:6]; busy = 0;
          if (rc == 3'd2 && !norepeat) begin retries = retries + 1; send; end else answered = 1;
        end
        if (order && !busy && !answered && !(status[5] && !status[4])) begin order = 0; send; end
        if (set_go) begin pw(3, set_q); set_go = 0; end
        if (alive_on && $time - t_alive > 20_000) begin pw(2, 16'hA11E); t_alive = $time; end
      end
    end
  end
  // Sleep until something changes. In a long wait for READY the time counters of the FPGA are moved on afterwards.
  integer calm; time t_doze; initial calm = 0;
  wire idle_all = !order && !set_go && !answered && !status[0] && p21 === 1'b0 && !fpga.waiting && !fpga.init_drv
                  && (!busy || (fpga.cpu.st[5] && p22 === 1'b0)) && (busy || fpga.cpu.st[1]);
  always @(order or set_go or answered or p17 or p18 or p21 or p22 or xi[10] or (xi[4:1] != 4'hf) or xi[5]) begin calm = 0; asleep = 0; end
  task doze;
    if (idle_all) begin
      t_doze = $time; asleep = 1; wait (!asleep);
      if (fpga.cpu.st[5]) begin
        fpga.cpu.len = fpga.cpu.len + ($time - t_doze) / 100; fpga.cpu.strobe = (($time - t_doze) / 102400 > 15) ? 5'd16 : fpga.cpu.strobe + ($time - t_doze) / 102400;
      end
    end
  endtask
  task send;
    begin
      busy = 1;
      pw(0, {ok_kind, ok_word, 4'hA, 4'h0, ok_addr[19:16]});
      if (ok_kind != INTA && ok_kind != HALT) pw(0, ok_addr[15:0]);
      if (ok_kind == IOW || ok_kind == MEMW) pw(0, ok_data);
    end
  endtask

  // ---- book-keeping for the tests, and the tasks of the CPU thread
  // direct = 1: the order goes straight into the register of the FPGA. The tests of the board need this, because they look at
  // signals a fixed number of clocks after the start of a cycle; it is also the fastest possible sequence of cycles.
  reg direct; initial direct = $test$plusargs("direct") != 0;
  integer tw, tw1, cycles; reg [15:0] last; time t_valid, t_setup, min_setup, t_fall; reg [2:0] lastcode;
  initial begin
    tw = 0; tw1 = 0; cycles = 0; min_setup = 1000000; lastcode = 0;
    #1 if (p33 !== 1'b0) $display("8086: pin 33 must be Low (maximum mode)");
  end
  event fall; always @(negedge p19) -> fall;
  always @(ad) t_valid = $time;
  always @(negedge p19) begin t_fall = $time; if (^ad !== 1'bx && !doe_d && s !== PASSIVE) t_setup = 0; if (!doe_d) t_su = $time - t_valid; end
  time t_su;
  always @(posedge osc) begin
    if (fpga.cpu.st[2]) tw = 0;
    if (fpga.cpu.st[5] && fpga.cpu.fall && !fpga.cpu.rdy) tw = tw + 1;
    if (fpga.cpu.st[5] && fpga.cpu.fall && fpga.cpu.rdy) begin
      t_setup = t_su; if (!fpga.cpu.wr && !fpga.cpu.inta && t_setup < min_setup) min_setup = t_setup;
      if (fpga.cpu.inta && !fpga.cpu.second) tw1 = tw;
    end
  end
  task wait_idle(input integer n); repeat (n) @(negedge p19); endtask
  task run(input [2:0] k, input w, input [19:0] a, input [15:0] d, output [15:0] q);
    if (direct) begin
      @(negedge osc); fpga.pi.kind = k; fpga.pi.word = w; fpga.pi.addr = a; fpga.pi.wdata = d; fpga.pi.go = 1; cycles = cycles + 1;
      wait (fpga.done); q = fpga.rdata; last = q; lastcode = fpga.code; wait (!fpga.done);
    end else begin
      ok_kind = k; ok_word = w; ok_addr = a; ok_data = d; answered = 0; order = 1; cycles = cycles + 1;
      wait (answered); q = rv; last = rv; lastcode = rc; answered = 0;
    end
  endtask
  task cycle(input [2:0] st, input [19:0] a, input b_n, input [15:0] wd, output [15:0] rd);
    reg [15:0] q;
    if (st == INTA) begin                                         // only the first of the two cycles, for one test of the board
      force fpga.cpu.i1 = 1'b1;
      if (direct) begin @(negedge osc); fpga.pi.kind = INTA; fpga.pi.go = 1; end else begin ok_kind = INTA; order = 1; end
      wait (fpga.cpu.second); release fpga.cpu.i1; rd = 0; wait (fpga.cpu.cf == 0);
    end else if (!b_n && a[0]) begin run(st, 0, a, {8'h00, wd[15:8]}, q); rd = {q[7:0], q[7:0]}; end
    else begin run(st, !b_n, a, wd, q); rd = q; end
  endtask
  task halt; reg [15:0] q; run(HALT, 0, 0, 0, q); endtask
  task idle(input integer n); repeat (n) @(negedge p19); endtask
  task read(input io, input [19:0] a, input word, output [15:0] d);
    reg [15:0] r, r2;
    if (!word || !a[0]) run(io ? IOR : MEMR, word, a, 0, d);
    else begin run(io ? IOR : MEMR, 0, a, 0, r); run(io ? IOR : MEMR, 0, a + 20'd1, 0, r2); d = {r2[7:0], r[7:0]}; end
  endtask
  task write(input io, input [19:0] a, input word, input [15:0] d);
    reg [15:0] r;
    if (!word || !a[0]) run(io ? IOW : MEMW, word, a, d, r);
    else begin run(io ? IOW : MEMW, 0, a, d, r); run(io ? IOW : MEMW, 0, a + 20'd1, {8'h00, d[15:8]}, r); end
  endtask
  task intack(output [7:0] vec); reg [15:0] q; begin run(INTA, 0, 0, 0, q); vec = q[7:0]; end endtask
endmodule
