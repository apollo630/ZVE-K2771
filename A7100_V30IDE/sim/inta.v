// One interrupt acknowledge at a chosen CPU clock, see README.md. Built by run_inta.py, which adapts the models of original/sim.
`timescale 1ns / 100ps
`define CPU bp.dut.AHDS
module tests;
  real P = 203.45;                       // period of the CPU clock in ns, 50 % duty cycle like the D71011
  integer fix = 0;                       // 1 = with the two inverters of the INTA glitch fix
  integer casc = 0;                      // 0 = PIC alone (ACT), 1 = cascade mode with a slave PIC at IR3 (ASP)
  reg [1:0] pullup89 = 0;                // pull-up resistors: bit 0 at AD8, bit 1 at AD9
  integer ide = 0;                       // IDE decoder: 0 = none, 1 = earlier version (/ADV-IO-ADR), 2 = present version (strobes)
  reg [1:0] e = 0;                       // AD12-AD15 float at E: bit 0 in the first, bit 1 in the second INTA cycle
  integer ad14low = 0;                  // 1 = 1.5 kOhm from AD14 to GND
  reg [15:0] dd = 0;                     // level of the idle IDE data lines
  initial begin
    if ($value$plusargs("P=%f", P)); if ($value$plusargs("fix=%d", fix));
    if ($value$plusargs("casc=%d", casc)); if ($value$plusargs("pullup=%b", pullup89));
    if ($value$plusargs("ide=%d", ide)); if ($value$plusargs("e=%b", e));
    if ($value$plusargs("ad14low=%d", ad14low)); if ($value$plusargs("dd=%h", dd));
  end
  backplane bp();
  bufif1 (pull0, pull1) (bp.dut.AD8, 1'b1, pullup89[0]);
  bufif1 (pull0, pull1) (bp.dut.AD9, 1'b1, pullup89[1]);
  integer n = 0;                         // INTA cycles so far
  reg [1:0] hit = 0;                     // false IDE accesses: bit 0 in the first, bit 1 in the second INTA cycle
  always @(negedge bp.dut.LBC_INTA_n) begin if (n < 2) hit[n] = bp.dut.IDEVALID; n = n + 1; end
  always @(`CPU.s) if (`CPU.s == 0 && n < 2 && e[n]) `CPU.keep[15:12] = ad14low ? 4'hA : 4'hE;
  reg [7:0] v; reg [2:0] slave; reg [15:0] r;
  always @(negedge bp.dut.ALE) #20 slave = bp.ab[10:8];   // cascade address in the address latch
  task out(input [19:0] a, input [15:0] d); begin `CPU.write(1, a, 0, d); `CPU.idle(8); end endtask
  initial begin
    #60000 `CPU.idle(4);
    out(20'h000C0, casc ? 16'h15 : 16'h17); out(20'h000C2, 16'h20);        // ICW1, ICW2 as in the ROM: vectors 20H-27H
    if (casc) out(20'h000C2, 16'h08);                                      // ICW3: slave at IR3
    out(20'h000C2, 16'h1D); out(20'h000C2, 16'h00);                        // ICW4, mask
    if (ide) begin                                                         // the decoder must answer a real IDE access
      `CPU.read(1, 20'h0E010, 1, r); `CPU.idle(8);
      if (r !== dd) $display("IDE read: %h instead of %h, wait states %0d", r, dd, `CPU.tw);
    end
    bp.bv_on = casc; bp.bv_id = 3; bp.bv_vec = 8'h5C;
    force bp.dut.IRQ3 = 1'b0; `CPU.idle(20); force bp.dut.IRQ3 = 1'b1; `CPU.idle(20);
    `CPU.write(0, 20'h20FFE, 1, 16'h0000); `CPU.idle(1);
    `CPU.intack(v);
    if (ide) $display("vector %h, wait states %0d/%0d, false IDE access in the first/second cycle: %b/%b", v, `CPU.tw1, `CPU.tw, hit[0], hit[1]);
    else $display("vector %h, wait states %0d/%0d, slave address %0d", v, `CPU.tw1, `CPU.tw, slave);
    $finish(0);
  end
  initial #30_000_000 begin $display("no end"); $finish(0); end
endmodule
