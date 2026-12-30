// One example of every bus cycle of the card, with the wiring of the A7100 and without ZPS. Prints a table of the times and
// writes all changes of the signals to +dir=DIR/<name>.txt, from which diagrams.py makes the pictures of ../bus-cycles.md.
`timescale 1ns / 100ps
module cycles;
  backplane bp();
  `define D bp.dut
  `define CPU bp.dut.AHDS
  reg [15:0] r; reg [7:0] v; integer f; reg log; time t0; string dir;
  reg [7:0] irq_n; initial irq_n = 8'hff;
  assign bp.INT3_n = irq_n[3] ? 1'bz : 1'b0; assign bp.INT7_n = irq_n[7] ? 1'bz : 1'b0;

  // ---- measuring of one cycle: T1 starts with the first falling edge of CLK after the status has become active
  wire act = {`D.S2_n, `D.S1_n, `D.S0_n} != 3'b111;
  time c0, c1, t1; reg w1;
  wire sb = !(`D.MRDC_n & `D.MWTC_n & `D.IORC_n & `D.IOWC_n & bp.INTA_n) && (`D.SB_AEN_n === 1'b0);
  wire cmd = !(`D.IO_RD_n & `D.IO_WT_n & `D.LBC_INTA_n & `D.PCS0_n & `D.PCS1_n);
  reg x1; initial x1 = 0; wire any = x1 ? sb : cmd;                    // x1: commands on the system bus, otherwise on the ZVE
  initial begin log = 0; w1 = 0; c0 = 0; c1 = 0; t1 = 0; end
  always @(posedge act) w1 = 1;
  always @(posedge `D.CLK) if (w1) begin w1 = 0; t1 = $time - 136; end
  always @(posedge any) if (log) c0 = $time; always @(negedge any) if (log) c1 = $time;

  task start(input string n);
    begin f = $fopen({dir, "/", n, ".txt"}, "w"); c0 = 0; c1 = 0; t1 = 0; t0 = $time; log = 1; all; end
  endtask
  task stop(input string n, input integer idle);
    begin
      `CPU.idle(idle);
      $display("%-36s waits %2d, cycle %4d ns, command %4d to %4d after T1 (%4d ns), data %4d ns before the end", n, `CPU.tw, $rtoi((`CPU.tw + 4) * 1000 / 4.9152),
        c0 - t1, c1 < c0 ? 0 : c1 - t1, c1 < c0 ? 0 : c1 - c0, `CPU.t_setup);
      if (c1 < c0) $display("   (the chip select stays until the next ALE)");
      log = 0; $fclose(f);
    end
  endtask
  task quiet(input string n); begin `CPU.idle(3); $display("%-36s waits %2d", n, `CPU.tw); log = 0; $fclose(f); end endtask
  // INTA glitch: end of the last Low pulse of /F-INTA-ACK before the edge of CLK that samples it, see zve-changes.md no. 4
  time g; initial g = 0; integer gmin; initial gmin = 100000;
  always @(negedge `D.F_INTA_ACK_n) g = $time;
  reg gl; initial gl = 0; time ge; always @(posedge `D.F_INTA_ACK_n) if ($time - g < 40) begin gl = 1; ge = $time; $display("   glitch of /F-INTA-ACK: %0d ns, %0d ns after CLK fell", $time - g, $time - `CPU.t_fall); end
  always @(posedge `D.CLK) if (gl) begin gl = 0; $display("   it ends %0d ns before CLK rises", $time - ge); end
  `define LOG(N, S) always @(S) if (log) $fwrite(f, "%0d %s %b\n", $time - t0, N, S);
  `LOG("CLK", `D.CLK)
  wire [2:0] st = {`D.S2_n, `D.S1_n, `D.S0_n}; `LOG("S", st)
  wire [15:0] ad = {`D.ADF, `D.ADE, `D.ADD, `D.ADC, `D.ADB, `D.ADA, `D.AD9, `D.AD8, `D.AD7, `D.AD6, `D.AD5, `D.AD4, `D.AD3, `D.AD2, `D.AD1, `D.AD0};
  wire card = `CPU.doe_d, zve = (`D.DB_CS_n === 1'b0) && (`D.DB_DIR === 1'b1); wire mce = `D.LBC_MCE; 
  `LOG("AD", ad) `LOG("card", card) `LOG("zve", zve) `LOG("mce", mce)
  wire [3:0] hi = {`D.AD13, `D.AD12, `D.AD11, `D.AD10}; `LOG("hi", hi)
  `LOG("/BHE", `D.BHE_n) `LOG("/LOCK", `D.LOCK_n) `LOG("READY", `D.READY) `LOG("ALE", `D.LBC_ALE) `LOG("INTR", `D.INTR)
  `LOG("/PCS", `D.PCS0_n) `LOG("/IO-RD", `D.IO_RD_n) `LOG("/IO-WT", `D.IO_WT_n) `LOG("/IORC", bp.IORC_n) `LOG("/IOWC", bp.IOWC_n)
  `LOG("/INTA-L", `D.LBC_INTA_n) `LOG("/INTA", bp.INTA_n) `LOG("/XACK", bp.XACK_n) `LOG("/BUSY", bp.BUSY_n) `LOG("/SB-AEN", `D.SB_AEN_n)
  task all; begin
    $fwrite(f, "0 CLK %b\n0 S %b\n0 AD %b\n0 card %b\n0 zve %b\n0 mce %b\n0 hi %b\n0 /BHE %b\n0 /LOCK %b\n0 READY %b\n0 ALE %b\n0 INTR %b\n", `D.CLK, st, ad, card, zve, mce, hi, `D.BHE_n, `D.LOCK_n, `D.READY, `D.LBC_ALE, `D.INTR);
    $fwrite(f, "0 /PCS %b\n0 /IO-RD %b\n0 /IO-WT %b\n0 /IORC %b\n0 /IOWC %b\n0 /INTA-L %b\n0 /INTA %b\n0 /XACK %b\n0 /BUSY %b\n0 /SB-AEN %b\n", `D.PCS0_n, `D.IO_RD_n, `D.IO_WT_n, bp.IORC_n, bp.IOWC_n, `D.LBC_INTA_n, bp.INTA_n, bp.XACK_n, bp.BUSY_n, `D.SB_AEN_n);
  end endtask

  task pic(input [7:0] icw1); begin
    `CPU.write(1, 20'hC0, 0, icw1); `CPU.idle(6); `CPU.write(1, 20'hC2, 0, 8'h20); `CPU.idle(6);
    if (!icw1[1]) begin `CPU.write(1, 20'hC2, 0, 8'h08); `CPU.idle(6); end            // slave at IR3
    `CPU.write(1, 20'hC2, 0, 8'h1D); `CPU.idle(6); `CPU.write(1, 20'hC2, 0, 8'h00); `CPU.idle(6);
  end endtask

  initial begin
    if (!$value$plusargs("dir=%s", dir)) dir = "build";
    wait (bp.dut.RESET === 0); repeat (9) @(`CPU.fall);
    start("eprom");    `CPU.cycle(4, 20'hFFFF0, 0, 0, r); stop("EPROM word", 3); `CPU.idle(5);
    if (r[7:0] !== 8'hEA) $display("FAIL eprom");
    start("ior");      `CPU.cycle(1, 20'h000C8, 1, 0, r); stop("port of the ZVE, input (00C8)", 3); `CPU.idle(5);
    start("iow");      `CPU.cycle(2, 20'h000CE, 1, 16'h9494, r); stop("port of the ZVE, output (00CE)", 3); `CPU.idle(5);
    x1 = 1; start("sbw_own");  `CPU.cycle(2, 20'h00202, 1, 16'h4141, r); stop("port on X1, output, bus not owned", 3); `CPU.idle(5);
    start("sbw");      `CPU.cycle(2, 20'h00202, 1, 16'h4242, r); stop("port on X1, output, bus owned", 3); `CPU.idle(5);
    start("sbr");      `CPU.cycle(1, 20'h00202, 1, 0, r); stop("port on X1, input, bus owned", 3); `CPU.idle(5);
    if (r[7:0] !== 8'h42) $display("FAIL sbr %h", r);
    start("mw");       `CPU.cycle(6, 20'h20000, 0, 16'h1234, r); stop("memory on X1, write", 3); `CPU.idle(5);
    start("mr");       `CPU.cycle(5, 20'h20000, 0, 0, r); stop("memory on X1, read", 3); `CPU.idle(5);
    if (r !== 16'h1234) $display("FAIL mr %h", r);
    x1 = 0;
    // interrupt from a card (level 7), answered by the PIC of the ZVE
    pic(8'h13); irq_n[7] = 0; `CPU.idle(6);
    start("inta");     `CPU.intack(v); stop("INTA pair, PIC", 3); $display("   vector %h, waits %0d/%0d", v, `CPU.tw1, `CPU.tw); irq_n[7] = 1; `CPU.idle(6);
    `CPU.write(1, 20'hC0, 0, 8'h20); `CPU.idle(6);
    // interrupt from a slave PIC on X1 at level 3 (ASP)
    pic(8'h11); bp.bv_on = 1; bp.bv_id = 3; bp.bv_vec = 8'h53; irq_n[3] = 0; `CPU.idle(6);
    start("inta_slave"); `CPU.intack(v); stop("INTA pair, slave PIC on X1", 3); $display("   vector %h, waits %0d/%0d", v, `CPU.tw1, `CPU.tw); irq_n[3] = 1; bp.bv_on = 0; `CPU.idle(6);
    start("halt");     `CPU.halt; quiet("HALT"); `CPU.idle(20);
    // the KES has the bus when the CPU wants it
    bp.m2_get; fork
      begin repeat (3) begin #300; bp.m2_cycle(1, 20'h20600, 0, 16'h55, r); end bp.m2_free; end
      begin `CPU.idle(1); start("wait"); `CPU.cycle(1, 20'h00202, 1, 0, r); quiet("port on X1, KES has the bus"); end
    join
    `CPU.idle(5);
    `CPU.cycle(1, 20'h0FFFE, 1, 0, r); $display("no answer: %0d wait states = %0d us, data %h", `CPU.tw, `CPU.tw * 203.45 / 1000, r);
    $finish;
  end
endmodule
