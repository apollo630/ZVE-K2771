// Lets an external instruction set simulator (cosim.py) run its bus cycles on the simulated board.
// Commands come in through the named pipe +pipes=DIR/cmd, answers go out through DIR/rsp (one line each).
`timescale 1ns / 100ps
module cosim;
  backplane bp();
  `define CPU bp.dut.AHDS
  integer fi, fo, n; reg [7:0] c; reg [31:0] a, b, d, k; reg [15:0] r; reg [7:0] v;
  reg ack; initial ack = 1; assign bp.ACK_n = ack; assign bp.PBUSY = 1'b0; assign bp.SELECT = 1'b1;
  reg [7:0] irq_n; initial irq_n = 8'hff;
  assign bp.INT0_n = irq_n[0] ? 1'bz : 1'b0; assign bp.INT1_n = irq_n[1] ? 1'bz : 1'b0;
  assign bp.INT2_n = irq_n[2] ? 1'bz : 1'b0; assign bp.INT3_n = irq_n[3] ? 1'bz : 1'b0;
  assign bp.INT4_n = irq_n[4] ? 1'bz : 1'b0; assign bp.INT5_n = irq_n[5] ? 1'bz : 1'b0;
  assign bp.INT6_n = irq_n[6] ? 1'bz : 1'b0; assign bp.INT7_n = irq_n[7] ? 1'bz : 1'b0;

  // keyboard on the IFSS line, 9600 Bd 8N1
  localparam BIT = 104167;
  reg [7:0] ch; integer i, j;
  always @(negedge bp.loop_tx) if (bp.dut.RESET === 0) begin : uart
    #(BIT / 2) if (bp.loop_tx === 0) begin
      for (i = 0; i < 8; i = i + 1) #(BIT) ch[i] = bp.loop_tx;
      #(BIT) if (bp.loop_tx === 1) $fwrite(fo, "T %0d\n", ch);
    end
  end
  always @(negedge bp.loop_tx) if (bp.dut.RESET === 0) $fwrite(fo, "E %0d\n", $time);       // for keyboards that count edges
  reg [7:0] key; event send;
  always @(send) begin
    bp.loop_rx = 0; #(BIT);
    for (j = 0; j < 8; j = j + 1) begin bp.loop_rx = key[j]; #(BIT); end
    bp.loop_rx = 1;
  end
  event send_break; integer break_us;
  always @(send_break) begin bp.loop_rx = 0; repeat (break_us) #1000; bp.loop_rx = 1; end

  // loudspeaker signal to the front panel
  always @(bp.TONE) if (bp.dut.RESET === 0) $fwrite(fo, "S %b %0d\n", bp.TONE, $time);

  // Error scenarios: fault in the memory cell +stuck=address (bit 0 always 1), crystals with a wrong frequency (half
  // period in ps, 33908 and 50863 are right), slow memory cards (access time in ns)
  integer f;
  initial begin
    if ($value$plusargs("stuck=%h", bp.stuck_a)) bp.stuck_m = 8'h01;
    if ($value$plusargs("xtal_cpu=%d", f)) bp.dut.DLBG.half = f / 1000.0;
    if ($value$plusargs("xtal_bus=%d", f)) bp.dut.DLAW.half = f / 1000.0;
    #1 if ($value$plusargs("slave=%d", f)) bp.SLAVE_NS = f;
  end

  // Memory at the start: random contents. After power-on (+cold) the parity bits are random, too (ZPS and OPS manuals,
  // section 7.1); after a reset they fit the contents.
  wire cold = $test$plusargs("cold") != 0;
  reg [31:0] rnd;
  initial if (!$test$plusargs("clear")) begin
    #1;
    for (n = 0; n < 1048576; n = n + 1) begin rnd = $random; bp.ram[n] = rnd[7:0]; bp.pm[n] = rnd[8] & cold; end
    for (n = 0; n < 131072; n = n + 1) begin rnd = $random; bp.zram[n] = rnd[7:0]; bp.zpm[n] = rnd[8] & cold; end
  end

  string dir;
  `define PIT bp.dut.DxDS_PIT
  `define PIC bp.dut.GHDS_PIC
  `define USART bp.dut.CxDS_USART
  initial begin
    bp.zps_on = $test$plusargs("zps"); bp.kes_on = $test$plusargs("kes");
    if (!$value$plusargs("pipes=%s", dir)) dir = "build";
    fi = $fopen({dir, "/cmd"}, "r"); fo = $fopen({dir, "/rsp"}, "w");
    wait (bp.dut.RESET === 0); repeat (8) @(negedge bp.dut.CLK);
    `CPU.nmi_seen = 0;
    forever begin
      n = $fscanf(fi, " %c %h %h %h %h", c, a, b, d, k);
      if (n != 5) $finish;
      if (k != 0) `CPU.idle(k);
      case (c)
        "C": begin `CPU.cycle(a[2:0], b[19:0], b[31], d[15:0], r); end        // status, address + BHE in bit 31, data
        "A": begin `CPU.intack(v); r = v; end
        "H": begin `CPU.idle(1); `CPU.halt; `CPU.idle(8); r = 0; end
        "N": r = 0;
        "M": begin                                                             // second bus master: write, word; address; data
          `CPU.idle(1); bp.m2_get; bp.m2_cycle(a[0], b[19:0], a[1], d[15:0], r); bp.m2_free; @(negedge bp.dut.CLK);
        end
        "P":                                                                   // poke of a word without a bus cycle
          if (bp.zps_on && b[19:17] == 0) begin
            {bp.zram[b[16:0] | 17'd1], bp.zram[b[16:0]]} = d[15:0]; {bp.zpm[b[16:0] | 17'd1], bp.zpm[b[16:0]]} = 2'b00;
          end else begin
            {bp.ram[b[19:0] | 20'd1], bp.ram[b[19:0]]} = d[15:0]; {bp.pm[b[19:0] | 20'd1], bp.pm[b[19:0]]} = 2'b00;
          end
        "I": begin bp.ior[b[7:0]] = d[7:0]; end
        "L": begin irq_n = ~b[7:0]; r = 0; end                                 // /INTn lines of the system bus
        "K": begin key = b[7:0]; -> send; r = 0; end                           // key pressed
        "B": begin break_us = b; -> send_break; r = 0; end                     // BREAK key, time in us
        "V":                                                                   // registers of the peripheral chips
          $fwrite(fo, "V %h %h %h %h %h %h %h %h %h %h %h\n", `USART.mode, `USART.cmd, {1'b1, bp.dut.EDDS.ctl},
                  {2'd0, `PIT.c0.rw, `PIT.c0.m, 1'b0}, {2'd1, `PIT.c1.rw, `PIT.c1.m, 1'b0}, {2'd2, `PIT.c2.rw, `PIT.c2.m, 1'b0},
                  `PIT.c2.cr, `PIC.icw1, `PIC.icw2, `PIC.icw4, `PIC.imr);
      endcase
      if (c != "P" && c != "I" && c != "V") begin
        $fwrite(fo, "R %h %0d %b %b %0d\n", r, `CPU.tw, `CPU.p18, `CPU.nmi_seen, $time);
        `CPU.nmi_seen = 0;
      end
      if (c != "P" && c != "I") $fflush(fo);
    end
  end
endmodule
