// State machine for the 8086 socket: one order in, one bus cycle (or the two cycles of an interrupt acknowledge) out.
// Rules and limits: ../../bus-cycles.md. Nothing is clocked with CLK of the ZVE, it is only a sampled input.
module cpu_bus(
  input             clk,                 // 100 MHz
  input             us10,                // one pulse every 0.1 us
  input             on,                  // drive the socket
  // socket, behind the level shifters
  input             zclk, ready, reset, intr,
  input      [15:0] ad_in,
  output reg [15:0] ad_out,
  output reg        ad_oe,               // FPGA drives AD
  output reg        ad_dir,              // level shifter: 1 = towards the socket; on one clock earlier, off one clock later
  output reg [3:0]  ah,
  output reg [2:0]  s_n,
  output reg        bhe_n, lock_n,
  output            drive,               // enable of all drivers of the socket, without the raw RESET (added in the top module)
  // system bus, for the result of a cycle
  input             xrd_n, xwr_n, xack_n,      // sampled and filtered: /IORC, /IOWC, /XACK
  // order, stable until done
  input             go_i,
  input      [2:0]  kind_i,                // code of /S2 /S1 /S0
  input             word_i,
  input      [19:0] addr_i,
  input      [15:0] wdata_i,
  output reg        done,                // one clock
  output reg [2:0]  code,
  output reg [15:0] rdata,
  output reg        late,                // READY has been missing for 20 ms
  output reg        rst,                 // RESET, filtered
  output reg [9:0]  dur,                 // length of the cycle in 0.1 us, saturated, for the trace
  output     [3:0]  dbg_state,
  output            dbg_clk
);
  localparam INTA = 3'd0, IOR = 3'd1, IOW = 3'd2, HALT = 3'd3, FETCH = 3'd4, MEMR = 3'd5, MEMW = 3'd6, PASSIVE = 3'd7;
  localparam OK = 3'd0, NOCARD = 3'd1, NOBUS = 3'd2, NOINT = 3'd3, LOST = 3'd4, REFUSED = 3'd5;
  localparam RES = 0, IDLE = 1, STAT = 2, T1 = 3, T2 = 4, T3 = 5, T4 = 6;         // one flip-flop per state

  // ---- samples. An edge of CLK counts when two samples agree. The newest sample can only be unstable while the older one
  // still shows the old level, so "fall" and "rise" are safe for all registers although c0 is the first flip-flop.
  reg c0, c1, cf; initial {c0, c1, cf} = 0;
  wire rise = ~cf & c0 & c1, fall = cf & ~c0 & ~c1;
  reg r0, r1, q0, q1, i0, i1; initial {r0, r1, q0, q1, i0, i1, rst} = 7'b0000001;
  reg [15:0] a0, a1, a2, a3;
  always @(posedge clk) begin
    c0 <= zclk; c1 <= c0; if (rise) cf <= 1'b1; else if (fall) cf <= 1'b0;
    r0 <= ready; r1 <= r0; i0 <= intr; i1 <= i0;
    q0 <= reset; q1 <= q0; if (q0 & q1) rst <= 1'b1; else if (~q0 & ~q1) rst <= 1'b0;
    a0 <= ad_in; a1 <= a0; a2 <= a1; a3 <= a2;
  end

  // ---- minimum distances (../../interfaces.md): time that has to pass after the last cycle at the same chip, in 0.1 us.
  // The command of the next cycle begins at least 0.27 us after its status, this is taken into account.
  // the order and what follows from it are kept in registers; "fresh" gives them the time to settle
  reg go; reg [2:0] kind; reg word; reg [19:0] addr; reg [15:0] wdata; initial {go, kind, word, addr, wdata} = 0;
  always @(posedge clk) begin go <= go_i & ~done; kind <= kind_i; word <= word_i; addr <= addr_i; wdata <= wdata_i; end
  reg io, inta, wr, is_pic, is_ppi, is_pit, is_ser, is_x1, bad, eprom;
  initial {io, inta, wr, is_pic, is_ppi, is_pit, is_ser, is_x1, bad, eprom} = 0;
  wire local_io = io & (addr[15:5] == 11'h006);                  // 00C0-00DF
  always @(posedge clk) begin
    io <= (kind == IOR) | (kind == IOW); inta <= (kind == INTA); wr <= (kind == IOW) | (kind == MEMW);
    is_pic <= (local_io & (addr[4:3] == 2'b00)) | (kind == INTA);
    is_ppi <= local_io & (addr[4:3] == 2'b01);
    is_pit <= local_io & (addr[4:3] == 2'b10);
    is_ser <= local_io & (addr[4:3] == 2'b11);
    is_x1 <= io & ~local_io;
    eprom <= (addr[19:15] == 5'b11111);
    bad <= (kind == MEMW & addr[19:15] == 5'b11111) | (kind == PASSIVE);
  end
  reg [3:0] w_pic, w_ppi, w_pit, w_ser, w_x1; reg [5:0] w_serw; reg [6:0] w_serd;
  initial {w_pic, w_ppi, w_pit, w_ser, w_x1, w_serw, w_serd} = 0;
  reg near;                                                      // 1 = the next cycle has to wait; one clock late, see "fresh"
  always @(posedge clk) near <= (is_pic & w_pic != 0) | (is_ppi & w_ppi != 0) | (is_pit & w_pit != 0) | (is_x1 & w_x1 != 0)
      | (is_ser & (w_ser != 0 | (kind == IOW & w_serw != 0) | (kind == IOR & addr[1] & w_serd != 0)));
  reg [3:0] fresh; initial fresh = 0;                            // the order has been there long enough for "near"
  always @(posedge clk) fresh <= go ? {fresh[2:0], 1'b1} : 4'd0;

  reg [6:0] st; initial st = 7'd1 << RES; reg hlt; initial hlt = 0; always @(posedge clk) hlt <= (kind == HALT);
  reg [3:0] cnt; reg [3:0] idle; reg second, want, halted, rdy; reg seen, acked; reg [4:0] strobe;
  reg [9:0] cnt10; initial cnt10 = 0;
  reg [17:0] len;                                                // length of the cycle in 0.1 us
  initial {cnt, idle, second, want, halted, rdy, seen, acked, strobe, len, done, code, late, dur, ad_oe, ad_dir} = 0;
  initial begin s_n = PASSIVE; bhe_n = 1'b1; lock_n = 1'b1; ah = 0; ad_out = 0; rdata = 0; end
  assign drive = on & ~st[RES];
  assign dbg_state = {1'b0, st[T2] | st[T3] | st[T4], st[STAT] | st[T1] | st[T4], st[IDLE] | st[T1] | st[T3]}; assign dbg_clk = cf;
  // ready to start, one clock late: "idle" changes only after CLK falls, "start" is used when CLK rises
  reg start, noint, refuse, rested; initial {start, noint, refuse, rested} = 0;
  always @(posedge clk) begin
    rested <= (idle >= (halted ? 4'd4 : second ? 4'd3 : inta ? 4'd1 : 4'd0));
    start <= go & fresh[3] & ~near & ~done & ~bad & rested & ~(inta & ~second & ~i1);
    noint <= go & fresh[3] & ~near & ~done & rested & inta & ~second & ~i1;
    refuse <= go & fresh[3] & ~done & bad;
  end

  task finish(input [2:0] c); begin done <= 1'b1; code <= c; second <= 1'b0; end endtask

  always @(posedge clk) begin
    done <= 1'b0;
    if (want & ad_dir) ad_oe <= 1'b1;
    if (~want & ~ad_oe) ad_dir <= 1'b0;
    if (us10) begin
      if (w_pic != 0) w_pic <= w_pic - 1'b1;
      if (w_ppi != 0) w_ppi <= w_ppi - 1'b1;
      if (w_pit != 0) w_pit <= w_pit - 1'b1;
      if (w_ser != 0) w_ser <= w_ser - 1'b1;
      if (w_x1 != 0) w_x1 <= w_x1 - 1'b1;
      if (w_serw != 0) w_serw <= w_serw - 1'b1;
      if (w_serd != 0) w_serd <= w_serd - 1'b1;
      if (st[T2] | st[T3]) begin
        if (len != 18'h3ffff) len <= len + 1'b1;
        if (&len[17:16]) late <= 1'b1;                           // 19.7 ms
      end
    end
    // what the system bus shows during the cycle
    if (st[T2] | st[T3]) begin
      if ((kind == IOR & ~xrd_n) | (kind == IOW & ~xwr_n)) begin
        seen <= 1'b1;
        if (~xack_n) acked <= 1'b1;
      end
    end
    if (us10 & seen & ~strobe[4]) cnt10 <= cnt10 + 1'b1;
    if (us10 & seen & (&cnt10) & ~strobe[4]) strobe <= strobe + 1'b1;         // 16 * 102.4 us

    (* parallel_case *) case (1'b1)                              // RESET sets all flip-flops of the state
      st[RES]: begin
        s_n <= PASSIVE; bhe_n <= 1'b1; lock_n <= 1'b1; want <= 1'b0; ad_oe <= 1'b0; second <= 1'b0; halted <= 1'b0; idle <= 0;
        if (rst) cnt <= 0; else if (fall) begin cnt <= cnt + 1'b1; if (cnt == 4'd8) st <= 7'd1 << IDLE; end
        if (go & rst & ~done) finish(LOST);
      end
      st[IDLE], st[T4]: begin
        if (fall & idle != 4'hf) idle <= idle + 1'b1;
        if (refuse & ~done) finish(REFUSED);
        else if (rise) begin
          if (noint) finish(NOINT);
          if (start) begin
            s_n <= kind; st <= 7'd1 << STAT; idle <= 0; halted <= 1'b0; rdy <= 1'b0;
            seen <= 1'b0; acked <= 1'b0; strobe <= 0; cnt10 <= 0; len <= 0;
            if (inta | hlt) begin want <= 1'b0; ad_oe <= 1'b0; end else begin want <= 1'b1; ad_dir <= 1'b1; end
          end else begin want <= 1'b0; ad_oe <= 1'b0; st <= 7'd1 << IDLE; end     // the write data end here
        end
      end
      st[STAT]: if (fall) begin
        st <= 7'd1 << T1; ad_out <= addr[15:0];
        ah <= inta ? 4'h0 : addr[19:16]; bhe_n <= ~(inta | word | addr[0]);
      end
      st[T1]: if (fall) begin
        if (hlt) begin s_n <= PASSIVE; st <= 7'd1 << IDLE; halted <= 1'b1; idle <= 0; finish(OK); end
        else begin
          st <= 7'd1 << T2; ah <= 4'b0010;
          if (wr) ad_out <= word ? wdata : {2{wdata[7:0]}}; else begin want <= 1'b0; ad_oe <= 1'b0; end
          if (inta) lock_n <= second;                                     // Low from T2 of the first to T2 of the second cycle
        end
      end
      st[T2]: if (fall) begin st <= 7'd1 << T3; cnt <= 0; end
      st[T3]: begin
        if (cnt != 4'hf) cnt <= cnt + 1'b1;
        if (cnt == 4'd2 & r1) begin rdy <= 1'b1; s_n <= PASSIVE; end      // value of READY 30 to 40 ns after CLK has fallen
        if (fall) begin
          cnt <= 0;
          if (rdy) begin                                                  // T4 begins: the data are those from before the edge
            st <= 7'd1 << T4; idle <= 0;
            rdata <= (io | kind == MEMR | kind == FETCH) & ~word & addr[0] ? {8'h00, a3[15:8]} : (word & ~inta) ? a3 : {8'h00, a3[7:0]};
            dur <= (len > 18'd1023) ? 10'd1023 : len[9:0];
            if (is_pic) w_pic <= 4'd9;
            if (is_ppi) w_ppi <= 4'd9;
            if (is_pit) w_pit <= 4'd9;
            if (is_x1) w_x1 <= 4'd9;
            if (is_ser) begin
              w_ser <= 4'd9;
              if (kind == IOW) w_serw <= 6'd39;
              if (~addr[1]) w_serd <= 7'd119;
            end
            if (inta & ~second) second <= 1'b1;
            else if (is_x1 & ~acked) finish(strobe[4] ? NOCARD : NOBUS);
            else if (~io & ~eprom & len[17:16] != 0) finish(NOCARD);      // memory or acknowledge: only a time-out is recognised
            else finish(OK);
          end
        end
      end
      default: st <= 7'd1 << RES;
    endcase
    if (rst & ~st[RES]) begin st <= 7'd1 << RES; if (go & ~done) finish(LOST); end
    if (rst) late <= 1'b0;
  end
endmodule
