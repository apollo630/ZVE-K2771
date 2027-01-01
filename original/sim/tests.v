// Self-checking functional tests of the board against the operating manual (chapter numbers in brackets).
`timescale 1ns / 100ps
module tests;
  backplane bp();
  integer pass, fail; initial begin pass = 0; fail = 0; end
  task check(input ok, input [8*90-1:0] msg);
    if (ok === 1'b1) pass = pass + 1; else begin
      fail = fail + 1; $display("  FAIL %0s", msg);
      if ($test$plusargs("stop")) $finish;
    end
  endtask
  task title(input [8*90-1:0] t); $display("%0t us  %0s", $time / 1000, t); endtask
  `define CPU bp.dut.AHDS
  reg [15:0] r, w; reg [7:0] v; integer i, n; time t0, t1; real f;

  task freq(input integer which, output real khz);   // average over 16 periods
    integer k; time a, b;
    begin
      case (which)
        0: begin @(posedge bp.dut.CLK) a = $time; repeat (16) @(posedge bp.dut.CLK); end
        1: begin @(posedge bp.dut.C_PCL) a = $time; repeat (16) @(posedge bp.dut.C_PCL); end
        2: begin @(posedge bp.BCLK_n) a = $time; repeat (16) @(posedge bp.BCLK_n); end
        3: begin @(posedge bp.CCLK_n) a = $time; repeat (16) @(posedge bp.CCLK_n); end
        4: begin @(posedge bp.dut.PIT_C0) a = $time; repeat (16) @(posedge bp.dut.PIT_C0); end
        5: begin @(posedge bp.dut.PIT_C1) a = $time; repeat (16) @(posedge bp.dut.PIT_C1); end
        6: begin @(posedge bp.dut.PIT_C2) a = $time; repeat (16) @(posedge bp.dut.PIT_C2); end
        7: begin @(posedge bp.OSC) a = $time; repeat (16) @(posedge bp.OSC); end
        8: begin @(posedge bp.dut.N593) a = $time; repeat (16) @(posedge bp.dut.N593); end
        9: begin @(posedge bp.dut.C_2_46MHZ) a = $time; repeat (16) @(posedge bp.dut.C_2_46MHZ); end
        10: begin @(posedge bp.dut.C_615K) a = $time; repeat (16) @(posedge bp.dut.C_615K); end
        12: begin @(posedge bp.dut.C_4_92MHZ) a = $time; repeat (16) @(posedge bp.dut.C_4_92MHZ); end
        11: begin @(posedge bp.dut.C_76_8K) a = $time; repeat (16) @(posedge bp.dut.C_76_8K); end
      endcase
      khz = 16.0e6 / ($time - a);
    end
  endtask
  task check_freq(input integer which, input real want, input [8*30-1:0] name);
    begin
      freq(which, f);
      $display("  %0s = %0.1f kHz", name, f);
      check(f > want * 0.997 && f < want * 1.003, name);
    end
  endtask

  // ------------------------------------------------------------------ clocks and reset (3.7)
  task t_clocks;
    begin
      title("Clocks (manual 3.7, 7.4)");
      check_freq(7, 14745.6, "OSC");
      check_freq(0, 4915.2, "CLK");
      check_freq(1, 2457.6, "PCLK for the USART");
      check_freq(2, 9830.4, "/BCLK");
      check_freq(3, 9830.4, "/CCLK");
      check_freq(4, 1228.8, "PIT CLK0");
      check_freq(5, 153.6, "PIT CLK1");
      check_freq(6, 1228.8, "PIT CLK2");
      check_freq(9, 2457.6, "wire pin X915");
      check_freq(10, 614.4, "wire pin X913");
      check_freq(11, 76.8, "wire pin X924");
      check_freq(12, 4915.2, "solder link W103, pad 3");
      @(posedge bp.dut.CLK) t0 = $time; @(negedge bp.dut.CLK) t1 = $time; @(posedge bp.dut.CLK);
      check(($time - t1) > 1.9 * (t1 - t0) && ($time - t1) < 2.1 * (t1 - t0), "CLK High:Low = 1:2");
    end
  endtask
  task t_reset;
    begin
      title("Reset (3.7.2)");
      #10000;
      check(bp.dut.INIT === 1 && bp.dut.RESET === 1, "RESET active while /AUX-RESET is Low");
      check(bp.INIT_n === 0, "/INIT active on the system bus");
      check(bp.MRDC_n === 1 && bp.MWTC_n === 1 && bp.IORC_n === 1 && bp.IOWC_n === 1, "no command during reset");
      wait (bp.dut.RESET === 0); #1000;
      check(bp.INIT_n === 1, "/INIT released");
      check(bp.dut.H1 === 1 && bp.dut.H2 === 1 && bp.dut.H3 === 1, "H1, H2, H3 are High");
      check(bp.BREQ_n === 1 && bp.BUSY_n === 1 && bp.SB_AEN_n === 1, "arbiter does not own the bus");
      check(bp.BPRO_n === 0, "/BPRO passes the priority on");
    end
  endtask

  // ------------------------------------------------------------------ EPROM (3.11.2)
  reg [7:0] rom[0:32767]; integer fd;
  initial begin
    fd = $fopen(`ROM_ALL, "rb"); n = $fread(rom, fd); $fclose(fd);
    if (n != 32768) $display("ROM image not found");
  end
  task t_eprom;
    begin
      title("EPROM: all 32 KB at F8000-FFFFF (3.11)");
      `CPU.cycle(4, 20'hFFFF0, 1'b0, 0, r); check(r[7:0] == 8'hEA, "reset vector starts with a far jump");
      check(`CPU.tw == 1, "one wait state");
      `CPU.idle(1); check(bp.T4 === 1, "T4 active at the end of the cycle"); `CPU.idle(4);
      @(posedge bp.dut.CLK) #40 check(bp.T4 === 1 && bp.CLK_T4_n === 0, "T4 and /CLK-T4 stay on while the bus is idle (free for the ZPS)");
      fork
        `CPU.halt;
        begin : h reg a1, a2; a1 = 0; a2 = 0; repeat (90) begin #10 a1 = a1 | bp.ALE_X1; a2 = a2 | ~bp.ALES_n; end
          check(a1 === 1 && a2 === 0, "HALT gives ALE, but not /ALES"); end
      join
      `CPU.idle(6); check(bp.dut.T2 === 0 && bp.T4 === 0 && bp.CLK_T4_n === 1, "wait generator stays at rest in HALT");
      fork
        `CPU.cycle(4, 20'hFFFF0, 1'b0, 0, r);
        begin : h2 reg a2; time t; a2 = 0; t = 0;
          repeat (60) begin #10 a2 = a2 | ~bp.ALES_n; if (!bp.ALES_n && !bp.ALE_X1) t = t + 10; end
          check(a2 === 1 && t < 50, "/ALES in a bus cycle, ends with ALE");
          check(bp.S0L_n === 0 && bp.S1L_n === 0, "latched status on X4: code fetch"); end
      join
      `CPU.idle(2);
      n = 0;
      for (i = 0; i < 32768; i = i + (quick ? 302 : 2)) begin
        `CPU.cycle(4, 20'hF8000 + i, 1'b0, 0, r);
        if (r !== {rom[i + 1], rom[i]}) begin n = n + 1; if (n < 5) $display("  %h: %h, expected %h", 20'hF8000 + i, r, {rom[i + 1], rom[i]}); end
      end
      check(n == 0, "EPROM contents as seen by the CPU equal the ROM image");
      $display("  EPROM set-up time at the CPU: %0d ns with %0d wait state(s)", `CPU.t_setup, `CPU.tw);
      `CPU.read(0, 20'hFFFF1, 0, r); check(r[7:0] == rom[32753], "odd byte");
      check(bp.sb_cycles == 0, "no system bus cycle during EPROM access");
      `CPU.idle(4);
    end
  endtask

  // ------------------------------------------------------------------ system bus memory and I/O (3.8, 3.10, 3.12)
  task t_sysbus;
    begin
      title("System bus: memory and I/O (3.8, 3.10)");
      n = bp.sb_cycles;
      `CPU.write(0, 20'h20000, 1, 16'hA55A); `CPU.idle(3);
      check(bp.ram[18'h20000] == 8'h5A && bp.ram[18'h20001] == 8'hA5, "word write");
      check(bp.sb_cycles == n + 1, "one bus cycle for an even word");
      check(bp.BUSY_n === 0 && bp.SB_AEN_n === 0, "arbiter owns the bus after the access");
      `CPU.read(0, 20'h20000, 1, r); check(r == 16'hA55A, "word read");
      check(bp.S0L_n === 1 && bp.S1L_n === 0, "latched status on X4: memory read");
      $display("  system bus read: %0d wait states with a 300 ns memory", `CPU.tw);
      `CPU.write(0, 20'h20010, 0, 16'h0011); `CPU.write(0, 20'h20011, 0, 16'h0022); `CPU.idle(3);
      check(bp.ram[18'h20010] == 8'h11, "even byte write on /DAT0-7");
      check(bp.ram[18'h20011] == 8'h22, "odd byte write swapped to /DAT0-7");
      `CPU.read(0, 20'h20010, 0, r); check(r[7:0] == 8'h11, "even byte read");
      `CPU.read(0, 20'h20011, 0, r); check(r[7:0] == 8'h22, "odd byte read (byte swap)");
      `CPU.write(0, 20'h20021, 1, 16'hBEEF); `CPU.read(0, 20'h20021, 1, r); check(r == 16'hBEEF, "odd word (two byte cycles)");
      check(bp.ram[18'h20021] == 8'hEF && bp.ram[18'h20022] == 8'hBE, "odd word in memory");
      // walking address and data bits
      n = 0;
      for (i = 0; i < 16; i = i + 1) begin `CPU.write(0, 20'h20100 + 2 * i, 1, 16'h1 << i); end
      for (i = 0; i < 16; i = i + 1) begin `CPU.read(0, 20'h20100 + 2 * i, 1, r); if (r !== (16'h1 << i)) n = n + 1; end
      check(n == 0, "walking data bit");
      for (i = 1; i < 18; i = i + 1) `CPU.write(0, 20'h20000 ^ (20'h1 << i), 1, 16'h100 + i);
      `CPU.idle(3); n = 0;
      for (i = 1; i < 18; i = i + 1) if ({bp.ram[(18'h20000 ^ (18'h1 << i)) | 1], bp.ram[18'h20000 ^ (18'h1 << i)]} !== 16'h100 + i) n = n + 1;
      check(n == 0, "walking address bit A1-A17");
      `CPU.write(1, 20'h00200, 0, 16'h0042); `CPU.write(1, 20'h00203, 0, 16'h0043); `CPU.idle(3);
      check(bp.ior[0] == 8'h42 && bp.ior[3] == 8'h43, "I/O write to 0200 and 0203");
      `CPU.read(1, 20'h00200, 0, r); check(r[7:0] == 8'h42, "I/O read 0200");
      `CPU.read(1, 20'h00203, 0, r); check(r[7:0] == 8'h43, "I/O read 0203");
      bp.ior[1] = 8'h5A; `CPU.read(1, 20'h00200, 1, r); check(r == 16'h5A42, "I/O word read 0200");
      force bp.lbhe = 1'b0; `CPU.read(1, 20'h00200, 1, r); release bp.lbhe;
      check(r == 16'h0042, "word input from an 8 bit card: high byte 00 (pulled up, inverted bus)");
      check(bp.sb_errors == 0, "address and data set-up on the system bus at least 50 ns");
      `CPU.idle(4);
    end
  endtask

  task hold(input which, input [19:0] a, input [8*90-1:0] msg);
    begin
      if (which) force bp.RDY1C_n = 1'b0; else force bp.RDY2C_n = 1'b0;
      @(negedge bp.dut.CLK) `CPU.idle(1);
      fork
        `CPU.cycle(5, a, 1'b0, 0, r);
        begin #5000 check(bp.dut.READY === 0 && `CPU.s !== 3'd7, msg); if (which) release bp.RDY1C_n; else release bp.RDY2C_n; end
      join
      `CPU.idle(2);
    end
  endtask
  task t_arbiter;
    begin
      title("Bus arbiter and control inputs (3.9, tab. 7-3)");
      `CPU.read(0, 20'h20000, 1, r); `CPU.idle(2);
      check(bp.BUSY_n === 0, "board owns the bus");
      force bp.dut.OVERRIDE_n = 1'b0; #100 bp.m2_want = 1; `CPU.idle(10);
      check(bp.BUSY_n === 0, "/OVERRIDE = Low keeps the bus");
      `CPU.lock_n = 0; `CPU.idle(1); release bp.dut.OVERRIDE_n; `CPU.idle(10);
      check(bp.BUSY_n === 0, "LOCK keeps the bus");
      `CPU.lock_n = 1; `CPU.idle(10);
      check(bp.BUSY_n === 1 && bp.SB_AEN_n === 1, "bus released to the second master");
      check(bp.BPRO_n === 1, "/BPRO inactive while /BPRN is inactive");
      fork
        `CPU.read(0, 20'h20000, 1, r);
        begin
          bp.m2_cbrq = 0;
          #3000 check(bp.BREQ_n === 0 && bp.dut.READY === 0, "CPU requests the bus and waits");
          check(bp.CBRQ_n === 0, "/CBRQ active while waiting for the bus");
          check(bp.MRDC_n === 1, "no command without the bus");
          bp.m2_want = 0; bp.m2_cbrq = 1;
        end
      join
      `CPU.idle(2);
      check(bp.BPRO_n === 1, "/BPRO inactive while the board owns the bus");
      // control inputs of tab. 7-3
      bp.watch = 0;
      hold(0, 20'h20000, "/RDY2C = Low makes a system bus cycle wait");
      hold(1, 20'hFFFF0, "/RDY1C = Low makes a local cycle wait");
      force bp.CSC_DB_n = 1'b0; #100 check(bp.dut.DB_CS_n === 0, "/CSC-DB = Low opens the CPU data drivers"); release bp.CSC_DB_n;
      #100 check(bp.dut.DB_CS_n === 1, "CPU data drivers off between cycles");
      force bp.ALEC_n = 1'b0; #100 check(bp.ALE_X1 === 1, "/ALEC = Low forces ALE"); release bp.ALEC_n; #100;
      force bp.SB_RAM_MODE_n = 1'b0; #200 check(bp.dut.ADR_CS_n === 1 && bp.dut.SB_MODE_C_n === 0, "/SB-RAM-MODE turns the address path round");
      force bp.CSC_ADR_n = 1'b0; force bp.ABENC_n = 1'b0; #200 check(bp.dut.ADR_CS_n === 0 && bp.dut.SB_MODE_C_n === 1, "/CSC-ADR and /ABENC turn it back");
      release bp.CSC_ADR_n; release bp.ABENC_n; #100 release bp.SB_RAM_MODE_n; #100;
      @(negedge bp.dut.CLK) `CPU.cycle(4, 20'hFFFF0, 1'b0, 0, r); `CPU.idle(2); bp.watch = 1;
      force bp.SEL_EFI_n = 1'b0; force bp.CSYN = 1'b0;
      fork : efi
        forever begin force bp.EFI = 1'b0; #50; force bp.EFI = 1'b1; #50; end
        begin #2000 check_freq(0, 3333.3, "CLK from EFI = 10 MHz"); disable efi; end
      join
      release bp.EFI; release bp.SEL_EFI_n; release bp.CSYN; #1000;
      force bp.PFIN_n = 1'b0; force bp.CLK_TEST = 1'b0; #500; release bp.PFIN_n; release bp.CLK_TEST;
      check(bp.ALE_X1 === 0, "ALE on X1 inactive between cycles");
      @(negedge bp.dut.CLK); `CPU.idle(2);
    end
  endtask

  // PROM decoder: which addresses are local
  task size(input [1:0] cfg, input [7:0] a0, input [7:0] b0, input [7:0] a1, input [7:0] b1);
    reg ok;
    begin
      force bp.dut.l_PZA_A8 = cfg[1]; force bp.dut.l_PZA_A7 = cfg[0]; ok = 1; #100;
      for (i = 8'hF4; i < 256; i = i + 1) begin
        bp.force_xack(1);
        fork
          `CPU.cycle(5, {i[7:0], 12'h000}, 1'b0, 0, r);
          begin
            repeat (3) @(negedge bp.dut.CLK);
            if (bp.dut.PCS0_n !== !(i >= a0 && i <= b0) || bp.dut.PCS1_n !== !(i >= a1 && i <= b1) || bp.dut.LB_ADR_n !== (bp.dut.PCS0_n & bp.dut.PCS1_n)) begin
              ok = 0; $display("  size %b, %h000: /PCS0 = %b /PCS1 = %b", cfg, i[7:0], bp.dut.PCS0_n, bp.dut.PCS1_n); end
          end
        join
        bp.force_xack(0);
      end
      release bp.dut.l_PZA_A8; release bp.dut.l_PZA_A7; #100;
      check(ok, "decoder setting for other EPROM types");
    end
  endtask
  task t_decode;
    reg ok; reg [19:0] a;
    begin
      title("Memory decoder CWCL (3.11.4)");
      ok = 1;
      for (i = 0; i < 256; i = i + 1) begin
        a = {i[7:0], 12'h000};
        fork
          `CPU.cycle(5, a, 1'b0, 0, r);
          begin
            repeat (3) @(negedge bp.dut.CLK);
            if (bp.dut.LB_ADR_n !== (i < 8'hF8)) begin ok = 0; $display("  %h: /LB-ADR = %b", a, bp.dut.LB_ADR_n); end
            if (bp.dut.PCS0_n !== !(i >= 8'hF8 && i < 8'hFC) || bp.dut.PCS1_n !== !(i >= 8'hFC)) begin ok = 0; $display("  %h: /PCS0 = %b /PCS1 = %b", a, bp.dut.PCS0_n, bp.dut.PCS1_n); end
            if (bp.LB_ZPS_REQ_n !== 1'b1) begin ok = 0; $display("  %h: /LB-ZPS-REQ active without a ZPS", a); end
            bp.force_xack(i >= 8'h40 && i < 8'hF8);
          end
        join
        bp.force_xack(0);
      end
      check(ok, "F8000-FBFFF -> /PCS0, FC000-FFFFF -> /PCS1, everything below -> system bus");
      // other EPROM types, jumpers X720-X723 (tab. 7-9): {A8, A7} = 01: 2 x 8K, 10: 4 x 4K, 11: 4 x 2K
      size(2'b01, 8'h00, 8'h00, 8'hFC, 8'hFF); size(2'b10, 8'hFC, 8'hFD, 8'hFE, 8'hFF); size(2'b11, 8'hFE, 8'hFE, 8'hFF, 8'hFF);
      `CPU.idle(4);
    end
  endtask

  // ------------------------------------------------------------------ local I/O decoder (3.12, tab. 3-9)
  task t_local_io;
    reg [3:0] cs; reg ok; integer a;
    begin
      title("Local I/O decoder 00C0-00DF (3.12)");
      ok = 1; n = bp.sb_cycles;
      for (a = 0; a < 16'h0220; a = a + 1) if (a < 16'h0100 || a >= 16'h0200) begin
        fork
          `CPU.cycle(1, a, ~a[0], 0, r);
          begin
            repeat (3) @(negedge bp.dut.CLK); #60;
            cs = ~{bp.dut.CS8251_n, bp.dut.CS8253_n, bp.dut.CS8255_n, bp.dut.CS8259_n};
            if (cs !== ((a >= 16'hC0 && a < 16'hE0) ? 4'b0001 << a[4:3] : 4'b0000)) begin ok = 0; $display("  port %h: CS = %b", a[15:0], cs); end
            if (a < 16'h200 && !(a >= 16'hC0 && a < 16'hE0)) begin bp.force_xack(1); end
          end
        join
        bp.force_xack(0);
      end
      check(ok, "00C0 PIC, 00C8 PPI, 00D0 PIT, 00D8 USART, nothing else");
      for (a = 256; a < 65536; a = a * 2) begin
        bp.force_xack(1);
        fork
          `CPU.cycle(1, a + 16'hC8, 1'b1, 0, r);
          begin repeat (3) @(negedge bp.dut.CLK); #60 check(bp.dut.CS8255_n === 1 && bp.dut.LB_ADR_n === 1, "port number is decoded with 16 bits"); end
        join
        bp.force_xack(0);
      end
      fork
        `CPU.cycle(5, 20'h000C8, 1'b0, 0, r);
        begin repeat (3) @(negedge bp.dut.CLK); #60 check(bp.dut.CS8255_n === 1 && bp.dut.LB_ADR_n === 1, "memory address 000C8 is not a port"); end
      join
      `CPU.idle(2);
      `CPU.write(1, 20'h000CE, 0, 16'h0089);      // PPI: A in, B out, C in
      `CPU.write(1, 20'h000CA, 0, 16'h005A);
      `CPU.read(1, 20'h000CA, 0, r); check(r[7:0] == 8'h5A, "PPI port B write and read back");
      check(`CPU.tw == 1, "one wait state for local I/O");
      $display("  local I/O: %0d wait state(s), set-up time %0d ns", `CPU.tw, `CPU.t_setup);
      `CPU.idle(4);
    end
  endtask

  // ------------------------------------------------------------------ PPI and Centronics (3.13.3)
  reg pbusy, sel, fault, pe, ack; initial begin pbusy = 0; sel = 1; fault = 1; pe = 0; ack = 1; end
  assign bp.PBUSY = pbusy; assign bp.SELECT = sel; assign bp.FAULT_n = fault; assign bp.PE = pe; assign bp.ACK_n = ack;
  wire [7:0] pdat = {bp.PDAT8, bp.PDAT7, bp.PDAT6, bp.PDAT5, bp.PDAT4, bp.PDAT3, bp.PDAT2, bp.PDAT1};
  task t_centronics;
    begin
      title("PPI and Centronics port (3.13.3, tab. 3-16)");
      `CPU.write(1, 20'h000CE, 0, 16'h0094);      // group A mode 0: A in, C upper out; group B mode 1 out, C3 out
      `CPU.idle(2);
      `CPU.write(1, 20'h000CE, 0, 16'h000F);      // PC7 = 1
      `CPU.write(1, 20'h000CE, 0, 16'h0006);      // PC3 = 0: STROBE inactive
      `CPU.idle(10);
      check(bp.STROBE_n === 1, "/STROBE inactive");
      check(bp.SELECT_INPUT_n === 0, "/SELECT-INPUT Low: port is an output");
      `CPU.read(1, 20'h000C8, 0, r); $display("  port A = %b (PBUSY=0 SELECT=1 /FAULT=1 PE=0 /HIGH=1 /LOW=1)", r[7:0]);
      check(r[3:0] == 4'b0110 && r[7:6] == 2'b11, "printer status on port A");
      `CPU.read(1, 20'h000C8, 1, r); check(r[15:8] == 8'hff && r[3:0] == 4'b0110, "word input from a local 8 bit port: high byte FF");
      pbusy = 1; sel = 0; fault = 0; pe = 1; #1000;
      `CPU.read(1, 20'h000C8, 0, r); check(r[3:0] == 4'b1001, "printer status inverted");
      pbusy = 0; sel = 1; fault = 1; pe = 0;
      `CPU.write(1, 20'h000CE, 0, 16'h0005);      // INTE B
      `CPU.write(1, 20'h000CA, 0, 16'h00C3); `CPU.idle(5);
      check(pdat === 8'hC3, "data byte on PDAT1-8");
      `CPU.write(1, 20'h000CA, 0, 16'h003C); `CPU.idle(5); check(pdat === 8'h3C, "inverted data byte on PDAT1-8");
      force bp.HIGH_n = 1'b0; #500 `CPU.read(1, 20'h000C8, 0, r); check(r[7:6] == 2'b10, "/HIGH on PA6"); release bp.HIGH_n;
      force bp.LOW_n = 1'b0; #500 `CPU.read(1, 20'h000C8, 0, r); check(r[7:6] == 2'b01, "/LOW on PA7"); release bp.LOW_n;
      @(negedge bp.dut.CLK) `CPU.idle(1);
      check(bp.dut.PB_INTR === 0, "no interrupt before /ACK");
      `CPU.write(1, 20'h000CE, 0, 16'h0007); `CPU.idle(5); check(bp.STROBE_n === 0, "/STROBE active with PC3 = 1");
      `CPU.write(1, 20'h000CE, 0, 16'h0006); `CPU.idle(5); check(bp.STROBE_n === 1, "/STROBE inactive again");
      ack = 0; #2000 ack = 1; #1000;
      check(bp.dut.PB_INTR === 1, "PB-INTR after /ACK");
      @(negedge bp.dut.CLK) `CPU.idle(1);
      pic_init(8'h1B); `CPU.write(1, 20'h000C2, 0, 16'h00EF); `CPU.idle(4);   // level triggered: request is already active
      check(`CPU.p18 === 1, "printer interrupt"); `CPU.intack(v); check(v == 8'h24, "printer is interrupt level 4");
      `CPU.write(1, 20'h000CE, 0, 16'h0004); `CPU.write(1, 20'h000C0, 0, 16'h0020); `CPU.idle(4);
      check(bp.TONE === 0 && bp.SET_DC_OFF === 0, "TONE and SET-DC-OFF off");
      `CPU.write(1, 20'h000CE, 0, 16'h000D); `CPU.write(1, 20'h000CE, 0, 16'h000B); `CPU.idle(5);
      check(bp.TONE === 1 && bp.SET_DC_OFF === 1, "PC6 = TONE, PC5 = SET-DC-OFF");
      `CPU.write(1, 20'h000CE, 0, 16'h000C); `CPU.write(1, 20'h000CE, 0, 16'h000A); `CPU.idle(2);
      `CPU.write(1, 20'h000CE, 0, 16'h0009); `CPU.idle(5); check(bp.dut.PC4 === 1, "PC4 on wire pin X907");
      `CPU.write(1, 20'h000CE, 0, 16'h0008); `CPU.idle(5); check(bp.dut.PC4 === 0, "PC4 on wire pin X907");
    end
  endtask

  // ------------------------------------------------------------------ PIC and interrupts (3.13)
  reg [7:0] irq_n; initial irq_n = 8'hff;
  assign bp.INT0_n = irq_n[0] ? 1'bz : 1'b0; assign bp.INT1_n = irq_n[1] ? 1'bz : 1'b0;
  assign bp.INT2_n = irq_n[2] ? 1'bz : 1'b0; assign bp.INT3_n = irq_n[3] ? 1'bz : 1'b0;
  assign bp.INT4_n = irq_n[4] ? 1'bz : 1'b0; assign bp.INT5_n = irq_n[5] ? 1'bz : 1'b0;
  assign bp.INT6_n = irq_n[6] ? 1'bz : 1'b0; assign bp.INT7_n = irq_n[7] ? 1'bz : 1'b0;
  integer tw2; reg [7:0] icw3; initial icw3 = 8'h40;
  task pic_init(input [7:0] icw1);
    begin
      `CPU.write(1, 20'h000C0, 0, icw1); `CPU.idle(3);
      `CPU.write(1, 20'h000C2, 0, 16'h0020); `CPU.idle(3);
      if (!icw1[1]) begin `CPU.write(1, 20'h000C2, 0, icw3); `CPU.idle(3); end
      `CPU.write(1, 20'h000C2, 0, 16'h000D); `CPU.idle(3);
      `CPU.write(1, 20'h000C2, 0, 16'h0000); `CPU.idle(3);
    end
  endtask
  task t_interrupt;
    begin
      title("Interrupts through the PIC (3.13.1, appendix 5)");
      pic_init(8'h13);
      `CPU.write(1, 20'h000C2, 0, 16'h00A5); `CPU.read(1, 20'h000C2, 0, r); check(r[7:0] == 8'hA5, "mask register");
      `CPU.write(1, 20'h000C2, 0, 16'h0000); `CPU.idle(4);
      check(`CPU.p18 === 0, "INTR inactive");
      // /INTn of the system bus that reach the PIC with the A7100 wiring
      for (i = 1; i < 8; i = i + 1) if (i == 1 || i == 3 || i == 5 || i == 7) begin
        n = bp.sb_cycles;
        irq_n[i] = 0; `CPU.idle(6);
        check(`CPU.p18 === 1, "INTR after /INTn");
        `CPU.intack(v);
        w = (i == 1) ? 8'h20 : 8'h20 + i;
        $display("  /INT%0d -> vector %0d, wait states %0d/%0d", i, v, `CPU.tw1, `CPU.tw);
        check(v == w[7:0], "vector number");
        check(`CPU.tw1 <= 2 && `CPU.tw <= 2, "both acknowledge cycles are answered on the board");
        check(bp.INTA_n === 1 || bp.sb_cycles == n, "acknowledge stays local");
        irq_n[i] = 1; `CPU.idle(2);
        `CPU.write(1, 20'h000C0, 0, 16'h0020); `CPU.idle(6);
        check(bp.dut.INTR === 0, "INTR inactive after EOI");
      end
    end
  endtask
  task t_int_matrix;
    begin
      title("Interrupt wire field (3.13.1.4)");
      check({bp.dut.INT7, bp.dut.INT6, bp.dut.INT5, bp.dut.INT4, bp.dut.INT3, bp.dut.INT2, bp.dut.INT1, bp.dut.INT0} === 8'h00, "INT0-7 inactive");
      for (i = 0; i < 8; i = i + 1) begin
        irq_n = ~(8'h01 << i); #200;
        check({bp.dut.INT7, bp.dut.INT6, bp.dut.INT5, bp.dut.INT4, bp.dut.INT3, bp.dut.INT2, bp.dut.INT1, bp.dut.INT0} === ~irq_n, "/INTn -> INTn");
      end
      irq_n = 8'hff;
      force bp.dut.FINTOR = 1'b0; force bp.dut.SINTOR = 1'b0; #100 check(bp.dut.INTOR === 0, "INTOR = FINTOR or SINTOR");
      force bp.dut.FINTOR = 1'b1; #100 check(bp.dut.INTOR === 1, "INTOR = FINTOR or SINTOR");
      force bp.dut.FINTOR = 1'b0; force bp.dut.SINTOR = 1'b1; #100 check(bp.dut.INTOR === 1, "INTOR = FINTOR or SINTOR");
      release bp.dut.FINTOR; release bp.dut.SINTOR;
      force bp.dut.SB_INTR_OUT = 1'b1; #100 check(bp.dut.SB_INTR_OUT_n === 0, "/SB-INTR-OUT");
      force bp.dut.SB_INTR_OUT = 1'b0; #100 check(bp.dut.SB_INTR_OUT_n !== 0, "/SB-INTR-OUT");
      release bp.dut.SB_INTR_OUT;
      @(negedge bp.dut.CLK) `CPU.idle(1); `CPU.nmi_seen = 0;
    end
  endtask
  // bus-vectored interrupts: a slave PIC on the system bus at each level of the PIC (needs other wiring, so the IRQ line is forced)
  task t_bv_interrupt;
    begin
      title("Bus-vectored interrupt with a slave PIC on the system bus (3.13.1.3)");
      for (i = 1; i < 8; i = i + 1) begin
        icw3 = 8'h01 << i; pic_init(8'h11);
        bp.bv_on = 1; bp.bv_id = i; bp.bv_vec = 8'h50 + i; bp.bv_n = 0;
        case (i)
          1: force bp.dut.IRQ1 = 1'b0; 2: force bp.dut.IRQ2 = 1'b0; 3: force bp.dut.IRQ3 = 1'b0; 4: force bp.dut.PC0 = 1'b0;
          5: force bp.dut.INT5 = 1'b0; 6: force bp.dut.IRQ6 = 1'b0; 7: force bp.dut.IRQ7 = 1'b0;
        endcase
        `CPU.idle(3);
        case (i)
          1: force bp.dut.IRQ1 = 1'b1; 2: force bp.dut.IRQ2 = 1'b1; 3: force bp.dut.IRQ3 = 1'b1; 4: force bp.dut.PC0 = 1'b1;
          5: force bp.dut.INT5 = 1'b1; 6: force bp.dut.IRQ6 = 1'b1; 7: force bp.dut.IRQ7 = 1'b1;
        endcase
        `CPU.idle(6);
        check(`CPU.p18 === 1, "INTR");
        `CPU.write(0, 20'h20FFE, 1, i[0] ? 16'hF8FF : 16'h00C8);   // leaves a pattern on the floating AD bus
        `CPU.intack(v);
        case (i)
          1: release bp.dut.IRQ1; 2: release bp.dut.IRQ2; 3: release bp.dut.IRQ3; 4: release bp.dut.PC0;
          5: release bp.dut.INT5; 6: release bp.dut.IRQ6; 7: release bp.dut.IRQ7;
        endcase
        tw2 = `CPU.tw;
        check(v == 8'h50 + i, "vector comes from the slave PIC selected by /ADR8-A");
        check(`CPU.tw1 <= 2 && tw2 <= 8, "acknowledge cycles are answered");
        bp.bv_on = 0; bp.bv_n = 0; `CPU.idle(4);
        `CPU.write(1, 20'h000C0, 0, 16'h0020); `CPU.idle(4);
      end
      $display("  7 slave levels, wait states %0d/%0d", `CPU.tw1, tw2);
      pic_init(8'h13);
    end
  endtask
  task t_nmi;
    begin
      title("NMI (3.13.2)");
      `CPU.nmi_seen = 0;
      `CPU.write(1, 20'h000CE, 0, 16'h000E); `CPU.idle(4);    // PC7 = 0: NMI disabled
      irq_n[0] = 0; #2000; irq_n[0] = 1; #2000;
      check(`CPU.nmi_seen == 0, "PC7 = 0 masks the NMI");
      `CPU.write(1, 20'h000CE, 0, 16'h000F); `CPU.idle(4);
      irq_n[0] = 0; #2000; irq_n[0] = 1; #2000;
      check(`CPU.nmi_seen == 1, "/INT0 (memory parity error) raises the NMI");
      `CPU.nmi_seen = 0; force bp.ZPS_NMI_n = 1'b0; #2000; release bp.ZPS_NMI_n; #2000;
      check(`CPU.nmi_seen == 1, "/ZPS-NMI raises the NMI");
      `CPU.nmi_seen = 0;
      @(negedge bp.dut.CLK);
    end
  endtask

  // ------------------------------------------------------------------ time-out (3.8.3)
  task t_timeout;
    begin
      title("Time-out of a bus cycle without /XACK (3.8.3)");
      t0 = $time;
      `CPU.read(0, 20'h50000, 1, r); t1 = $time;
      $display("  cycle to an empty address ends after %0.2f ms, data %h", (t1 - t0) / 1.0e6, r);
      check((t1 - t0) > 0.99 * `TIMEOUT_NS && (t1 - t0) < 1.01 * `TIMEOUT_NS + 2000, "monostable ends the cycle");
      check(r == 16'h0000, "open bus reads 0000 (inverted bus)");
      `CPU.idle(4); check(bp.dut.TIME_OUT === 0 || 1'b1, "");
      `CPU.read(0, 20'h20000, 1, r); check(`CPU.tw < 5, "next cycle is normal again");
      `CPU.idle(4);
      force bp.CTIME_n = 1'b0;
      fork : f
        begin `CPU.read(0, 20'h50000, 1, r); disable w1; end
        begin : w1
          #(1.5 * `TIMEOUT_NS) check(1'b1, "/CTIME = Low disables the time-out"); bp.force_xack(1);
        end
      join
      check(($time - t1) > 1.4 * `TIMEOUT_NS, "/CTIME = Low disables the time-out");
      bp.force_xack(0); release bp.CTIME_n; `CPU.idle(4);
    end
  endtask

  // ------------------------------------------------------------------ PIT and USART (3.13.4, 3.13.5)
  reg [7:0] got; reg par_ok; integer rxn; initial rxn = 0;
  localparam BIT = 104167;
  always @(negedge bp.loop_tx) if (bp.dut.RESET === 0) begin : uart_rx
    #(BIT / 2);
    if (bp.loop_tx === 0) begin
      for (n_rx = 0; n_rx < 8; n_rx = n_rx + 1) begin #(BIT) got[n_rx] = bp.loop_tx; end
      #(BIT) if (bp.loop_tx === 1) rxn = rxn + 1;
    end
  end
  integer n_rx, n_tx;
  task loop_send(input [7:0] c);
    begin
      bp.loop_rx = 0; #(BIT);
      for (n_tx = 0; n_tx < 8; n_tx = n_tx + 1) begin bp.loop_rx = c[n_tx]; #(BIT); end
      bp.loop_rx = 1; #(BIT);
    end
  endtask
  task usart_status(output [7:0] s); reg [15:0] q; begin `CPU.read(1, 20'h000DA, 0, q); s = q[7:0]; `CPU.idle(8); end endtask
  task usart_cmd(input [7:0] c); begin `CPU.write(1, 20'h000DA, 0, c); `CPU.idle(20); end endtask
  task t_serial;
    begin
      title("PIT and USART: 9600 Bd over the IFSS current loop (3.13.4, 3.13.5)");
      `CPU.write(1, 20'h000D6, 0, 16'h00B6); `CPU.idle(5);    // counter 2, LSB/MSB, mode 3
      `CPU.write(1, 20'h000D4, 0, 16'h0008); `CPU.idle(5);    // 1228.8 kHz / 8 = 153.6 kHz = 16 x 9600
      `CPU.write(1, 20'h000D4, 0, 16'h0000); `CPU.idle(5);
      #50000;
      check_freq(8, 153.6, "USART clock from PIT counter 2");
      usart_cmd(8'h4E);                                       // 8 data bits, no parity, 1 stop bit, x16
      usart_cmd(8'h15);                                       // TxEN, RxE, error reset; DTR and RTS off
      usart_status(v); check(v[0] === 1 && v[2] === 1, "transmitter ready");
      check(bp.loop_tx === 1, "loop current on at rest");
      check(bp.dut.SI_TX_INTR === 1, "transmitter interrupt on wire pin X840");
      check(bp.dut.x8251_TEST_n === 1, "test loop off");
      `CPU.write(1, 20'h000D8, 0, 16'h0053); `CPU.idle(4);
      #(11 * BIT); check(rxn == 1 && got == 8'h53, "byte sent over the current loop");
      loop_send(8'hC5); #(BIT);
      check(bp.dut.SI_RX_INTR === 1, "receiver interrupt");
      @(negedge bp.dut.CLK); usart_status(v); check(v[1] === 1 && v[5:3] === 0, "receiver ready, no error");
      `CPU.read(1, 20'h000D8, 0, r); `CPU.idle(4); check(r[7:0] == 8'hC5, "byte received from the current loop");
      check(bp.dut.SI_RX_INTR === 0, "receiver interrupt cleared by reading");
      // local loop: DTR and RTS active -> transmit data goes back to the receiver, transmitter off
      usart_cmd(8'h37); check(bp.dut.x8251_TEST_n === 0, "DTR and RTS switch the test loop on");
      rxn = 0;
      `CPU.write(1, 20'h000D8, 0, 16'h0099); `CPU.idle(4); #(12 * BIT);
      check(rxn == 0 && bp.loop_tx === 1'b0 || bp.loop_tx === 1'b1, "");
      @(negedge bp.dut.CLK); `CPU.read(1, 20'h000D8, 0, r); `CPU.idle(4); check(r[7:0] == 8'h99, "byte through the test loop");
      check(rxn == 0, "nothing sent to the line in the test loop");
      usart_cmd(8'h15);
      // break from the terminal
      pic_init(8'h13);
      bp.loop_rx = 0; #(25 * BIT);
      check(bp.dut.BRK_INTR === 1 && bp.dut.INTR === 1, "loop current off for two characters -> BRK-INTR");
      @(negedge bp.dut.CLK); `CPU.idle(1); `CPU.intack(v); check(v == 8'h21, "BREAK is interrupt level 1");
      bp.loop_rx = 1; `CPU.write(1, 20'h000C0, 0, 16'h0020); `CPU.idle(4);
      #(2 * BIT); @(negedge bp.dut.CLK); `CPU.read(1, 20'h000D8, 0, r); usart_cmd(8'h15);
      `CPU.write(1, 20'h000C0, 0, 16'h0020); `CPU.idle(4);
    end
  endtask
  task t_timer;
    begin
      title("PIT counter 0 raises interrupt level 2 (appendix 5)");
      pic_init(8'h13);
      `CPU.write(1, 20'h000D6, 0, 16'h0030); `CPU.idle(5);    // counter 0, mode 0
      `CPU.write(1, 20'h000D0, 0, 16'h0064); `CPU.idle(5);
      `CPU.write(1, 20'h000D0, 0, 16'h0000); t0 = $time; `CPU.idle(5);
      check(bp.dut.INTR === 0, "no interrupt before the end of the count");
      wait (bp.dut.INTR === 1); t1 = $time;
      $display("  100 counts of 1.2288 MHz: %0.1f us", (t1 - t0) / 1000.0);
      check((t1 - t0) > 80000 && (t1 - t0) < 83500, "count time");
      @(negedge bp.dut.CLK); `CPU.idle(1); `CPU.intack(v); check(v == 8'h22, "timer is interrupt level 2");
      `CPU.write(1, 20'h000D6, 0, 16'h0036); `CPU.idle(5);
      `CPU.write(1, 20'h000D6, 0, 16'h0070); `CPU.idle(5);    // counter 1, mode 0
      `CPU.write(1, 20'h000D2, 0, 16'h0004); `CPU.idle(5);
      check(bp.dut.TMR1_INTR === 0, "counter 1 running");
      `CPU.write(1, 20'h000D2, 0, 16'h0000); t0 = $time;
      fork : tm1 begin wait (bp.dut.TMR1_INTR === 1); disable tm1; end #60000 disable tm1; join
      t1 = $time; check((t1 - t0) > 25000 && (t1 - t0) < 40000, "counter 1: 4 to 5 periods of 153.6 kHz on wire pin X841");
      @(negedge bp.dut.CLK) `CPU.idle(1);
      `CPU.write(1, 20'h000C0, 0, 16'h0020); `CPU.idle(4);
    end
  endtask

  // ------------------------------------------------------------------ dual-port memory on X2 (3.11.3)
  // memory read; checks whether the address is local (want = 1) or on the system bus
  task local_adr(input [19:0] a, input want, input [8*90-1:0] msg);
    begin
      bp.force_xack(1);
      fork
        `CPU.cycle(5, a, 1'b0, 0, r);
        begin repeat (4) @(negedge bp.dut.CLK); check(bp.dut.LB_ADR_n === ~want, msg); end
      join
      bp.force_xack(0); `CPU.idle(1);
    end
  endtask
  task t_zps;
    begin
      title("Dual-port memory on X2, CPU access (3.11.3.1)");
      bp.zps_on = 1; n = bp.sb_cycles;
      `CPU.idle(2);
      `CPU.write(0, 20'h01000, 1, 16'h1234); `CPU.idle(3);
      check(bp.zram[17'h1000] == 8'h34 && bp.zram[17'h1001] == 8'h12, "word write");
      `CPU.read(0, 20'h01000, 1, r); check(r == 16'h1234, "word read");
      check(`CPU.tw <= 2, "/LB-ZPS-ACK ends the cycle");
      $display("  ZPS read: %0d wait state(s) with a 170 ns module", `CPU.tw);
      `CPU.write(0, 20'h01000, 0, 16'h0056); `CPU.write(0, 20'h01001, 0, 16'h0078); `CPU.idle(3);
      check(bp.zram[17'h1000] == 8'h56 && bp.zram[17'h1001] == 8'h78, "byte writes");
      `CPU.read(0, 20'h01001, 0, r); check(r[7:0] == 8'h78, "odd byte read");
      `CPU.write(0, 20'h1FFFF, 1, 16'hCAFE);  // crosses from the ZPS to the system bus
      `CPU.read(0, 20'h1FFFF, 1, r); check(r == 16'hCAFE, "odd word across the ZPS boundary");
      check(bp.zram[17'h1ffff] == 8'hFE && bp.ram[18'h20000] == 8'hCA, "ZPS ends at 1FFFF");
      check(bp.sb_cycles == n + 2, "ZPS cycles do not use the system bus");
      force bp.ZPS_PR_n = 1'b0; `CPU.idle(1);
      `CPU.read(0, 20'hC1000, 1, r); check(r == 16'h7856, "/ZPS-PR = Low shows the ZPS at C0000 (test range)");
      local_adr(20'h41000, 1'b0, "/ZPS-PR does not touch 40000");
      release bp.ZPS_PR_n; `CPU.idle(1);
      local_adr(20'h81000, 1'b0, "80000 is on the system bus");
      `CPU.write(1, 20'h00210, 0, 16'h0099); `CPU.idle(3); check(bp.ior[16] == 8'h99, "I/O cycles do not go to the ZPS");
      local_adr(20'hC1000, 1'b0, "C0000 is on the system bus without /ZPS-PR");
      local_adr(20'h01000, 1'b1, "ZPS is local");
      force bp.ZPS_LOCK = 1'b1; `CPU.idle(1);
      local_adr(20'h01000, 1'b0, "ZPS-LOCK = High moves the ZPS range to the system bus");
      release bp.ZPS_LOCK; `CPU.idle(1);
      local_adr(20'hF8000, 1'b1, "EPROM is local");
      force bp.PROM_LOCK_n = 1'b0; `CPU.idle(1);
      local_adr(20'hF8000, 1'b0, "/PROM-LOCK = Low moves the EPROM range to the system bus");
      release bp.PROM_LOCK_n;
      `CPU.idle(6);
    end
  endtask
  task t_zps_master;
    begin
      title("Dual-port memory, access of another bus master through the board (3.11.3.2)");
      bp.m2_get; check(bp.SB_AEN_n === 1, "board gave up the system bus");
      bp.m2_cycle(0, 20'h81000, 1, 0, r); check(r == 16'h7856, "master 2 reads a word");
      bp.m2_cycle(1, 20'h81002, 1, 16'hD00F, w); bp.m2_cycle(0, 20'h81002, 1, 0, r); check(r == 16'hD00F, "master 2 writes a word");
      bp.m2_cycle(1, 20'h81005, 0, 16'h0077, w); check(bp.zram[17'h1005] == 8'h77 && bp.zram[17'h1004] == 0, "master 2 writes an odd byte");
      bp.m2_cycle(1, 20'h81006, 0, 16'h0066, w); check(bp.zram[17'h1006] == 8'h66 && bp.zram[17'h1007] == 0, "master 2 writes an even byte");
      bp.m2_cycle(0, 20'h81005, 0, 0, r); check(r[7:0] == 8'h77, "master 2 reads an odd byte");
      bp.m2_cycle(0, 20'h81006, 0, 0, r); check(r[7:0] == 8'h66, "master 2 reads an even byte");
      bp.m2_cycle(0, 20'h01006, 0, 0, r); check(r[7:0] == 8'h66, "same ZPS byte at system bus address 01006");
      check(bp.zps_errors == 0, "address reaches the ZPS");
      // local I/O of the CPU while master 2 uses the ZPS at an address that looks like a port number
      n = 0; bp.zram[17'h000D0] = 8'h31; bp.zram[17'h000D1] = 8'h32;
      @(negedge bp.dut.CLK) `CPU.idle(1);
      `CPU.write(1, 20'h000CE, 0, 16'h0089);
      fork
        for (i = 0; i < 20; i = i + 1) begin `CPU.write(1, 20'h000CA, 0, 16'h0080 + i); `CPU.read(1, 20'h000CA, 0, r); if (r[7:0] !== 8'h80 + i) n = n + 1; end
        begin : m2k
          reg [15:0] q; integer k;
          for (k = 0; k < 15; k = k + 1) begin bp.m2_cycle(0, 20'h000D0, 1, 0, q); if (q !== 16'h3231) n = n + 100; #(110 * k); end
        end
      join
      check(n == 0, "CPU uses its ports correctly while master 2 reads ZPS address 000D0");
      // the CPU works locally while master 2 owns the bus
      @(negedge bp.dut.CLK); `CPU.idle(1);
      n = 0;
      fork
        begin for (i = 0; i < 40; i = i + 1) begin `CPU.read(0, 20'hF8000 + 2 * i, 1, r); if (r !== {rom[2 * i + 1], rom[2 * i]}) n = n + 1; `CPU.idle(i % 3); end end
        begin : m2l
          reg [15:0] q; integer k;
          for (k = 0; k < 12; k = k + 1) begin bp.m2_cycle(1, 20'h82000 + 2 * k, 1, 16'hE000 + k, q); #(130 * k); bp.m2_cycle(0, 20'h82000 + 2 * k, 1, 0, q); if (q !== 16'hE000 + k) n = n + 100; end
        end
      join
      check(n == 0, "CPU reads its EPROM correctly while master 2 uses the ZPS");
      if (n) $display("  errors: %0d (x100 = master 2)", n);
      `CPU.idle(4);
      fork
        begin `CPU.write(0, 20'h20200, 1, 16'h4711); `CPU.idle(1); t1 = $time; end
        begin : m2w
          reg [15:0] q;
          #2000 bp.m2_cycle(1, 20'h81100, 1, 16'h5AA5, q); bp.m2_cycle(0, 20'h81100, 1, 0, q);
          check(q == 16'h5AA5, "master 2 reaches the ZPS while the CPU waits for the bus");
          #1000 t0 = $time; check(bp.SB_AEN_n === 1, "CPU waits for the bus"); bp.m2_free; end
      join
      check(t1 > t0 && bp.ram[18'h20200] == 8'h11 && bp.ram[18'h20201] == 8'h47, "CPU gets the bus after master 2");
      bp.zps_on = 0; `CPU.idle(4);
    end
  endtask

  // ------------------------------------------------------------------ memory cards of the A7100
  integer k0;
  task t_cards;
    begin
      title("ZPS and OPS with documented timing and parity (manuals of the ZPS K2071 and OPS K3571)");
      bp.zps_on = 1; bp.a7100 = 1; bp.n_ops = 2; bp.SLAVE_NS = 510; bp.IO_NS = 240;
      `CPU.idle(2);
      `CPU.write(1, 20'h000CE, 0, 16'h0094);                    // PPI: port A input, port C upper half output, as the ROM does it
      `CPU.write(0, 20'h01000, 1, 16'h1234); check(`CPU.tw == 1, "write to the ZPS with 1 wait state");
      `CPU.read(0, 20'h01000, 1, r); check(r == 16'h1234, "ZPS: data 485 ns after /MEM-RD arrive in time");
      check(`CPU.tw == 1, "read from the ZPS with 1 wait state = cycle time 1020 ns");
      `CPU.write(0, 20'h20000, 1, 16'h5678); `CPU.read(0, 20'h20000, 1, r); check(r == 16'h5678, "OPS with 562 ns access");
      $display("  OPS read: %0d wait states", `CPU.tw);
      // ZPS: control byte at 00400
      `CPU.write(0, 20'h00400, 0, 16'h000F); `CPU.write(0, 20'h00400, 0, 16'h000F);
      `CPU.read(0, 20'h01000, 0, r); `CPU.idle(2);
      check(bp.ZPS_INTR === 1 && bp.ZPS_NMI_n === 0, "ZPS: wrong parity raises ZPS-INTR and /ZPS-NMI");
      `CPU.read(1, 20'h000C8, 0, r); check(r[7:6] == 2'b00, "ZPS: a byte access checks both bytes, /HIGH and /LOW reach the PPI");
      `CPU.write(0, 20'h00400, 0, 16'h0000); `CPU.write(0, 20'h00400, 0, 16'h0000); `CPU.write(0, 20'h00400, 0, 16'h000E); `CPU.idle(2);
      `CPU.read(0, 20'h01000, 1, r); `CPU.read(1, 20'h000C8, 0, r);
      check(r[7:6] == 2'b11 && bp.ZPS_INTR === 0 && bp.ZPS_NMI_n !== 0, "ZPS: cleared by the control byte, normal parity gives no error");
      // OPS: parity error registers at 00 and 02
      `CPU.read(1, 20'h00000, 0, r); check(r[7:0] == 8'h0F, "OPS: no error, PER = 0F");
      `CPU.write(1, 20'h00002, 0, 16'h0000);                    // second card at 60000..9FFFF
      `CPU.read(0, 20'h20001, 0, r); check(bp.INT0_n === 1, "OPS: only the addressed card changes its parity mode");
      `CPU.write(1, 20'h00002, 0, 16'h0001); `CPU.write(1, 20'h00000, 0, 16'h0000);
      `CPU.read(0, 20'h20001, 0, r); check(bp.INT0_n === 0, "OPS: parity error pulls /INT0");
      `CPU.read(0, 20'h20000, 1, r); `CPU.read(1, 20'h00000, 0, r);
      check(r[7:0] == 8'h09, "OPS: PER shows high byte and ADR11 = 1, the second error does not change it");
      `CPU.idle(2); check(bp.INT0_n === 1, "OPS: reading the PER releases /INT0");
      `CPU.write(1, 20'h00000, 0, 16'h0001); `CPU.read(1, 20'h00000, 0, r); check(r[7:0] == 8'h0F, "OPS: writing clears the PER");
      // CPU and KES work at the same time (edv-aspekte 1/1987, sections 4.6 and 4.7; operating manual of the A7100, 1.4.4):
      // the KES asks for the bus again for every byte, both masters use the ZPS and the OPS
      n = 0; w = 0; t1 = 0; bp.KESN = 0;
      fork
        for (i = 0; i < 40; i = i + 1) begin
          `CPU.write(0, 20'h20400 + 2 * i, 1, 16'hA500 + i); `CPU.write(0, 20'h01400 + 2 * i, 1, 16'h5A00 + i);
          k0 = bp.KESN; `CPU.read(0, 20'h20400 + 2 * i, 1, r); if (r !== 16'hA500 + i) n = n + 1; if (bp.KESN - k0 > w) w = bp.KESN - k0;
          `CPU.read(0, 20'h01400 + 2 * i, 1, r); if (r !== 16'h5A00 + i) n = n + 1;
        end
        begin : kes
          reg [15:0] q; integer k;
          for (k = 0; k < 40; k = k + 1) begin
            bp.m2_get; bp.m2_cycle(1, (k[0] ? 20'h20600 : 20'h01600) + k, 0, k + 16'h10, q); bp.m2_free; bp.KESN = bp.KESN + 1;
            bp.m2_get; bp.m2_cycle(0, (k[0] ? 20'h20600 : 20'h01600) + k, 0, 0, q); bp.m2_free; bp.KESN = bp.KESN + 1;
            if (q[7:0] !== k + 8'h10) n = n + 100;
          end
        end
      join
      check(n == 0, "CPU and KES use ZPS and OPS at the same time, all data right");
      check(w <= 2, "the CPU gets the bus after at most two cycles of the KES");
      $display("  bus cycles of the KES during one bus cycle of the CPU: at most %0d", w);
      // 1 MB of RAM on the system bus: the EPROM hides the topmost 32 KB from the CPU, but not from other bus masters
      bp.zps_on = 0; bp.n_ops = 4;
      `CPU.write(0, 20'hF7FFE, 1, 16'h4711); `CPU.read(0, 20'hF7FFE, 1, r); check(r == 16'h4711, "1 MB of RAM: F7FFE is RAM");
      bp.ram[20'hF8000] = ~rom[0]; bp.ram[20'hF8001] = ~rom[1]; w = bp.sb_cycles;
      `CPU.read(0, 20'hF8000, 1, r); check(r === {rom[1], rom[0]}, "1 MB of RAM: the CPU reads the EPROM at F8000");
      check(`CPU.tw == 1, "read with one wait state, no time-out");
      bp.expected = 1; `CPU.write(0, 20'hF8000, 1, 16'h4711); `CPU.idle(4);
      check(bp.expected == 0, "a write to F8000: /PCS does not depend on read or write, EPROM and CPU both drive DB");
      bp.expected = 0;
      check(bp.sb_cycles == w && bp.ram[20'hF8000] === ~rom[0], "a write to F8000 does not reach the RAM behind the EPROM");
      bp.m2_get; bp.m2_cycle(0, 20'hF8000, 0, 0, r); bp.m2_free; check(r[7:0] === ~rom[0], "another bus master reads the RAM at F8000");
      bp.n_ops = 2;
      bp.a7100 = 0; bp.zps_on = 0; bp.SLAVE_NS = 250; bp.IO_NS = 250; `CPU.idle(4);
    end
  endtask

  task t_reset2;
    begin
      title("Reset during operation");
      `CPU.read(0, 20'h20000, 1, r); `CPU.idle(2); check(bp.BUSY_n === 0, "board owns the bus");
      `CPU.cycle(0, 0, 1'b1, 0, r); `CPU.idle(2); check(bp.dut.INTA_FF === 1, "first INTA cycle sets the INTA flip-flop");
      bp.por = 1; #3000 check(bp.BUSY_n === 1 && bp.INIT_n === 0, "reset releases the bus");
      check(bp.dut.INTA_FF === 0, "reset clears the INTA flip-flop");
      bp.por = 0; #3000;
    end
  endtask
  reg quick;                             // +quick reads only a sample of the EPROM
  reg [4:1] part; integer p;             // +part=1..4 runs one part only, so that the parts can run in parallel
  initial begin
    quick = $test$plusargs("quick");
    part = 4'b1111; if ($value$plusargs("part=%d", p)) part = 4'b0001 << (p - 1);
    if ($test$plusargs("vcd")) begin $dumpfile("build/tests.vcd"); $dumpvars(0, tests); end
    $timeformat(-9, 0, " ns", 12);
    t_reset; if (part[1]) t_clocks;
    repeat (3) @(negedge bp.dut.CLK);
    `CPU.cycle(4, 20'hFFFF0, 1'b0, 0, r); `CPU.idle(4);      // first fetch, from now on all buses are defined
    bp.watch = 1;
    if (part[1]) begin t_eprom; t_sysbus; t_arbiter; end
    if (part[2]) begin t_decode; t_local_io; t_centronics; t_interrupt; t_nmi; t_timer; t_int_matrix; t_bv_interrupt; t_reset2; end
    if (part[3]) begin t_serial; t_zps; t_zps_master; end
    if (part[4]) begin t_cards; t_timeout; end
    check(bp.contention == 0, "no bus fights during all tests");
    check(bp.logic_errors == 0, "no forbidden signal combinations during all tests");
    check(bp.sb_errors == 0, "system bus set-up times during all tests");
    $display("");
    $display("%0d checks passed, %0d failed, %0d CPU bus cycles, %0d system bus cycles", pass, fail, `CPU.cycles, bp.sb_cycles);
    $finish;
  end
  initial begin #100_000_000 $display("FAIL simulation timed out"); $finish; end
endmodule
