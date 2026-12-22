// The world around the board: MMS16 backplane with memory cards (OPS), an I/O slave and a second bus master,
// a dual-port memory (ZPS) on X2, and wire bundles that make the signals readable for the tests.
// Without plusargs the memory is a plain 256 KB slave for tests.v. +ops=N builds an A7100 with N OPS cards of 256 KB
// (0..3) above the ZPS, or from 00000 without ZPS; then the cards have parity checking and an error register each.
`timescale 1ns / 100ps

module backplane;
`include "build/ports.vh"
  board dut(`BOARD_PORTS);

  // ---- bundles, active High view of the inverted system bus
  wire [19:0] adr_n = {ADR13_n, ADR12_n, ADR11_n, ADR10_n, ADRF_n, ADRE_n, ADRD_n, ADRC_n, ADRB_n, ADRA_n,
                       ADR9_n, ADR8_n, ADR7_n, ADR6_n, ADR5_n, ADR4_n, ADR3_n, ADR2_n, ADR1_n, ADR0_n};
  wire [15:0] dat_n = {DATF_n, DATE_n, DATD_n, DATC_n, DATB_n, DATA_n, DAT9_n, DAT8_n,
                       DAT7_n, DAT6_n, DAT5_n, DAT4_n, DAT3_n, DAT2_n, DAT1_n, DAT0_n};
  wire [19:0] ab = {AB13, AB12, AB11, AB10, ABF, ABE, ABD, ABC, ABB, ABA, AB9, AB8, AB7, AB6, AB5, AB4, AB3, AB2, AB1, AB0};
  wire [15:0] db = {DBF, DBE, DBD, DBC, DBB, DBA, DB9, DB8, DB7, DB6, DB5, DB4, DB3, DB2, DB1, DB0};
  pullup(ADR0_n); pullup(ADR1_n); pullup(ADR2_n); pullup(ADR3_n); pullup(ADR4_n);
  pullup(ADR5_n); pullup(ADR6_n); pullup(ADR7_n); pullup(ADR8_n); pullup(ADR9_n);
  pullup(ADRA_n); pullup(ADRB_n); pullup(ADRC_n); pullup(ADRD_n); pullup(ADRE_n);
  pullup(ADRF_n); pullup(ADR10_n); pullup(ADR11_n); pullup(ADR12_n); pullup(ADR13_n);
  pullup(DAT0_n); pullup(DAT1_n); pullup(DAT2_n); pullup(DAT3_n); pullup(DAT4_n);
  pullup(DAT5_n); pullup(DAT6_n); pullup(DAT7_n); pullup(DAT8_n); pullup(DAT9_n);
  pullup(DATA_n); pullup(DATB_n); pullup(DATC_n); pullup(DATD_n); pullup(DATE_n);
  pullup(DATF_n);
  pullup(MRDC_n); pullup(MWTC_n); pullup(IORC_n); pullup(IOWC_n); pullup(INTA_n); pullup(BHEN_n);
  pullup(XACK_n); pullup(BUSY_n); pullup(CBRQ_n); pullup(BREQ_n);
  pullup(INT0_n); pullup(INT1_n); pullup(INT2_n); pullup(INT3_n);
  pullup(INT4_n); pullup(INT5_n); pullup(INT6_n); pullup(INT7_n);

  // ---- power-on reset (stands for the RC network R15/C3)
  reg por; assign AUX_RESET_n = por ? 1'b0 : 1'bz;
  initial begin por = 1; #20000 por = 0; end

  // ---- bus arbitration: board has priority unless the second master wants the bus
  reg m2_want, m2_cbrq; initial begin m2_want = 0; m2_cbrq = 1; end
  assign BPRN_n = m2_want;
  assign CBRQ_n = (m2_want && m2_cbrq) ? 1'b0 : 1'bz;

  // ---- memory and I/O slave on the system bus: RAM 20000..3FFFF (and 00000..1FFFF without ZPS), I/O 0200..02FF
  reg zps_on; initial zps_on = 0;
  reg a7100; integer n_ops; initial begin n_ops = 1; a7100 = $value$plusargs("ops=%d", n_ops); end
  reg [7:0] ram[0:1048575];
  reg [7:0] ior[0:255];
  integer i;
  initial begin for (i = 0; i < 1048576; i = i + 1) ram[i] = 8'h00; for (i = 0; i < 256; i = i + 1) ior[i] = 8'h00; end
  wire [19:0] sa = ~adr_n;
  wire [15:0] sd = ~dat_n;
  wire rd = ~MRDC_n | ~IORC_n, wr = ~MWTC_n | ~IOWC_n, io = ~IORC_n | ~IOWC_n;
  wire [19:0] ops_a = sa - (zps_on ? 20'h20000 : 20'h00000);          // address counted from the first OPS card
  wire ops_mem = (sa[19:17] != 0 || !zps_on) && ops_a[19:18] < n_ops;
  // Parity of the OPS cards (manual of the OPS K3571, sections 2.2.4 and 3.7): a cell keeps the parity mode it was written
  // with, reading it in the other mode is an error. Parity error register (PER) at I/O address 00, 02, 40 or 42: write an
  // odd value = odd parity (normal), an even value = even parity; every write clears the error. Read: bits 0, 1 = 0 after an
  // error in the low, high byte, bit 2 = 0 if ADR11 was 1 at the error, bit 3 = 1, bits 4..7 = 0 (0F = no error). The error
  // pulls /INT0 until the PER is read or written; until then a second error does not change the register.
  reg pm[0:1048575];                                                    // 1 = written with inverted parity
  reg [3:0] per_inv, per_irq; reg [2:0] per_err[0:3];
  initial begin per_inv = 0; per_irq = 0; for (i = 0; i < 4; i = i + 1) per_err[i] = 0; for (i = 0; i < 1048576; i = i + 1) pm[i] = 0; end
  always @(negedge INIT_n) begin per_irq = 0; per_inv = 0; for (i = 0; i < 4; i = i + 1) per_err[i] = 0; end
  assign INT0_n = (a7100 && per_irq != 0) ? 1'b0 : 1'bz;
  wire [1:0] per_n = {sa[6], sa[1]};
  wire ops_per = a7100 && io && sa[15:7] == 0 && sa[5:2] == 0 && !sa[0] && per_n < n_ops;
  // disk controller KES: write only, reading ends with a time-out (A7100 operating manual, table 1.4.6.-2); 0101 = 2nd channel
  reg kes_on; initial kes_on = 0;
  wire hit = io ? (sa[15:8] == 8'h02 || ops_per || (kes_on && !IOWC_n && sa[15:1] == 15'h0080)) : (a7100 ? ops_mem : (sa[19:18] == 0 && !(sa[17] == 0 && zps_on)));
  // stuck data bits for the error scenarios of cosim.v: at stuck_a the bits of stuck_m always read as 1
  reg [19:0] stuck_a; reg [7:0] stuck_m; initial begin stuck_a = 0; stuck_m = 0; end
  function [7:0] mcell(input [19:0] a); mcell = ram[a] | (a == stuck_a ? stuck_m : 8'h00); endfunction
  task ops_read;                                                        // parity check of the bytes that are read
    reg [1:0] c, e;
    begin
      c = ops_a[19:18];
      e = {lbhe && pm[la | 20'd1] !== per_inv[c], pm[la] !== per_inv[c]};
      if (!lbhe && la[0]) e = {e[0], 1'b0};                             // odd byte on /DAT0-7
      if (e != 0 && !per_irq[c]) begin per_err[c] = {la[17], e}; per_irq[c] = 1; end
    end
  endtask
  reg [15:0] sq; reg sq_en, xack; reg [19:0] la; reg lbhe;
  integer sb_errors, sb_cycles; time t_adr, t_dat;
  // Access time of the slave. A7100: OPS memory 562 ns, PER 293 ns at most (OPS manual, section 2.1), measured from the
  // command to /XACK, which follows the data after 50 ns here.
  integer SLAVE_NS, IO_NS; initial begin SLAVE_NS = 250; IO_NS = 250; #0 if (a7100) begin SLAVE_NS = 510; IO_NS = 240; end end
  initial begin sq_en = 0; xack = 0; sb_errors = 0; sb_cycles = 0; end
  assign {DATF_n, DATE_n, DATD_n, DATC_n, DATB_n, DATA_n, DAT9_n, DAT8_n} = (sq_en && lbhe) ? ~sq[15:8] : 8'bz;
  assign {DAT7_n, DAT6_n, DAT5_n, DAT4_n, DAT3_n, DAT2_n, DAT1_n, DAT0_n} = sq_en ? ~sq[7:0] : 8'bz;
  assign XACK_n = xack ? 1'b0 : 1'bz;
  reg fx; initial fx = 0; assign XACK_n = fx ? 1'b0 : 1'bz;      // /XACK on request of a test
  task force_xack(input x); fx = x; endtask
  always @(sa or BHEN_n) t_adr = $time;
  always @(sd) t_dat = $time;
  always @(posedge (rd | wr)) begin : slave
    sb_cycles = sb_cycles + 1;
    // Multibus rule: address and write data valid 50 ns before the command
    if ($time - t_adr < 50 || ^sa === 1'bx) begin sb_errors = sb_errors + 1; $display("%t system bus: address set-up %0d ns", $time, $time - t_adr); end
    if (wr && ($time - t_dat < 50)) begin sb_errors = sb_errors + 1; $display("%t system bus: data set-up %0d ns", $time, $time - t_dat); end
    la = sa; lbhe = ~BHEN_n;
    #1 if (hit) begin                                                   // after the decoding has settled
      #((io ? IO_NS : SLAVE_NS) - 1);
      if (rd) begin
        if (!io && a7100) ops_read;
        if (ops_per) begin sq = {8'hff, 5'b00001, ~per_err[per_n]}; per_irq[per_n] = 0; end
        else if (io) sq = lbhe ? {ior[la[7:0] | 8'd1], ior[la[7:0]]} : {8'hff, ior[la[7:0]]};
        else sq = lbhe ? {mcell(la | 20'd1), mcell(la)} : {8'hff, mcell(la)};
        sq_en = 1;
      end
      #50 if (!(rd | wr)) begin sq_en = 0; disable slave; end   // ended by force_xack
      xack = 1;
      if (wr) begin
        if (ops_per) begin per_inv[per_n] = ~sd[0]; per_err[per_n] = 0; per_irq[per_n] = 0; end
        else if (io && la[8]) ;                                         // KES: cosim.py knows what the CPU wrote
        else if (io) begin ior[la[7:0]] = sd[7:0]; if (lbhe) ior[la[7:0] | 8'd1] = sd[15:8]; end
        else begin
          ram[la] = sd[7:0]; pm[la] = per_inv[ops_a[19:18]];
          if (lbhe) begin ram[la | 20'd1] = sd[15:8]; pm[la | 20'd1] = per_inv[ops_a[19:18]]; end
        end
        t_dat = $time;
      end
      @(negedge (rd | wr));
      if (sa != la) begin sb_errors = sb_errors + 1; $display("%t system bus: address changed during the command", $time); end
      #15 sq_en = 0; xack = 0;
    end
  end

  // ---- slave PIC on the system bus: takes the cascade address from /ADR8-A and answers the second INTA cycle
  reg [2:0] bv_id; initial bv_id = 6;
  reg bv_on; reg [7:0] bv_vec; reg bv_en, bv_x; integer bv_n; initial begin bv_on = 0; bv_en = 0; bv_x = 0; bv_n = 0; bv_vec = 0; end
  assign {DAT7_n, DAT6_n, DAT5_n, DAT4_n, DAT3_n, DAT2_n, DAT1_n, DAT0_n} = bv_en ? ~bv_vec : 8'bz;
  assign XACK_n = bv_x ? 1'b0 : 1'bz;
  always @(negedge INTA_n) if (bv_on) begin
    bv_n = bv_n + 1;
    if (bv_n == 2 && sa[10:8] == bv_id) begin #1000 bv_en = 1; #50 bv_x = 1; @(posedge INTA_n) #15 bv_en = 0; bv_x = 0; bv_n = 0; end
  end

  // ---- second bus master (drives the bus only while it owns it)
  reg m2_own; reg [19:0] m2_a; reg [15:0] m2_d; reg m2_de, m2_bhe; reg [3:0] m2_cmd;  // {iowc, iorc, mwtc, mrdc}
  integer KESN; initial KESN = 0;                                       // cycles of the second master, counted by tests.v
  initial begin m2_own = 0; m2_a = 0; m2_d = 0; m2_de = 0; m2_bhe = 0; m2_cmd = 0; end
  assign BUSY_n = m2_own ? 1'b0 : 1'bz;
  assign {ADR13_n, ADR12_n, ADR11_n, ADR10_n, ADRF_n, ADRE_n, ADRD_n, ADRC_n, ADRB_n, ADRA_n,
          ADR9_n, ADR8_n, ADR7_n, ADR6_n, ADR5_n, ADR4_n, ADR3_n, ADR2_n, ADR1_n, ADR0_n} = m2_own ? ~m2_a : 20'bz;
  assign BHEN_n = m2_own ? ~m2_bhe : 1'bz;
  assign {DATF_n, DATE_n, DATD_n, DATC_n, DATB_n, DATA_n, DAT9_n, DAT8_n} = (m2_de && m2_bhe) ? ~m2_d[15:8] : 8'bz;
  assign {DAT7_n, DAT6_n, DAT5_n, DAT4_n, DAT3_n, DAT2_n, DAT1_n, DAT0_n} = m2_de ? ~m2_d[7:0] : 8'bz;
  assign {IOWC_n, IORC_n, MWTC_n, MRDC_n} = m2_own ? ~m2_cmd : 4'bz;
  task m2_get; begin m2_want = 1; wait (BUSY_n === 1'b1); @(negedge BCLK_n) #20 m2_own = 1; #200; end endtask
  task m2_free; begin #100 m2_own = 0; m2_want = 0; #200; end endtask
  task m2_cycle(input we, input [19:0] a, input word, input [15:0] wd, output [15:0] q);
    begin
      m2_a = a; m2_bhe = word; m2_d = wd; m2_de = we; #100;
      m2_cmd = we ? 4'b0010 : 4'b0001;
      wait (XACK_n === 1'b0); #60 q = sd;
      if (!word) q[15:8] = 0;
      m2_cmd = 0; #60 m2_de = 0; wait (XACK_n === 1'b1); #60;
    end
  endtask

  // ---- dual-port memory module on X2 (behaves like the ZPS K 2071): 128 KB at 00000 for the CPU and for other masters,
  //      for tests.v also at 80000 on the system bus
  // Control byte at memory address 00400, write only, cleared by /INIT, also stored in the memory cell (manual of the ZPS
  // K2071, sections 2.2.4 and 3.8): bit 0 = 1 even, 0 = odd parity; bits 1, 2, 3 = 1 enable /HIGH and /LOW (only together
  // with bit 2), ZPS-INTR, /ZPS-NMI; 0 clears and holds the error flip-flops. The cell itself still gets the old parity.
  // The module always reads whole words, so both bytes are checked with every access.
  reg [7:0] zram[0:131071]; reg zpm[0:131071];
  initial for (i = 0; i < 131072; i = i + 1) begin zram[i] = 8'h00; zpm[i] = 0; end
  reg [3:0] z_ctl; reg [1:0] z_err; reg z_intr, z_nmi; initial begin z_ctl = 0; z_err = 0; z_intr = 0; z_nmi = 0; end
  always @(negedge INIT_n) z_ctl = 0;
  always @(z_ctl) begin if (!z_ctl[1] || !z_ctl[2]) z_err = 0; if (!z_ctl[2]) z_intr = 0; if (!z_ctl[3]) z_nmi = 0; end
  assign HIGH_n = (zps_on && a7100) ? ~z_err[1] : 1'bz;
  assign LOW_n = (zps_on && a7100) ? ~z_err[0] : 1'bz;
  assign ZPS_INTR = (zps_on && a7100) ? z_intr : 1'bz;
  assign ZPS_NMI_n = (zps_on && a7100 && z_nmi) ? 1'b0 : 1'bz;
  function [7:0] zcell(input [16:0] a); zcell = zram[a] | (a == stuck_a ? stuck_m : 8'h00); endfunction
  reg [1:0] ze;
  task z_read; begin                                                    // word from the memory, parity check
    zq = {zcell({ab[16:1], 1'b1}), zcell({ab[16:1], 1'b0})};
    ze = {zpm[{ab[16:1], 1'b1}] !== z_ctl[0], zpm[{ab[16:1], 1'b0}] !== z_ctl[0]};
    if (ze != 0) begin if (z_ctl[1] && z_ctl[2]) z_err = z_err | ze; if (z_ctl[2]) z_intr = 1; if (z_ctl[3]) z_nmi = 1; end
  end endtask
  reg z_ack, z_sb, z_rd, z_den, z_x; reg [15:0] zq; reg [16:0] za; integer zps_errors;
  initial begin z_ack = 0; z_sb = 0; z_rd = 0; z_den = 0; z_x = 0; zps_errors = 0; end
  assign ZPS_LOCK = zps_on ? 1'b0 : 1'bz;     // High (pull-up on the board) keeps the ZPS range on the system bus
  assign LB_ZPS_ACK_n = (zps_on && z_ack) ? 1'b0 : 1'bz;
  assign SB_RAM_MODE_n = z_sb ? 1'b0 : 1'bz;
  assign SB_RAM_RD_n = z_rd ? 1'b0 : 1'bz;
  assign SB_RAM_DATA_EN_n = z_den ? 1'b0 : 1'bz;
  assign XACK_n = z_x ? 1'b0 : 1'bz;
  // data drivers: /ZPS-CS and ZPS-DIR come from the CPU board
  wire z_out = zps_on && ~ZPS_CS_n && ZPS_DIR && (z_sb ? z_rd : ~LB_ZPS_REQ_n & ~MEM_RD_n);
  assign #30 {DBF, DBE, DBD, DBC, DBB, DBA, DB9, DB8, DB7, DB6, DB5, DB4, DB3, DB2, DB1, DB0} = z_out ? zq : 16'bz;
  // odd bytes from the system bus arrive with /MBHEN = High, so AB0 = 1 selects the high byte as well
  task z_write; begin
    if (!AB0) begin zram[{ab[16:1], 1'b0}] = db[7:0]; zpm[{ab[16:1], 1'b0}] = z_ctl[0]; end
    if (AB0 || !MBHEN_n) begin zram[{ab[16:1], 1'b1}] = db[15:8]; zpm[{ab[16:1], 1'b1}] = z_ctl[0]; end
    if (ab[16:0] == 17'h00400) z_ctl = db[3:0];
  end endtask
  // CPU access. A7100: data 485 ns after /MEM-RD, /LB-ZPS-ACK is an early acknowledge 200 ns before (ZPS manual, sections
  // 2.1 and 3.7); until then the module sends wrong data (here: inverted).
  always @(negedge MEM_RD_n) if (zps_on && !z_sb && !LB_ZPS_REQ_n) begin
    if (a7100) begin zq = ~{zcell({ab[16:1], 1'b1}), zcell({ab[16:1], 1'b0})}; #285 z_ack = 1; #200 z_read; end
    else begin #150 z_read; #20 z_ack = 1; end
    if (!MEM_RD_n) @(posedge MEM_RD_n); #20 z_ack = 0;
  end
  always @(negedge ADV_MEM_WRT_n) if (zps_on && !z_sb && !LB_ZPS_REQ_n) begin
    #(a7100 ? 285 : 180) z_ack = 1; @(posedge ADV_MEM_WRT_n) z_write; #20 z_ack = 0;
  end
  // Access of the second master through the CPU board (ZPS manual, sections 3.3 and 3.4): /ALES blocks it, the leading edge
  // of /CLK-T4 (X2:B25) ends the block, a running access of the CPU to the ZPS continues it. The request then passes two
  // flip-flops of the memory clock (here 2 * 53 ns), so /SB-RAM-MODE comes when the CPU has taken its data, or while it
  // waits for the system bus. In the second case /SB-RAM-MODE resets the wait generator of the board and the CPU cycle
  // continues afterwards.
  reg cpu_busy, z_go; initial cpu_busy = 0;
  always @(negedge ALES_n) cpu_busy = 1;
  always @(negedge CLK_T4_n) cpu_busy = 0;
  wire z_sel = zps_on && m2_own && (sa[18:17] == 0) && !(a7100 && sa[19]) && (~MRDC_n | ~MWTC_n);
  always @(posedge z_sel) begin
    z_go = 0;
    while (!z_go) begin wait (LB_ZPS_REQ_n && !cpu_busy); #106 z_go = LB_ZPS_REQ_n && !cpu_busy; end
    z_sb = 1; #150;                                   // local bus of the CPU board switches over
    z_rd = ~MRDC_n; #20 z_den = 1; #100;
    if (ab !== sa || LB_ZPS_REQ_n !== 1'b1) zps_errors = zps_errors + 1;
    if (a7100) #360;                                  // 690 ns from the command to /XACK (ZPS manual, section 2.1)
    if (z_rd) begin z_read; #60; end
    else z_write;
    z_x = 1; @(negedge z_sel) #20 z_x = 0; z_den = 0; #20 z_rd = 0; #80 z_sb = 0;
  end

  // ---- signals that must never be active together
  integer logic_errors; initial logic_errors = 0;
  task logic_error(input [8*60-1:0] m); begin logic_errors = logic_errors + 1; if (logic_errors < 10) $display("%t %0s", $time, m); end endtask
  always @(posedge dut.CLK) if (watch) begin
    if (dut.LB_INTA === 1 && {dut.CS8259_n, dut.CS8255_n, dut.CS8253_n, dut.CS8251_n} !== 4'hF) logic_error("port selected during INTA");
    if (dut.LB_INTA === 1 && dut.ARLOCK_n !== 0) logic_error("arbiter not locked during INTA");
    if (dut.LB_INTA === 0 && dut.F_INTA_ACK_n !== 1) logic_error("/F-INTA-ACK outside INTA");
    if (dut.LB_INTA === 0 && dut.LB_INTA_DEN_n !== 1) logic_error("/LB-INTA-DEN outside INTA");
  end
  always @(negedge ALE_X1) if (watch && {dut.PCS0_n, dut.PCS1_n} !== 2'b11) logic_error("EPROM selected during ALE");

  // ---- contention watch: a level fight shows up as X on the buses
  integer contention; initial contention = 0;
  integer expected; initial expected = 0;                              // number of the next bus fights that a test wants to see
  reg watch; initial watch = 0;
  wire xdb = watch && has_x({4'h0, db});
  wire xad = watch && has_x({4'h0, dut.AHDS.ad});
  wire xab = watch && has_x(ab);
  wire xda = watch && has_x({4'h0, dat_n});
  wire xar = watch && has_x(adr_n);
  function has_x(input [19:0] v); integer q; begin has_x = 0; for (q = 0; q < 20; q = q + 1) if (v[q] === 1'bx) has_x = 1; end endfunction
  time t_x;
  always @(posedge xdb) begin t_x = $time; @(negedge xdb) if ($time - t_x > 45) report("DB", $time - t_x); end
  always @(posedge xad) begin t_x = $time; @(negedge xad) if ($time - t_x > 45) report("AD", $time - t_x); end
  always @(posedge xab) begin t_x = $time; @(negedge xab) if ($time - t_x > 45) report("AB", $time - t_x); end
  always @(posedge xda) begin t_x = $time; @(negedge xda) if ($time - t_x > 45) report("/DAT", $time - t_x); end
  always @(posedge xar) begin t_x = $time; @(negedge xar) if ($time - t_x > 45) report("/ADR", $time - t_x); end
  task report(input [8*5-1:0] n, input integer dt); begin if (expected > 0) expected = expected - 1; else begin contention = contention + 1; if (contention < 20) $display("%t bus fight on %0s for %0d ns", $time, n, dt); end end endtask
endmodule
