// Parallel link to the Raspberry Pi: 16 data lines, two address lines, read and write strobe, one request line.
// Protocol: ../../protocol.md. The Raspberry Pi is the only master; the FPGA never makes it wait.
module link #(parameter VERSION = 8'h01, parameter ALIVE_MS = 250) (
  input             clk, us, ms,         // one clock every microsecond, every millisecond
  // pins
  input      [15:0] pd_in,
  output reg [15:0] pd_out,
  output            pd_oe,               // follows RD# directly, so the lines are free soon after it ends
  input             rd_n, wr_n,
  input      [1:0]  pa,
  output reg        attn,
  // state of the emulator
  output reg        reg_ok,              // registered
  output reg        reg_new,             // one clock: registration
  output reg        lost,                // one clock: sign of life missing
  output reg        bye, output reg [1:0] bye_kind,      // one clock: signed off; 0 restart, 1 update, 2 halted
  // order for the CPU socket
  output reg        go, output reg [2:0] kind, output reg word, output reg [19:0] addr, output reg [15:0] wdata,
  input             done, input [2:0] code, input [15:0] rdata,
  // queue of the system bus
  input             push, input [15:0] pdata, output reg room,
  output reg        ans, output reg [15:0] adata, input waiting,
  // levels and events
  input             intr, nmi, rst, late, fault,
  // settings
  output reg [3:0]  mode,                // cpu_on, mem_on, io_on, all_on
  output reg [8:0]  ram_top, output reg [7:0] int_out, output reg [11:0] dbg_sel, output reg ide_led,
  output reg        do_init,             // one clock: pull /INIT
  // values that can be read
  output reg [2:0]  rsel, input [15:0] lines, slow, wmax, tword, output reg wclr, tnext, output reg tstop, tcpu, output reg tclr
);
  reg [1:0] key;
  // ---- strobes. The data are taken one clock after WR# was seen Low for the first time.
  reg [2:0] w; reg [2:0] r; reg [15:0] pq; reg [1:0] a0, a1, ra;
  initial begin w = 7; r = 7; pq = 0; a0 = 0; a1 = 0; ra = 0; end
  always @(posedge clk) begin w <= {w[1:0], wr_n}; r <= {r[1:0], rd_n}; pq <= pd_in; a0 <= pa; a1 <= a0; if (~r[1]) ra <= a1; end
  reg we; reg [1:0] wa; reg [15:0] wd; initial begin we = 0; wa = 0; wd = 0; end
  // one clock later the word and its meaning are in registers
  reg [15:0] key_word, v; reg w0, w1, wkey, wbad, walive, wbye, wcmd;
  initial {key_word, v, w0, w1, wkey, wbad, walive, wbye, wcmd} = 0;
  always @(posedge clk) begin
    we <= w[2] & ~w[1]; wa <= a0; wd <= pq; v <= wd;
    w0 <= we & reg_ok & (wa == 2'd0); w1 <= we & reg_ok & (wa == 2'd1);
    wkey <= we & ~reg_ok & (wa == 2'd2) & (wd == key_word); wbad <= we & ~reg_ok & ~((wa == 2'd2) & (wd == key_word));
    walive <= we & reg_ok & (wa == 2'd2) & (wd == 16'hA11E); wbye <= we & reg_ok & (wa == 2'd2) & (wd[15:2] == 14'h2F80);
    wcmd <= we & reg_ok & (wa == 2'd3);
    case (key) 2'd0: key_word <= 16'h5A37; 2'd1: key_word <= 16'hC8A1; 2'd2: key_word <= 16'h3E96; default: key_word <= 16'h7100; endcase
  end
  reg re; initial re = 0; always @(posedge clk) re <= ~r[2] & r[1];       // end of a read: the value has been taken

  // ---- registration, sign of life
  reg [8:0] life; reg [15:0] usc; initial begin key = 0; life = 0; usc = 0; reg_ok = 0; reg_new = 0; lost = 0; bye = 0; bye_kind = 0; end
  reg life0; initial life0 = 0;
  always @(posedge clk) begin
    reg_new <= 1'b0; lost <= 1'b0; bye <= 1'b0;
    if (us) usc <= usc + 1'b1;
    life0 <= (life == 0);
    if (reg_ok & ms) begin if (life0) begin reg_ok <= 1'b0; lost <= 1'b1; end else life <= life - 1'b1; end
    if (walive) life <= ALIVE_MS;
    if (wkey) begin
      key <= key + 1'b1;
      if (key == 2'd3) begin reg_ok <= 1'b1; reg_new <= 1'b1; life <= ALIVE_MS; end
    end
    if (wbad) key <= 2'd0;
    if (wbye) begin reg_ok <= 1'b0; bye <= 1'b1; bye_kind <= v[1:0]; key <= 2'd0; end       // BE00 to BE02
  end

  // ---- orders, answers, settings
  reg fire; initial fire = 0;
  reg attn_q;                                                  // 1 = ATTN shows only the queue
  reg [1:0] ow; reg res; reg [2:0] rcode; reg [15:0] rval; reg over; reg nmi_l, rst_l; reg n0;
  initial begin
    {ow, res, rcode, rval, over, nmi_l, rst_l, n0, go, kind, word, addr, wdata, ans, adata} = 0;
    mode = 4'b0001; ram_top = 0; int_out = 0; dbg_sel = 12'hE10; ide_led = 0; attn_q = 0; do_init = 0; rsel = 0; wclr = 0; tnext = 0; tstop = 0; tcpu = 0; tclr = 0;
  end
  wire pop = re & reg_ok & (ra == 2'd1);
  always @(posedge clk) begin
    ans <= 1'b0; do_init <= 1'b0; fire <= 1'b0; wclr <= 1'b0; tnext <= 1'b0; tclr <= 1'b0;
    n0 <= nmi; if (nmi & ~n0) nmi_l <= 1'b1;
    if (rst) rst_l <= 1'b1;
    if (done) begin go <= 1'b0; res <= 1'b1; rcode <= code; rval <= rdata; end
    if (w0) begin
      if (go | fire) over <= 1'b1;                                    // an order while another one is running is thrown away
      else case (ow)
        2'd0: if (v[11:8] == 4'hA) begin
          kind <= v[15:13]; word <= v[12]; addr[19:16] <= v[3:0]; res <= 1'b0;
          if (v[15:13] == 3'd0 | v[15:13] == 3'd3) begin addr[15:0] <= 16'h0000; fire <= 1'b1; end else ow <= 2'd1;
        end else over <= 1'b1;
        2'd1: begin addr[15:0] <= v; if (kind == 3'd2 | kind == 3'd6) ow <= 2'd2; else begin ow <= 2'd0; fire <= 1'b1; end end
        default: begin wdata <= v; ow <= 2'd0; fire <= 1'b1; end
      endcase
    end
    // an order that was sent before the emulator has noticed a RESET is not carried out
    if (fire) begin if (rst_l) begin res <= 1'b1; rcode <= 3'd4; end else go <= 1'b1; end
    if (w1) begin ans <= 1'b1; adata <= v; end
    if (re & reg_ok & ra == 2'd2) res <= 1'b0;
    if (re & reg_ok & ra == 2'd3) begin if (rsel == 3'd4) tnext <= 1'b1; if (rsel == 3'd5) wclr <= 1'b1; end
    if (wcmd) case (v[15:12])
      4'd0: begin
        if (v[0]) nmi_l <= nmi & ~n0;
        if (v[1] & ~rst) rst_l <= 1'b0;
        if (v[2]) do_init <= 1'b1;
        if (v[3]) over <= 1'b0;
        if (v[4]) ow <= 2'd0;
        if (v[5]) tclr <= 1'b1;
      end
      4'd1: mode <= v[3:0];
      4'd2: ram_top <= v[8:0];
      4'd3: int_out <= v[7:0];
      4'd4: dbg_sel <= v[11:0];
      4'd5: rsel <= v[2:0];
      4'd6: {attn_q, ide_led} <= v[1:0];
      4'd7: {tcpu, tstop} <= v[1:0];
      default: over <= 1'b1;
    endcase
    if (reg_new) begin res <= 1'b0; ow <= 2'd0; over <= 1'b0; nmi_l <= 1'b0; end
    if (lost | bye) int_out <= 8'h00;
  end

  // ---- queue, 512 words in one block RAM. A value that is written is visible two clocks later.
  reg [15:0] mem [0:511]; reg [9:0] wp, rp, wq; reg [15:0] head; reg avail; wire [9:0] used = wp - rp;
  initial begin {wp, rp, wq, head, avail} = 0; room = 1; end
  reg [15:0] ramq; reg [8:0] rn; initial {ramq, rn} = 1;                  // rn = rp + 1
  reg some, pop1; initial {some, pop1} = 0;
  wire took = pop & avail; wire [8:0] ra_q = took ? rn : rp[8:0];
  always @(posedge clk) begin if (push) mem[wp[8:0]] <= pdata; ramq <= mem[ra_q]; head <= ramq; end
  always @(posedge clk) begin
    room <= (used < 10'd504);
    if (reg_new) begin wp <= 0; rp <= 0; rn <= 9'd1; wq <= 0; avail <= 1'b0; some <= 1'b0; end
    else begin
      if (push) wp <= wp + 1'b1;
      wq <= wp; some <= (rp != wq); pop1 <= pop; avail <= some & ~pop & ~pop1;
      if (took) begin rp <= rp + 1'b1; rn <= rn + 1'b1; end
    end
  end
  // ---- what happened after a write of the KES is shown only when this write has been read from the queue: the write pointer
  // is noted at the event, and the event becomes visible when the read pointer has reached it
  reg [1:0] is, ds, rs; reg iv, dv, rv, ie, de, re1; reg [9:0] im, dm, rm; initial {is, ds, rs, iv, dv, rv, ie, de, re1, im, dm, rm} = 0;
  always @(posedge clk) begin
    is <= (~intr | reg_new) ? 2'b00 : {is[0], 1'b1}; if (~is[0]) im <= wp; ie <= (rp == im); iv <= is[1] & (iv | ie) & intr;
    ds <= (~res | reg_new) ? 2'b00 : {ds[0], 1'b1}; if (~ds[0]) dm <= wp; de <= (rp == dm); dv <= ds[1] & (dv | de) & res;
    rs <= (~rst_l | reg_new) ? 2'b00 : {rs[0], 1'b1}; if (~rs[0]) rm <= wp; re1 <= (rp == rm); rv <= rs[1] & (rv | re1) & rst_l;
  end

  // ---- reading
  assign pd_oe = reg_ok & ~rd_n;
  // bit 15 = 1 and bit 14 = 0 show that the FPGA answers
  wire [15:0] status = {2'b10, fault, late, waiting, over, go, rcode, rv, rst, nmi_l, iv, dv & res, avail};
  reg [15:0] other;
  always @(posedge clk) begin
    case (rsel)
      3'd0: other <= {8'hA7, VERSION};
      3'd1: other <= slow;
      3'd2: other <= lines;
      3'd3: other <= {3'd0, mode, ram_top};
      3'd4: other <= tword;
      3'd5: other <= wmax;
      default: other <= usc;
    endcase
    case (a1)
      2'd0: pd_out <= status;
      2'd1: pd_out <= head;
      2'd2: pd_out <= rval;
      default: pd_out <= other;
    endcase
    attn <= reg_ok & (avail | (~attn_q & ((dv & res) | iv | nmi_l | rv)));
  end
endmodule
