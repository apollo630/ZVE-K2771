// Tests of the FPGA through its real protocol: the Raspberry Pi model of socket.v sends all orders over the GPIO lines, the
// card sits in the ZVE of ../../../original/sim, a second bus master plays the KES. Started by link.sh, +part=1..7.
`timescale 1ns / 100ps
module tests;
  backplane bp();
  `define CPU bp.dut.AHDS
  `define F bp.dut.AHDS.fpga
  localparam INTA = 3'd0, IOR = 3'd1, IOW = 3'd2, HALT = 3'd3, FETCH = 3'd4, MEMR = 3'd5, MEMW = 3'd6;
  localparam OK = 3'd0, NOCARD = 3'd1, NOBUS = 3'd2, NOINT = 3'd3, LOST = 3'd4, REFUSED = 3'd5;
  integer pass, fail; initial begin pass = 0; fail = 0; end
  task check(input ok, input [8*90-1:0] msg);
    if (ok === 1'b1) pass = pass + 1; else begin fail = fail + 1; $display("  FAIL %0t %0s", $time, msg); end
  endtask
  task title(input [8*90-1:0] t); $display("%0t us  %0s", $time / 1000, t); endtask
  reg [7:0] irq_n; initial irq_n = 8'hff;
  assign bp.INT0_n = irq_n[0] ? 1'bz : 1'b0; assign bp.INT1_n = irq_n[1] ? 1'bz : 1'b0;
  assign bp.INT3_n = irq_n[3] ? 1'bz : 1'b0; assign bp.INT5_n = irq_n[5] ? 1'bz : 1'b0; assign bp.INT7_n = irq_n[7] ? 1'bz : 1'b0;
  reg [15:0] r, w, q; reg [7:0] v; integer i, j, k, n, e; time t0, t1, t2; reg [19:0] a; reg wd;
  reg [7:0] rom [0:32767]; integer fd;

  // what the emulator does: an order that was lost by a reset is shown to it, all others bring their result
  task order(input [2:0] kd, input wide, input [19:0] ad, input [15:0] d, output [15:0] res); `CPU.run(kd, wide, ad, d, res); endtask
  task outp(input [19:0] ad, input [7:0] d); order(IOW, 0, ad, d, q); endtask
  task start_up; begin wait (bp.dut.RESET === 0); #3000; order(FETCH, 1, 20'hFFFF0, 0, r); bp.watch = 1; check(`CPU.lastcode == OK, "first order after the reset"); end endtask

  // ---------------------------------------------------------------- 1: orders in any sequence, compared with a copy of the memory
  reg [7:0] cm [0:262143]; reg [7:0] cio [0:255];
  task t_random(input integer count);
    integer busy0;
    begin
      title("Orders in any sequence: memory, EPROM, system bus ports, local ports");
      for (i = 0; i < 262144; i = i + 1) cm[i] = 0; for (i = 0; i < 256; i = i + 1) cio[i] = 0;
      outp(20'hCE, 8'h80); outp(20'hC8, 8'h00);
      e = 0; t0 = $time;
      for (i = 0; i < count; i = i + 1) begin
        k = $urandom % 8; wd = $urandom; w = $urandom; a = $urandom;
        if ($urandom % 4 == 0) #($urandom % 1500);
        case (k)
          0, 1: begin a = {2'b00, 4'h0, a[13:0]}; if (wd) a[0] = 0; order(MEMW, wd, a, w, r); cm[a] = w[7:0]; if (wd) cm[a | 1] = w[15:8]; end
          2, 3: begin a = {2'b00, 4'h0, a[13:0]}; if (wd) a[0] = 0; order(MEMR, wd, a, 0, r);
                 if (r !== {wd ? cm[a | 1] : 8'h00, cm[a]}) begin e = e + 1; if (e < 5) $display("  memory %h: %h, expected %h%h", a, r, cm[a | 1], cm[a]); end end
          4: begin a = {5'h1F, a[14:0]}; if (wd) a[0] = 0; order(wd ? FETCH : MEMR, wd, a, 0, r);
                 if (r !== {wd ? rom[a[14:0] | 1] : 8'h00, rom[a[14:0]]}) begin e = e + 1; if (e < 5) $display("  EPROM %h: %h", a, r); end end
          5: begin a = {12'h002, a[7:0]}; if (wd) a[0] = 0; order(IOW, wd, a, w, r); cio[a[7:0]] = w[7:0]; if (wd) cio[a[7:0] | 1] = w[15:8]; end
          6: begin a = {12'h002, a[7:0]}; if (wd) a[0] = 0; order(IOR, wd, a, 0, r);
                 if (r !== {wd ? cio[a[7:0] | 1] : 8'h00, cio[a[7:0]]}) begin e = e + 1; if (e < 5) $display("  port %h: %h", a, r); end end
          7: begin outp(20'hC8, w[7:0]); order(IOR, 0, 20'hC8, 0, r); if (r !== {8'h00, w[7:0]}) begin e = e + 1; if (e < 5) $display("  port C8: %h, expected %h", r, w[7:0]); end end
        endcase
        if (`CPU.lastcode != OK) begin e = e + 1; if (e < 5) $display("  result code %0d, kind %0d, address %h", `CPU.lastcode, k, a); end
      end
      check(e == 0, "every order has the right data and the result OK");
      $display("  %0d orders, %0d ns on average", count, ($time - t0) / count);
      // fastest sequence of one kind
      t0 = $time; for (i = 0; i < 50; i = i + 1) order(IOR, 0, 20'h200, 0, r); $display("  port on the system bus %0d ns per read", ($time - t0) / 50);
      t0 = $time; for (i = 0; i < 50; i = i + 1) order(FETCH, 1, 20'hF8000 + 2 * i, 0, r); $display("  EPROM %0d ns per word", ($time - t0) / 50);
      t0 = $time; for (i = 0; i < 50; i = i + 1) order(IOR, 0, 20'hCA, 0, r); $display("  port of the PPI %0d ns per read", ($time - t0) / 50);
    end
  endtask

  // ---------------------------------------------------------------- 2: results, reset, registration, loss of the emulator
  reg at; reg [15:0] st;
  task status(output [15:0] s); begin `CPU.pr(0, s, at); end endtask
  task by_hand; begin `CPU.stop_link = 1; #2000; end endtask                       // the test drives the link itself
  task init_lo(input integer ns); begin bp.por = 1; #(ns) bp.por = 0; end endtask
  task t_results;
    begin
      title("Results, overrun, settings");
      order(MEMW, 1, 20'hF8000, 16'h1234, r); check(`CPU.lastcode == REFUSED, "write to the EPROM range is refused");
      t0 = $time; order(MEMR, 0, 20'h90000, 0, r); $display("  no card at 90000: %0d us, data %h, code %0d", ($time - t0) / 1000, r, `CPU.lastcode);
      check(`CPU.lastcode == NOCARD && r == 0, "memory address without a card: time-out is reported");
      order(IOR, 0, 20'h00300, 0, r); check(`CPU.lastcode == NOCARD && r == 0, "port without a card: time-out with strobe is reported");
      order(IOR, 0, 20'h00200, 0, r); check(`CPU.lastcode == OK, "next cycle is normal");
      force bp.CTIME_n = 1'b0;                                                       // no time-out of the ZVE: the card reports it after 20 ms
      fork order(MEMR, 0, 20'h90000, 0, r);
        begin #20000 `F.cpu.len = 18'd196580; #20000 by_hand; status(st); check(st[12] && st[9] && !st[1], "READY missing for 20 ms is reported"); `CPU.stop_link = 0; #5000 bp.force_xack(1); end
      join
      bp.force_xack(0); release bp.CTIME_n; #5000;
      // cycle that never gets the bus: the KES holds it for longer than the time-out of the ZVE
      n = `CPU.retries; `F.pi.mode[1] = 0;
      bp.m2_get; fork order(IOW, 0, 20'h00210, 8'h77, r); #(13_000_000) bp.m2_free; join
      check(`CPU.retries == n + 1 && `CPU.lastcode == OK && bp.ior[8'h10] == 8'h77, "cycle that ended without the bus is repeated, nothing is lost (rule 3)");
      by_hand;
      `CPU.pw(0, {FETCH, 1'b1, 4'hA, 8'h0F}); `CPU.pw(0, 16'h8000);
      `CPU.pw(0, {FETCH, 1'b1, 4'hA, 8'h0F});                                       // the first one still runs
      #3000 status(st); check(st[10] && st[1], "second order during a cycle is thrown away and reported");
      `CPU.pw(3, 16'h0008); status(st); check(!st[10], "overrun can be cleared");
      `CPU.pw(0, 16'h1234); status(st); check(st[10], "order word without the check pattern is reported"); `CPU.pw(3, 16'h0018);
      `CPU.pw(3, 16'h5000); `CPU.pr(3, r, at); check(r == 16'hA701, "identification of the FPGA"); `CPU.pr_end;
      `CPU.pw(3, 16'h2123); `CPU.pw(3, 16'h1005); `CPU.pw(3, 16'h5003); `CPU.pr(3, r, at); check(r == {3'd0, 4'h5, 9'h123}, "settings can be read back"); `CPU.pr_end;
      `CPU.pw(3, 16'h2000); `CPU.pw(3, 16'h1001);
      `CPU.stop_link = 0; #5000;
    end
  endtask
  task t_reset;
    begin
      title("RESET of the ZVE during orders");
      // an order on its way is lost, and so are all orders that are sent before the emulator knows about the reset
      fork order(MEMR, 0, 20'h90000, 0, r); #20000 init_lo(30000); join
      check(`CPU.lastcode == LOST, "cycle cut off by RESET");
      wait (bp.dut.RESET === 0); #5000 check(`CPU.seen_reset, "the emulator sees the RESET"); `CPU.seen_reset = 0;
      order(FETCH, 1, 20'hFFFF0, 0, r); check(`CPU.lastcode == OK && r[7:0] == rom[15'h7FF0], "cycles go on after RESET");
      by_hand; init_lo(5000); wait (bp.dut.RESET === 0); #8000;
      `CPU.pw(0, {FETCH, 1'b1, 4'hA, 8'h0F}); `CPU.pw(0, 16'h8000); #3000;
      status(st); check(st[1] && st[8:6] == LOST && st[5] && !st[4], "order from before the RESET was noticed is not carried out");
      `CPU.pr(2, r, at); `CPU.pr_end; `CPU.pw(3, 16'h0002);
      `CPU.pw(0, {FETCH, 1'b1, 4'hA, 8'h0F}); `CPU.pw(0, 16'h8000); #3000; status(st); check(st[1] && st[8:6] == OK, "after the acknowledge it is");
      `CPU.pr(2, r, at); check(r == {rom[1], rom[0]}, "data"); `CPU.pr_end;
      // all drivers of the socket are off during RESET
      bp.por = 1; #1000 check(`F.cpu_oe_n === 1 && `F.ad_dir === 0, "drivers off"); bp.por = 0; wait (bp.dut.RESET === 0); #5000;
      `CPU.stop_link = 0; #5000;
      // soft reset by the emulator
      `CPU.seen_reset = 0; `CPU.setting(16'h0004); #2000 check(bp.INIT_n === 0, "the card pulls /INIT"); t0 = $time; wait (bp.INIT_n === 1); t1 = $time;
      $display("  /INIT Low for %0d ms (time base 1 ms = %0d us)", (t1 - t0) / `MS_US / 1000, `MS_US);
      wait (bp.dut.RESET === 0); #5000; check(`CPU.seen_reset, "RESET after /INIT"); order(FETCH, 1, 20'hFFFF0, 0, r); check(`CPU.lastcode == OK, "goes on");
    end
  endtask
  integer fetches, halts; initial begin fetches = 0; halts = 0; end
  always @(posedge `F.done) if (`F.own) begin if (`F.kind == FETCH) fetches = fetches + 1; if (`F.kind == HALT) halts = halts + 1; end
  reg led_run; initial led_run = 0;                                                  // model of the RUN LED: 1 = green
  always @(negedge bp.dut.CLK) if (bp.dut.S2_n !== 1 || bp.dut.S1_n !== 1 || bp.dut.S0_n !== 1) led_run <= ({bp.dut.S2_n, bp.dut.S1_n, bp.dut.S0_n} != 3'd3);
  integer toggles; initial toggles = 0; always @(led_run) toggles = toggles + 1;
  task rate(output integer t); begin toggles = 0; #(2000.0 * 1000 * `MS_US) t = toggles; end endtask  // in two seconds of the time base
  task t_registration;
    begin
      title("Registration, sign-off, missing sign of life, light signals");
      by_hand;
      `CPU.pw(2, 16'hBE00); #1000 check(!`F.reg_ok, "sign-off"); `CPU.bus_in; `CPU.prd_n = 0; #200 check(`CPU.pd === 16'hzzzz, "FPGA does not drive the lines of the Raspberry Pi"); `CPU.prd_n = 1;
      rate(n); $display("  restart: RUN LED changes %0d times in 2 s", n); check(n == 4, "RUN LED flashes slowly while Linux starts");
      // anything on the lines while bank 1 has no supply or Linux uses the pins: 20000 random states
      for (i = 0; i < 20000; i = i + 1) begin `CPU.pdrive = 1; `CPU.pout = $urandom; `CPU.pa = $urandom; `CPU.pwr_n = $urandom; `CPU.prd_n = 1; #30; end
      `CPU.pwr_n = 1; `CPU.pdrive = 0; #100 check(!`F.reg_ok, "random signals do not register");
      `CPU.pw(2, 16'h5A37); `CPU.pw(2, 16'hC8A1); `CPU.pw(2, 16'h7100); `CPU.pw(2, 16'h3E96); `CPU.pw(2, 16'h7100); #200 check(!`F.reg_ok, "wrong order of the words does not register");
      `CPU.signon; #200 check(`F.reg_ok, "registration"); #100000;
      `CPU.pw(2, 16'hBE01); rate(n); $display("  update: %0d changes in 2 s", n); check(n >= 15 && n <= 17, "fast flashing during an update");
      `CPU.signon; halts = 0; #(3000 * `MS_US) check(`F.reg_ok, "registered again");
      #(260_000.0 * `MS_US) check(!`F.reg_ok, "no sign of life for 250 ms: the emulator counts as lost");
      #(100_000.0 * `MS_US); check(halts == 1 && led_run == 0, "one HALT, RUN LED steady red"); rate(n); check(n == 0, "no flashing");
      `CPU.signon; `CPU.pw(2, 16'hBE02); #(200_000.0 * `MS_US); check(`CPU.wake === 1, "halted");
      init_lo(5000); #(2000 * `MS_US) check(`CPU.wake === 0, "RESET wakes a halted Raspberry Pi"); #(110_000.0 * `MS_US) check(`CPU.wake === 1, "pulse of 100 ms");
      `CPU.signon; wait (bp.dut.RESET === 0); #2000;
      // loss of the emulator while the KES waits for the memory (rule 8)
      `CPU.pw(3, 16'h1003); `CPU.pw(3, 16'h20C0);
      fork
        begin : kes bp.m2_get; bp.m2_cycle(0, 20'h12345, 0, 0, q); end
        begin wait (bp.INIT_n === 0); t1 = $time; #1000 disable kes; bp.m2_cmd = 0; bp.m2_own = 0; bp.m2_want = 0; #3000 check(bp.XACK_n === 1, "no /XACK left"); wait (bp.INIT_n === 1); end
      join
      check(`F.fault && !`F.reg_ok, "open answer without an emulator: fault, the card resets the machine");
      $display("  /INIT for %0d ms", ($time - t1) / `MS_US / 1000);
      n = bp.sb_cycles; bp.m2_get; bp.m2_cmd = 1; #20000 check(bp.XACK_n === 1, "the memory does not answer any more"); bp.m2_cmd = 0; bp.m2_free;
      `CPU.stop_link = 0; #20000; check(`F.reg_ok && !`F.fault, "registration clears the fault");
      wait (bp.dut.RESET === 0); #5000; order(FETCH, 1, 20'hFFFF0, 0, r); check(`CPU.lastcode == OK, "goes on");
    end
  endtask

  // ---------------------------------------------------------------- 3: interrupts, NMI, HALT, minimum distances
  task t_interrupts;
    begin
      title("Interrupts, NMI, HALT");
      outp(20'hC0, 8'h13); outp(20'hC2, 8'h20); outp(20'hC2, 8'h0D); outp(20'hC2, 8'h00);
      order(INTA, 0, 0, 0, r); check(`CPU.lastcode == NOINT, "no acknowledge without INTR");
      for (i = 1; i < 8; i = i + 2) begin
        irq_n[i] = 0; #3000 check(`CPU.pi_intr, "the emulator sees INTR");
        order(INTA, 0, 0, 0, r); check(`CPU.lastcode == OK && r == 16'h20 + (i == 1 ? 0 : i), "vector"); irq_n[i] = 1; #1000;
        outp(20'hC0, 8'h20); #3000 check(!`CPU.pi_intr, "INTR ends with the EOI");
      end
      // INTR disappears between the look at the status and the order: no acknowledge with a wrong vector
      irq_n[3] = 0; #3000 order(HALT, 0, 0, 0, r); check(`CPU.lastcode == OK, "HALT"); order(INTA, 0, 0, 0, r); check(r == 16'h23, "INTA after HALT"); irq_n[3] = 1;
      outp(20'hC0, 8'h20);
      outp(20'hCE, 8'h0F); `CPU.nmi_seen = 0;
      irq_n[0] = 0; #1500 irq_n[0] = 1; #2000 check(`CPU.nmi_seen, "short NMI is stored");
      `CPU.nmi_seen = 0; #5000 check(!`CPU.nmi_seen, "one NMI per edge");
      irq_n[0] = 0; #20000 check(`CPU.nmi_seen, "NMI that stays"); `CPU.nmi_seen = 0; #5000 check(!`CPU.nmi_seen, "only once"); irq_n[0] = 1;
      order(HALT, 0, 0, 0, r); #2000 check(led_run == 0, "HALT: RUN LED red"); order(FETCH, 1, 20'hF8000, 0, r); #2000 check(led_run == 1, "one fetch: green again");
    end
  endtask
  // time between the end of a command and the start of the next one at the same chip
  wire [3:0] cs = ~{bp.dut.CS8251_n, bp.dut.CS8253_n, bp.dut.CS8255_n, bp.dut.CS8259_n}; wire rdc = ~bp.dut.IO_RD_n, wrc = ~bp.dut.IO_WT_n;
  wire [3:0] act = cs & {4{rdc | wrc}} | {3'b000, ~bp.dut.LB_INTA_n}; time tend [0:3]; integer gap [0:3]; integer gsw, gsd; time tsw, tsd; genvar g;
  initial begin for (n = 0; n < 4; n = n + 1) begin tend[n] = 0; gap[n] = 1000000; end gsw = 1000000; gsd = 1000000; tsw = 0; tsd = 0; end
  generate for (g = 0; g < 4; g = g + 1) begin : gaps
    always @(negedge act[g]) tend[g] = $time;
    always @(posedge act[g]) if (bp.watch && tend[g] != 0 && !(g == 0 && bp.dut.LB_INTA_n === 0) && $time - tend[g] < gap[g]) gap[g] = $time - tend[g];
  end endgenerate
  reg ser_w, ser_d; always @(posedge act[3]) begin
    #30 if (wrc && tsw != 0 && $time - tsw < gsw) gsw = $time - tsw;
    if (rdc && bp.AB1 && tsd != 0 && $time - tsd < gsd) gsd = $time - tsd;
    ser_w = wrc; ser_d = !bp.AB1;
  end
  always @(negedge act[3]) begin if (ser_w) tsw = $time; if (ser_d) tsd = $time; end
  task t_distances;
    begin
      title("Minimum distances at the chips of the ZVE");
      outp(20'hDA, 8'h4E); outp(20'hDA, 8'h27); outp(20'hD6, 8'hB6); outp(20'hD4, 8'h10); outp(20'hD4, 8'h00);
      for (i = 0; i < 250; i = i + 1) begin
        a = 20'hC0 + 2 * ($urandom % 16); if (a[4:3] == 2'b10 && a[2:1] == 2'b11) a = 20'hD4;
        if ($urandom % 2) order(IOR, 0, a, 0, r); else outp(a == 20'hCE ? 20'hC8 : a == 20'hDA ? 20'hD8 : a[4:3] == 0 ? 20'hC2 : a, $urandom);
        if (i % 16 == 0) begin outp(20'hD8, 8'h55); order(IOR, 0, 20'hDA, 0, r); outp(20'hDA, 8'h27); outp(20'hDA, 8'h27); end
      end
      $display("  PIC %0d, PPI %0d, PIT %0d, USART %0d, USART write to write %0d, data to status %0d ns", gap[0], gap[1], gap[2], gap[3], gsw, gsd);
      check(gap[0] >= 1000 && gap[1] >= 1000 && gap[2] >= 1000 && gap[3] >= 1000, "1 us at every chip");
      check(gsw >= 4000 && gsd >= 12000, "4 us after a write, 12 us from data to status at the USART");
      check(gap[0] < 1700 && gap[1] < 1700 && gap[2] < 1700, "not much longer than needed");
    end
  endtask

  // ---------------------------------------------------------------- 4: memory and ports at X1, together with the CPU
  integer wait_sum, wait_n, wait_max, EXTRA; time tcmd; initial EXTRA = 850;        // 4096 bytes take 5.6 ms when the memory needs 200 ns (A3)
  always @(negedge bp.MRDC_n or negedge bp.MWTC_n) if (bp.m2_own) begin tcmd = $time; @(negedge bp.XACK_n) begin wait_sum = wait_sum + $time - tcmd; wait_n = wait_n + 1; if ($time - tcmd > wait_max) wait_max = $time - tcmd; end end
  task clear_times; begin wait_sum = 0; wait_n = 0; wait_max = 0; end endtask
  task show_times(input [8*40-1:0] s); $display("  %0s: answer after %0d ns on average, %0d at most, %0d cycles", s, wait_n ? wait_sum / wait_n : 0, wait_max, wait_n); endtask
  task t_x1;
    begin
      title("Memory and ports on the system bus: bytes, words, limits");
      `CPU.setting(16'h1006); `CPU.setting(16'h2040);                                // memory and ports on, 40 * 4 KByte = 256 KByte
      for (i = 0; i < 1048576; i = i + 1) `CPU.mem[i] = i ^ (i >> 8) ^ (i >> 13);
      #10000 bp.m2_get; e = 0;
      clear_times;
      for (i = 0; i < 400; i = i + 1) begin
        a = $urandom; a = {2'b00, 6'h00, a[11:0]}; if (i[6]) a = (i & 255) + 20'h1FF80; wd = ($urandom % 3 == 0); if (wd) a[0] = 0; w = $urandom;
        if ($urandom % 2) begin
          bp.m2_cycle(1, a, wd, w, q);
          bp.m2_cycle(0, a, wd, 0, r); if (r !== (wd ? w : {8'h00, w[7:0]})) begin e = e + 1; if (e < 5) $display("  %h: %h after write of %h", a, r, w); end
        end else begin
          bp.m2_cycle(0, a, wd, 0, r); if (r !== {wd ? `CPU.mem[a | 1] : 8'h00, `CPU.mem[a]}) begin e = e + 1; if (e < 5) $display("  %h: %h, expected %h", a, r, `CPU.mem[a]); end
        end
      end
      check(e == 0, "bytes and words, random and ascending"); show_times("single accesses");
      bp.m2_a = 20'h40000; #100 bp.m2_cmd = 1; #5000 check(bp.XACK_n === 1, "no answer above the end of the RAM"); bp.m2_cmd = 0; #200;
      // ports E000-EFFF
      fork begin @(`CPU.io_seen); check(`CPU.io_wr && `CPU.io_port == 16'hE132 && `CPU.io_val == 16'h005A, "port write of another master"); end
        begin bp.m2_a = 20'h0E132; bp.m2_d = 16'h5A; bp.m2_bhe = 0; bp.m2_de = 1; #100 bp.m2_cmd = 4'b1000; wait (bp.XACK_n === 0); #60 bp.m2_cmd = 0; #60 bp.m2_de = 0; wait (bp.XACK_n === 1); #3000; end join
      `CPU.io_ans = 16'h00C3; bp.m2_a = 20'h0E133; #100 bp.m2_cmd = 4'b0100; wait (bp.XACK_n === 0); #60 check(bp.sd[7:0] == 8'hC3, "port read of another master"); bp.m2_cmd = 0; #200;
      bp.m2_a = 20'h00100; #100 bp.m2_cmd = 4'b0100; #4000 check(bp.XACK_n === 1, "other ports are not answered"); bp.m2_cmd = 0; #200;
      bp.m2_free;
      // interrupt outputs and slow lines
      `CPU.setting(16'h3022); #3000 check(bp.INT1_n === 0 && bp.INT5_n === 0 && bp.INT3_n === 1 && bp.INT7_n === 1, "the card pulls /INT1 and /INT5");
      `CPU.setting(16'h3000); #3000 check(bp.INT1_n === 1 && bp.INT5_n === 1, "and releases them");
      irq_n = 8'b01110111; #4000 check(`F.slow[7:0] == 8'b01110111, "/INT0-7 can be read"); irq_n = 8'hff;
      // the same value again and again (semaphore): always the present one
      bp.m2_get; e = 0; for (i = 0; i < 60; i = i + 1) begin `CPU.mem[20'h2000] = i; bp.m2_cycle(0, 20'h2000, 0, 0, r); if (r !== i) e = e + 1; end
      check(e == 0, "polled byte is never old");
      // reading ahead is dropped by a write in between and by a gap
      for (i = 0; i < 60; i = i + 1) bp.m2_cycle(0, 20'h3000 + i, 0, 0, r);
      bp.m2_cycle(1, 20'h3000 + 60, 0, 8'hAA, q); bp.m2_cycle(0, 20'h3000 + 60, 0, 0, r); check(r == 16'h00AA, "write ends reading ahead");
      bp.m2_free;
    end
  endtask
  // block of the KES, byte by byte, while the CPU thread works on
  reg kes_busy; integer kes_err; initial kes_busy = 0;
  task block(input we, input [19:0] base, input integer len, input integer share);   // share = 1: gives the bus away after every byte
    reg [15:0] bq; integer bi;
    begin
      kes_busy = 1; bp.m2_get; 
      for (bi = 0; bi < len; bi = bi + 1) begin
        bp.m2_cycle(we, base + bi, 0, (bi * 7 + base[15:8]) & 8'hff, bq); if (!we && bq !== ((bi * 7 + base[15:8]) & 8'hff)) kes_err = kes_err + 1;
        if (share) begin bp.m2_free; #(EXTRA - 500); bp.m2_get; end else #(EXTRA);
      end
      bp.m2_free; kes_busy = 0;
    end
  endtask
  task work; begin n = 0; while (kes_busy) begin
      case ($urandom % 4)
        0: begin order(IOW, 0, 20'h220, n, r); order(IOR, 0, 20'h220, 0, r); if (r !== (n & 255)) e = e + 1; end
        1: begin order(FETCH, 1, 20'hF8000 + 2 * (n % 64), 0, r); if (r !== {rom[2 * (n % 64) + 1], rom[2 * (n % 64)]}) e = e + 1; end
        2: begin outp(20'hC8, n); order(IOR, 0, 20'hC8, 0, r); if (r !== (n & 255)) e = e + 1; end
        3: #($urandom % 3000);
      endcase
      if (`CPU.lastcode != OK) e = e + 1; n = n + 1; end end endtask
  task run_block(input we, input [19:0] base, input integer len, input integer share, input [8*40-1:0] s);
    begin
      e = 0; kes_err = 0; clear_times; kes_busy = 1;
      if (!we) for (i = 0; i < len; i = i + 1) `CPU.mem[base + i] = i * 7 + base[15:8];
      t0 = $time;
      fork begin block(we, base, len, share); t1 = $time; end work; join
      show_times(s); $display("    %0d bytes in %0d us, %0d orders of the CPU at the same time", len, (t1 - t0) / 1000, n);
      #20000; if (we) for (i = 0; i < len; i = i + 1) if (`CPU.mem[base + i] !== ((i * 7 + base[15:8]) & 8'hff)) kes_err = kes_err + 1;
      check(kes_err == 0, "all bytes of the KES are right"); check(e == 0, "all orders of the CPU are right");
      check(wait_sum / wait_n <= (share ? 1000 : 600), "at most 600 ns on average while the KES keeps the bus, else 1 us (rule 2)");
    end
  endtask
  task t_dma;
    begin
      title("Blocks of the KES together with cycles of the CPU");
      outp(20'hCE, 8'h80); `CPU.setting(16'h1007); `CPU.setting(16'h2040);
      run_block(1, 20'h04100, 1024, 0, "write, bus held"); run_block(0, 20'h05200, 1024, 0, "read, bus held");
      run_block(1, 20'h06300, 300, 1, "write, bus given away"); run_block(0, 20'h07400, 300, 1, "read, bus given away");
      `CPU.jitter = 60000; run_block(1, 20'h08500, 700, 0, "write, Linux interrupts"); run_block(0, 20'h09600, 700, 0, "read, Linux interrupts"); `CPU.jitter = 0;
      check(`CPU.retries == 0, "no cycle had to be repeated");
    end
  endtask
  // rule 4: what the KES has written is there before its interrupt is visible
  reg [7:0] seen; integer early;
  always @(posedge `CPU.pi_intr) begin seen = `CPU.mem[20'h0A000]; if (seen !== v) early = early + 1; end
  task t_order;
    begin
      title("Order of writes and interrupt (rule 4), full queue, stop of Linux");
      outp(20'hC0, 8'h13); outp(20'hC2, 8'h20); outp(20'hC2, 8'h0D); outp(20'hC2, 8'h00); early = 0;
      `CPU.setting(16'h1007); `CPU.setting(16'h2040); `CPU.jitter = 20000; EXTRA = 100;
      for (j = 0; j < 12; j = j + 1) begin
        v = j + 1; bp.m2_get; for (i = 0; i < 60; i = i + 1) bp.m2_cycle(1, 20'h0A001 + i, 0, j, q); bp.m2_cycle(1, 20'h0A000, 0, v, q); irq_n[5] = 0; bp.m2_free;
        wait (`CPU.pi_intr); order(INTA, 0, 0, 0, r); check(r == 16'h25 && `CPU.mem[20'h0A000] == v, "interrupt after the data"); irq_n[5] = 1; outp(20'hC0, 8'h20); #2000;
      end
      check(early == 0, "INTR never overtakes a write");
      // Linux stops for 400 us while the KES writes at full speed: the queue fills, then the KES has to wait, nothing is lost
      `CPU.jitter = 0; `CPU.stop_link = 1; clear_times; kes_err = 0;
      fork block(1, 20'h10000, 750, 0); #350000 `CPU.stop_link = 0; join
      #20000 for (i = 0; i < 750; i = i + 1) if (`CPU.mem[20'h10000 + i] !== ((i * 7) & 8'hff)) kes_err = kes_err + 1;
      show_times("stop of 350 us"); check(kes_err == 0, "nothing is lost when the queue is full");
    end
  endtask

  integer part;
  initial begin
    $timeformat(-9, 0, " ns", 12);
    fd = $fopen(`ROM_ALL, "rb"); n = $fread(rom, fd); $fclose(fd);
    if (!$value$plusargs("part=%d", part)) part = 1;
    start_up;
    case (part)
      1: begin if (!$value$plusargs("orders=%d", n)) n = 1500; t_random(n); end
      2: begin t_results; t_reset; end
      3: t_registration;
      4: begin t_interrupts; t_distances; end
      5: t_x1;
      6: t_dma;
      7: t_order;
    endcase
    check(bp.contention == 0, "no bus fights"); check(bp.logic_errors == 0, "no forbidden signal combinations"); check(bp.sb_errors == 0, "system bus set-up times");
    $display("part %0d: %0d checks passed, %0d failed, %0d orders", part, pass, fail, `CPU.cycles);
    $finish;
  end
  initial begin #200_000_000 $display("FAIL simulation timed out"); $finish; end
endmodule
