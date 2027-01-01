// State machine for the system bus X1: the card answers as memory (KES, or a real CPU), reads the slow lines and sets the
// interrupt outputs. Independent of the state machine for the CPU socket. Requests go into a queue for the Raspberry Pi.
// The 20 lines xb are shared by address, data and slow lines; only one group of level shifters is enabled at a time.
module x1_mem(
  input             clk,
  input             us,                  // one pulse every microsecond
  input      [19:0] xb_in,
  output reg [19:0] xb_out,
  output reg        xb_oe,
  output reg        adr_oe_n, dat_oe_n, dat_dir, slow_oe_n, int_clk,
  input             bhen_n, mrdc_n, mwtc_n, iorc_n, iowc_n, busy_n, init_n,
  output reg        xack_oe_n,
  output            irq_rd_n, irq_wr_n,  // filtered /IORC and /IOWC for cpu_bus
  // settings
  input             mem_on, io_on, all_on,
  input      [8:0]  ram_top,             // end of the RAM in units of 4 KByte
  input      [7:0]  int_out,             // 1 = pull /INTn
  output reg [15:0] slow,                // slow lines, 1 = High: /INT0-7, /LOCK, /INH1, /INH2, /BREQ, /ADR14-17
  // queue
  output reg        push,
  output reg [15:0] pdata,
  input             room,                // at least 4 words free
  // answer
  input             clear,               // registration of the emulator
  input             ans,                 // one clock
  input      [15:0] adata,
  output reg        waiting,             // a read waits for its answer
  output reg        tdone,               // one clock: cycle finished, for the trace
  output reg [19:0] la,
  output reg        lword, lwr, lio,
  output reg [15:0] ld,
  output reg [15:0] wmax,                // longest wait for an answer in 10 ns
  input             wclr,
  output     [3:0]  dbg_state
);
  // ---- samples
  reg [19:0] xq; reg [3:0] m0, m1, mf; reg bh0, bh1, by0, by1, in0, in1, inl;
  initial begin xq = 20'hfffff; m0 = 4'hf; m1 = 4'hf; mf = 4'hf; {bh0, bh1, by0, by1} = 4'hf; {in0, in1, inl} = 0; end
  integer i;
  always @(posedge clk) begin
    xq <= xb_in; m0 <= {iowc_n, iorc_n, mwtc_n, mrdc_n}; m1 <= m0; bh0 <= bhen_n; bh1 <= bh0; by0 <= busy_n; by1 <= by0;
    for (i = 0; i < 4; i = i + 1) if (m0[i] == m1[i]) mf[i] <= m0[i];
    in0 <= init_n; in1 <= in0; if (in0 == in1) inl <= in0;
  end
  assign irq_rd_n = mf[2], irq_wr_n = mf[3];
  wire active = (mf != 4'hf);

  // one flip-flop per state
  localparam IDLE = 0, DEC = 1, WOFF = 2, WDAT = 3, PSH = 4, PSH2 = 5, PSH3 = 6, RWAIT = 7, ROUT = 8, ACK = 9, REL = 10, BACK = 11, SLOW = 12,
             INTO = 13, SKIP = 14, RGAP = 15;
  reg [15:0] st; initial st = 16'd1 << BACK;
  reg [2:0] cnt; reg [19:0] next; reg have, step2; reg same;     // next = last address + 1
  reg [5:0] asc; reg pf; reg [7:0] pfd; reg [3:0] pft;           // bytes in ascending order, byte read ahead and its age
  reg [2:0] owed;                                                // reads that the emulator has not answered yet
  reg fin, many; initial {fin, many} = 0;
  reg idiff; initial idiff = 0; always @(posedge clk) idiff <= (int_now != int_out);
  reg mine; initial mine = 0; always @(posedge clk) mine <= ans & (owed == 3'd1);      // the answer to the read that is open now
  reg due; reg [7:0] int_now; reg [15:0] wt; reg took; reg armed;
  initial begin
    {cnt, next, have, step2, same, asc, pf, pfd, pft, owed, due, int_now, wt, took, armed} = 0;
    xb_out = 0; xb_oe = 0; adr_oe_n = 1; dat_oe_n = 1; dat_dir = 0; slow_oe_n = 1; int_clk = 0; xack_oe_n = 1;
    slow = 16'hffff; push = 0; pdata = 0; waiting = 0; tdone = 0; la = 0; lword = 0; lwr = 0; lio = 0; ld = 0; wmax = 0;
  end
  assign dbg_state = {|st[15:8], |{st[15:12], st[7:4]}, |{st[15:14], st[11:10], st[7:6], st[3:2]}, st[15] | st[13] | st[11] | st[9] | st[7] | st[5] | st[3] | st[1]};
  // address decoder and comparison, one clock behind "la"
  reg hit, seq, abort, ahead, short; initial {hit, seq, abort, ahead, short} = 0;
  always @(posedge clk) begin
    hit <= lio ? (io_on & la[15:12] == 4'hE) : (mem_on & (all_on | {1'b0, la[19:12]} < ram_top));
    same <= (la == next); seq <= have & same & ~lio & ~lword;
    abort <= ~inl; ahead <= ~lwr & pf & seq; short <= seq & ~(lwr & step2);
  end

  always @(posedge clk) begin
    push <= 1'b0; int_clk <= 1'b0; tdone <= 1'b0; took <= 1'b0;
    if (us) due <= 1'b1;
    if (us & pf) begin pft <= pft - 1'b1; if (pft == 0) pf <= 1'b0; end
    if (by0 & by1) pf <= 1'b0;                                   // nobody owns the bus: the KES has released it
    if (wclr) wmax <= 0; else if (took & wt > wmax) wmax <= wt;
    if (clear) begin owed <= 0; have <= 1'b0; asc <= 0; pf <= 1'b0; end
    else if (ans & owed != 0) owed <= owed - 1'b1;
    // book-keeping after a cycle, while the card switches back
    fin <= 1'b0; many <= (asc == 6'd40);
    if (fin) begin
      next <= la + 1'b1; have <= ~lio & ~lword;
      if (~lwr & seq) begin if (~many) asc <= asc + 1'b1; end else asc <= 0;
    end
    (* parallel_case *) case (1'b1)
      st[IDLE]: begin
        la <= ~xq; lword <= ~bh1 & xq[0]; lwr <= ~mf[1] | ~mf[3]; lio <= ~mf[2] | ~mf[3]; cnt <= 0;
        if (active) st <= 16'd1 << DEC;
        else if (idiff) begin adr_oe_n <= 1'b1; st <= 16'd1 << INTO; end
        else if (due) begin adr_oe_n <= 1'b1; st <= 16'd1 << SLOW; due <= 1'b0; end
      end
      st[DEC]: begin
        cnt <= cnt + 1'b1;
        if (cnt == 1) begin
          if (!hit) st <= 16'd1 << SKIP; else begin adr_oe_n <= 1'b1; dat_dir <= 1'b0; cnt <= 0; st <= lwr ? 16'd1 << WOFF : 16'd1 << PSH; end
        end
      end
      // ---- write: switch over, take the data, into the queue, /XACK
      st[WOFF]: begin dat_oe_n <= 1'b0; cnt <= 0; st <= 16'd1 << WDAT; end
      st[WDAT]: begin cnt <= cnt + 1'b1; if (cnt == 3) begin ld <= lword ? ~xq[15:0] : {8'h00, ~xq[7:0]}; st <= 16'd1 << PSH; end end
      // ---- request into the queue
      st[PSH]: begin
        wt <= 0;
        if (ahead) begin                               // the byte is already here
          ld <= {8'h00, pfd}; pf <= 1'b0; step2 <= 1'b1; cnt <= 0; st <= 16'd1 << RGAP;
        end else if (room) begin
          push <= 1'b1; step2 <= 1'b0; pf <= 1'b0;
          if (short) begin
            pdata <= lwr ? {8'h00, ld[7:0]} : {14'h1000, step2, ~step2};     // 4001 or 4002: the address moves on by 1 or 2
            st <= lwr ? 16'd1 << ACK : 16'd1 << RWAIT;
          end else begin pdata <= {1'b1, lio, lwr, lword, lio ? 4'h0 : la[19:16], ld[7:0]}; st <= 16'd1 << PSH2; end
          if (~lwr) begin owed <= owed + 1'b1; waiting <= 1'b1; end
          if (lwr) cnt <= 0;
        end
      end
      st[PSH2]: begin push <= 1'b1; pdata <= la[15:0]; st <= (lwr & lword) ? 16'd1 << PSH3 : lwr ? 16'd1 << ACK : 16'd1 << RWAIT; end
      st[PSH3]: begin push <= 1'b1; pdata <= ld; st <= 16'd1 << ACK; end
      // ---- read: the answer carries the byte at the address in the low half and the next one in the high half
      st[RWAIT]: begin
        if (wt != 16'hffff) wt <= wt + 1'b1;
        if (mine) begin
          waiting <= 1'b0; took <= 1'b1; cnt <= 0; st <= 16'd1 << RGAP;
          ld <= lword ? adata : {8'h00, adata[7:0]}; pfd <= adata[15:8];
          if (many & seq & la != 20'hfffff) begin pf <= 1'b1; pft <= 4'd10; end
        end
      end
      st[RGAP]: begin dat_oe_n <= 1'b1; dat_dir <= 1'b1; xb_out <= {4'hf, ~ld}; xb_oe <= 1'b1; cnt <= 0; st <= 16'd1 << ROUT; end
      st[ROUT]: begin dat_oe_n <= 1'b0; cnt <= cnt + 1'b1; if (cnt == 3) st <= 16'd1 << ACK; end
      // ---- /XACK until the command ends
      st[ACK]: begin
        xack_oe_n <= 1'b0;
        if (~active) begin
          xack_oe_n <= 1'b1; dat_oe_n <= 1'b1; tdone <= 1'b1; cnt <= 0; st <= 16'd1 << REL;
          fin <= 1'b1;
        end
      end
      st[REL]: begin xb_oe <= 1'b0; dat_dir <= 1'b0; slow_oe_n <= 1'b1; st <= 16'd1 << BACK; cnt <= 0; end
      st[BACK]: begin adr_oe_n <= 1'b0; cnt <= cnt + 1'b1; if (cnt == 3) st <= 16'd1 << IDLE; end
      st[SKIP]: if (~active) st <= 16'd1 << IDLE;
      // ---- slow lines and interrupt outputs, only while no command is active
      st[SLOW]: begin
        cnt <= cnt + 1'b1; if (cnt == 0) slow_oe_n <= 1'b0;
        if (cnt == 4) begin slow <= xq[15:0]; slow_oe_n <= 1'b1; st <= 16'd1 << REL; end
      end
      st[INTO]: begin
        cnt <= cnt + 1'b1; xb_out <= {12'h000, int_out};
        if (cnt == 0) int_now <= int_out;
        if (cnt == 1) xb_oe <= 1'b1;
        if (cnt == 3) int_clk <= 1'b1;
        if (cnt == 5) st <= 16'd1 << REL;
      end
      default: st <= 16'd1 << BACK;
    endcase
    // /INIT or the loss of the emulator ends an open answer; the queue keeps what was acknowledged
    if (abort & ~(st[SLOW] | st[INTO] | st[REL] | st[BACK] | st[IDLE])) begin
      xack_oe_n <= 1'b1; dat_oe_n <= 1'b1; waiting <= 1'b0; st <= 16'd1 << REL; have <= 1'b0; asc <= 0; pf <= 1'b0; push <= 1'b0;
    end
  end
endmodule
