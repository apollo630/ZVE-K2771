// FPGA of the Raspberry Pi card. Pins: ../pins.md, protocol: ../../protocol.md.
module card #(parameter MS = 1000, parameter ALIVE_MS = 250, parameter INIT_MS = 12, parameter HALF_S = 500, parameter LIMIT_S = 120) (
  input         osc,                                       // 100 MHz
  // CPU socket
  inout  [15:0] ad, output ad_dir, output cpu_oe_n, output [3:0] ah, output [2:0] s_n, output bhe_n, lock_n,
  input         zclk, ready, reset, intr, nmi,
  // X1
  inout  [19:0] xb, output adr_oe_n, dat_oe_n, dat_dir, slow_oe_n, int_clk,
  input         bhen_n, mrdc_n, mwtc_n, iorc_n, iowc_n, busy_n, inta_n, cbrq_n, bclk_n, xack_n, init_n,
  output        xack_oe_n, init_drv,
  // Raspberry Pi (bank 1)
  inout  [15:0] pd, input prd_n, pwr_n, input [1:0] pa, output attn, output wake,
  output [2:0]  dbg, output ide_led
);
  wire clk = osc;
  // ---- time base
  reg [3:0] n10; reg [3:0] nus; reg us10, us; initial {n10, nus, us10, us} = 0;
  always @(posedge clk) begin
    us10 <= (n10 == 4'd9); n10 <= (n10 == 4'd9) ? 4'd0 : n10 + 1'b1;
    us <= 1'b0; if (n10 == 4'd9) begin nus <= (nus == 4'd9) ? 4'd0 : nus + 1'b1; us <= (nus == 4'd9); end
  end
  // limits are compared one clock ahead, the counters change much more slowly than that
  reg [9:0] usc; reg ms, usl; initial {usc, ms, usl} = 0;
  always @(posedge clk) begin usl <= (usc == MS - 1); ms <= us & usl; if (us) usc <= usl ? 10'd0 : usc + 1'b1; end

  wire reg_ok, reg_new, lost, bye; wire [1:0] bye_kind; wire [3:0] mode; wire [8:0] ram_top; wire [7:0] int_out; wire [11:0] dbg_sel;
  wire go_p, word_p; wire [2:0] kind_p; wire [19:0] addr_p; wire [15:0] wdata_p;
  wire push, room, ans, waiting, late, rst, do_init, wclr, tnext, tstop, tcpu, tclr; wire [15:0] pdata, adata, slow, wmax, tword; wire [2:0] rsel;
  wire done; wire [2:0] code; wire [15:0] rdata; wire [9:0] dur;
  wire [3:0] dbg_c, dbg_x; wire dbg_clk; wire xrd, xwr;

  // ---- orders: from the Raspberry Pi, or the light signals of the card itself while there is no emulator
  reg own, go_o; reg [2:0] kind_o; initial {own, go_o, kind_o} = 0;
  wire go = own ? go_o : go_p; wire [2:0] kind = own ? kind_o : kind_p;
  wire word = own | word_p; wire [19:0] addr = own ? 20'hFFFF0 : addr_p;

  // ---- levels for the Raspberry Pi: two samples, NMI three
  reg [2:0] nm; reg n_f; reg i0, i1; initial {nm, n_f, i0, i1} = 0;
  always @(posedge clk) begin nm <= {nm[1:0], nmi}; if (&nm[2:1] & nm[0]) n_f <= 1'b1; else if (~|nm) n_f <= 1'b0; i0 <= intr; i1 <= i0; end
  reg [2:0] xa; reg xack_f; initial {xa, xack_f} = 4'hf;
  always @(posedge clk) begin xa <= {xa[1:0], xack_n}; if (xa[1] == xa[2]) xack_f <= xa[1]; end
  reg [15:0] l0, l1; initial {l0, l1} = 0;
  always @(posedge clk) begin
    l0 <= {5'd0, nmi, intr, reset, ready, cbrq_n, bclk_n, busy_n, inta_n, init_n, iorc_n & iowc_n & mrdc_n & mwtc_n, xack_n}; l1 <= l0;
  end

  // ---- /INIT: on request, or when a card waits for the memory and there is no emulator any more
  reg [4:0] ic; reg fault; initial {ic, fault} = 0;
  wire stuck = waiting & ~reg_ok;
  always @(posedge clk) begin
    if (ic != 0) begin if (ms) ic <= ic - 1'b1; end
    else if (do_init | stuck) ic <= INIT_MS + 1;
    if (stuck) fault <= 1'b1; else if (reg_new) fault <= 1'b0;
  end
  assign init_drv = (ic != 0);
  // without an emulator the memory answers only until the first access that stays open
  reg mem_dead; initial mem_dead = 0;
  always @(posedge clk) if (reg_ok) mem_dead <= 1'b0; else if (fault) mem_dead <= 1'b1;

  // ---- light signals over the RUN LED: a fetch makes it green, one HALT status red
  reg [1:0] blink; reg [9:0] hc, fc; reg phase, turn; reg [7:0] age; reg halted_pi;
  localparam STEADY = 2'd0, SLOWLY = 2'd1, FAST = 2'd2, NONE = 2'd3;      // STEADY: one HALT, then nothing
  initial begin blink = SLOWLY; hc = 0; fc = 0; phase = 0; turn = 0; age = 0; halted_pi = 0; end
  reg hcl, fcl, agel; initial {hcl, fcl, agel} = 0;
  wire half = ms & hcl, second = ms & fcl;
  always @(posedge clk) begin hcl <= (hc == ((blink == FAST) ? HALF_S / 4 - 1 : HALF_S - 1)); fcl <= (fc == 10'd999); agel <= (age == LIMIT_S); end
  always @(posedge clk) begin
    if (ms) begin hc <= half ? 10'd0 : hc + 1'b1; fc <= second ? 10'd0 : fc + 1'b1; end
    // phase 1 = green = fetch, phase 0 = red = HALT
    if (own & done) begin own <= 1'b0; go_o <= 1'b0; end
    else if (~own & turn & ~go_p & ~reg_ok) begin own <= 1'b1; go_o <= 1'b1; kind_o <= phase ? 3'd4 : 3'd3; turn <= 1'b0; end
    if (reg_new) begin blink <= NONE; halted_pi <= 1'b0; turn <= 1'b0; end
    else if (lost | bye) begin
      blink <= lost ? STEADY : (bye_kind == 2'd1) ? FAST : (bye_kind == 2'd2) ? STEADY : SLOWLY;
      halted_pi <= bye & (bye_kind == 2'd2); age <= 0; hc <= 0; turn <= 1'b1; phase <= 1'b0;
    end else if (blink == SLOWLY | blink == FAST) begin
      if (second) age <= age + 1'b1;
      if (agel) begin blink <= STEADY; phase <= 1'b0; turn <= 1'b1; end
      else if (half) begin phase <= ~phase; turn <= 1'b1; end
    end
  end
  // READY at the panel: on = the emulator runs, flashing with RUN = Linux starts, a short flash every second = fault
  reg led_ready; initial led_ready = 0; always @(posedge clk) led_ready <= reg_ok | ((blink == STEADY) ? (fc < 10'd60) : phase);
  // a halted Raspberry Pi is woken by a reset of the machine
  reg rs1; reg [6:0] wk; initial {rs1, wk} = 0;
  always @(posedge clk) begin rs1 <= rst; if (halted_pi & rst & ~rs1 & ~init_drv) wk <= 7'd100; else if (ms & wk != 0) wk <= wk - 1'b1; end
  assign wake = (wk != 0) ? 1'b0 : 1'bz;

  // ---- CPU socket
  wire [15:0] ad_out; wire ad_oe, drive;
  cpu_bus cpu(.clk(clk), .us10(us10), .on(mode[0]), .zclk(zclk), .ready(ready), .reset(reset), .intr(intr), .ad_in(ad), .ad_out(ad_out),
    .ad_oe(ad_oe), .ad_dir(ad_dir), .ah(ah), .s_n(s_n), .bhe_n(bhe_n), .lock_n(lock_n), .drive(drive), .xrd_n(xrd), .xwr_n(xwr), .xack_n(xack_f),
    .go_i(go), .kind_i(kind), .word_i(word), .addr_i(addr), .wdata_i(wdata_p), .done(done), .code(code), .rdata(rdata), .late(late), .rst(rst), .dur(dur),
    .dbg_state(dbg_c), .dbg_clk(dbg_clk));
  assign ad = ad_oe ? ad_out : 16'hzzzz;
  assign cpu_oe_n = ~drive | reset;                        // RESET switches the drivers off without a clock

  // ---- X1
  wire [19:0] xb_out; wire xb_oe; wire tdone, lword, lwr, lio; wire [19:0] la; wire [15:0] ld;
  x1_mem x1(.clk(clk), .us(us), .xb_in(xb), .xb_out(xb_out), .xb_oe(xb_oe), .adr_oe_n(adr_oe_n), .dat_oe_n(dat_oe_n), .dat_dir(dat_dir),
    .slow_oe_n(slow_oe_n), .int_clk(int_clk), .bhen_n(bhen_n), .mrdc_n(mrdc_n), .mwtc_n(mwtc_n), .iorc_n(iorc_n), .iowc_n(iowc_n),
    .busy_n(busy_n), .init_n(init_n), .xack_oe_n(xack_oe_n), .irq_rd_n(xrd), .irq_wr_n(xwr), .mem_on(mode[1] & ~mem_dead), .io_on(mode[2] & ~mem_dead), .all_on(mode[3]),
    .ram_top(ram_top), .int_out(int_out), .slow(slow), .push(push), .pdata(pdata), .room(room), .clear(reg_new), .ans(ans), .adata(adata),
    .waiting(waiting), .tdone(tdone), .la(la), .lword(lword), .lwr(lwr), .lio(lio), .ld(ld), .wmax(wmax), .wclr(wclr), .dbg_state(dbg_x));
  assign xb = xb_oe ? xb_out : 20'hzzzzz;

  // ---- Raspberry Pi
  wire [15:0] pd_out; wire pd_oe;
  link #(.ALIVE_MS(ALIVE_MS)) pi(.clk(clk), .us(us), .ms(ms), .pd_in(pd), .pd_out(pd_out), .pd_oe(pd_oe), .rd_n(prd_n), .wr_n(pwr_n), .pa(pa), .attn(attn),
    .reg_ok(reg_ok), .reg_new(reg_new), .lost(lost), .bye(bye), .bye_kind(bye_kind), .go(go_p), .kind(kind_p), .word(word_p), .addr(addr_p), .wdata(wdata_p),
    .done(done & ~own), .code(code), .rdata(rdata), .push(push), .pdata(pdata), .room(room), .ans(ans), .adata(adata), .waiting(waiting),
    .intr(i1), .nmi(n_f), .rst(rst), .late(late), .fault(fault), .mode(mode), .ram_top(ram_top), .int_out(int_out), .dbg_sel(dbg_sel), .ide_led(ide_led),
    .do_init(do_init), .rsel(rsel), .lines(l1), .slow(slow), .wmax(wmax), .tword(tword), .wclr(wclr), .tnext(tnext), .tstop(tstop), .tcpu(tcpu), .tclr(tclr));
  assign pd = pd_oe ? pd_out : 16'hzzzz;

  trace tr(.clk(clk), .us(us), .clear(tclr), .stop(tstop), .x1_only_cpu(tcpu), .c_done(done), .c_kind({word, kind}), .c_code(code), .c_addr(addr),
    .c_data((kind == 3'd2 | kind == 3'd6) ? wdata_p : rdata), .c_dur(dur), .x_done(tdone), .x_kind({lword, 1'b0, lio, lwr}), .x_addr(la), .x_data(ld), .next(tnext), .q(tword));

  // ---- three signals for the measuring header; the third one is also the LED READY
  // (signal 14 after power-on), chosen in two steps
  reg [15:0] lch; reg [3:0] part [0:2]; reg [2:0] dq; integer k; initial begin lch = 0; dq = 0; for (k = 0; k < 3; k = k + 1) part[k] = 0; end
  always @(posedge clk) begin
    lch <= {bclk_n, led_ready, cbrq_n, inta_n, waiting, attn, go, done, dbg_x, dbg_clk, dbg_c[2:0]};
    for (k = 0; k < 3; k = k + 1) begin
      part[k] <= {lch[{2'd3, dbg_sel[4*k +: 2]}], lch[{2'd2, dbg_sel[4*k +: 2]}], lch[{2'd1, dbg_sel[4*k +: 2]}], lch[{2'd0, dbg_sel[4*k +: 2]}]};
      dq[k] <= part[k][dbg_sel[4*k+2 +: 2]];
    end
  end
  assign dbg = dq;
endmodule
