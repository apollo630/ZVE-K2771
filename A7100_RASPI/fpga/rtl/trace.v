// Record of the last 256 bus cycles, four words each (../../protocol.md): kind and address, address, data, time.
module trace(
  input             clk, us, clear, stop,
  input             x1_only_cpu,         // 1 = leave out the cycles of the system bus
  input             c_done, input [3:0] c_kind, input [2:0] c_code, input [19:0] c_addr, input [15:0] c_data, input [9:0] c_dur,
  input             x_done, input [3:0] x_kind, input [19:0] x_addr, input [15:0] x_data,
  input             next, output reg [15:0] q
);
  reg [15:0] mem [0:1023]; reg [9:0] wp, rp; reg cp, xp; reg [1:0] k; reg busy, src; reg stop1; reg [15:0] ramq; initial ramq = 0;
  reg [5:0] t; reg [15:0] d; reg w;
  initial {wp, rp, cp, xp, k, busy, src, t, d, w, q, stop1} = 0;
  // word 0: 15-12 kind (0-6 status of the CPU, 8 read, 9 write of memory at X1, A/B ports), 11 word, 10-8 result, 3-0 A19-A16
  // word 3: 15-10 time in us (modulo 64), 9-0 length in 0.1 us
  always @(posedge clk) begin
    if (us) t <= t + 1'b1;
    if (c_done & ~stop) cp <= 1'b1;
    if (x_done & ~stop & ~x1_only_cpu) xp <= 1'b1;
    w <= 1'b0;
    if (~busy) begin k <= 0; if (cp) begin busy <= 1'b1; src <= 1'b0; cp <= 1'b0; end else if (xp) begin busy <= 1'b1; src <= 1'b1; xp <= 1'b0; end end
    else begin
      w <= 1'b1; k <= k + 1'b1; if (k == 2'd3) busy <= 1'b0;
      case (k)
        2'd0: d <= src ? {2'b10, x_kind[1:0], x_kind[3], 7'd0, x_addr[19:16]} : {1'b0, c_kind[2:0], c_kind[3], c_code, 4'd0, c_addr[19:16]};
        2'd1: d <= src ? x_addr[15:0] : c_addr[15:0];
        2'd2: d <= src ? x_data : c_data;
        default: d <= {t, src ? 10'd0 : c_dur};
      endcase
    end
    if (w) wp <= wp + 1'b1;
    stop1 <= stop;
    if (~stop1 | busy | w | cp | xp) rp <= wp; else if (next) rp <= rp + 1'b1;      // stopped: reading begins with the oldest entry (the record is a ring)
    if (clear) begin wp <= 0; rp <= 0; end
  end
  always @(posedge clk) begin if (w) mem[wp] <= d; ramq <= mem[rp]; q <= ramq; end
endmodule
