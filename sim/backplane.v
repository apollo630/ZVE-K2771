// The world around the board: MMS16 backplane with a memory/I-O slave and a second bus master,
// a dual-port memory (ZPS) on X2, and wire bundles that make the signals readable for the tests.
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
  reg [7:0] ram[0:262143];
  reg [7:0] ior[0:255];
  integer i;
  initial begin for (i = 0; i < 262144; i = i + 1) ram[i] = 8'h00; for (i = 0; i < 256; i = i + 1) ior[i] = 8'h00; end
  wire [19:0] sa = ~adr_n;
  wire [15:0] sd = ~dat_n;
  wire rd = ~MRDC_n | ~IORC_n, wr = ~MWTC_n | ~IOWC_n, io = ~IORC_n | ~IOWC_n;
  reg ops; initial ops = $test$plusargs("ops");      // A7100 set-up for cosim.v: 256 KB memory at 00000
  // parity error register of the memory module at I/O address 0000 as the self test expects it: bit 3 = present, bits 0 and 1 = 0
  // after an error; writing 0 forces wrong parity, writing 1 is normal operation and clears the error. The error uses /INT0.
  reg par_bad, par_err; initial begin par_bad = 0; par_err = 0; end
  assign INT0_n = (ops && par_err) ? 1'b0 : 1'bz;
  wire hit = io ? (sa[15:8] == 8'h02 || (ops && sa[15:1] == 0)) : (sa[19:18] == 0 && !(sa[17] == 0 && zps_on));
  reg [15:0] sq; reg sq_en, xack; reg [19:0] la; reg lbhe;
  integer sb_errors, sb_cycles; time t_adr, t_dat;
  parameter SLAVE_NS = 250;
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
    if (hit) begin
      #(SLAVE_NS);
      if (rd) begin
        if (!io && par_bad) par_err = 1;
        if (io && la[15:1] == 0) ior[0] = par_err ? 8'h0c : 8'h0f;
        if (io) sq = lbhe ? {ior[la[7:0] | 8'd1], ior[la[7:0]]} : {8'hff, ior[la[7:0]]};
        else sq = lbhe ? {ram[la[17:0] | 18'd1], ram[la[17:0]]} : {8'hff, ram[la[17:0]]};
        sq_en = 1;
      end
      #50 if (!(rd | wr)) begin sq_en = 0; disable slave; end   // ended by force_xack
      xack = 1;
      if (wr) begin
        if (io && la[15:0] == 0) begin par_bad = ~sd[0]; par_err = 0; end
        if (io) begin ior[la[7:0]] = sd[7:0]; if (lbhe) ior[la[7:0] | 8'd1] = sd[15:8]; end
        else begin ram[la[17:0]] = sd[7:0]; if (lbhe) ram[la[17:0] | 18'd1] = sd[15:8]; end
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

  // ---- dual-port memory module on X2 (behaves like the ZPS K 2071): 128 KB at 00000 for the CPU, at 00000 and 80000
  //      for other masters
  reg [7:0] zram[0:131071];
  initial for (i = 0; i < 131072; i = i + 1) zram[i] = 8'h00;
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
  task z_write; begin if (!AB0) zram[{ab[16:1], 1'b0}] = db[7:0]; if (AB0 || !MBHEN_n) zram[{ab[16:1], 1'b1}] = db[15:8]; end endtask
  // CPU access
  always @(negedge MEM_RD_n) if (zps_on && !z_sb && !LB_ZPS_REQ_n) begin
    #150 zq = {zram[{ab[16:1], 1'b1}], zram[{ab[16:1], 1'b0}]}; #20 z_ack = 1; @(posedge MEM_RD_n) #20 z_ack = 0;
  end
  always @(negedge ADV_MEM_WRT_n) if (zps_on && !z_sb && !LB_ZPS_REQ_n) begin
    #180 z_ack = 1; @(posedge ADV_MEM_WRT_n) z_write; #20 z_ack = 0;
  end
  // Access of the second master through the CPU board. The module waits for the trailing edge of /CLK-T4 (X2:B25):
  // at that moment the CPU has taken its data, or it is in a wait state for the system bus. In the second case
  // /SB-RAM-MODE resets the wait generator of the board and the CPU cycle continues afterwards.
  reg cpu_busy; initial cpu_busy = 0;
  always @(negedge ALES_n) cpu_busy = 1;
  always @(posedge CLK_T4_n) cpu_busy = 0;
  wire z_sel = zps_on && m2_own && (sa[18:17] == 0) && (~MRDC_n | ~MWTC_n);
  always @(posedge z_sel) begin
    wait (LB_ZPS_REQ_n && !cpu_busy);
    z_sb = 1; #150;                                   // local bus of the CPU board switches over
    z_rd = ~MRDC_n; #20 z_den = 1; #100;
    if (ab !== sa || LB_ZPS_REQ_n !== 1'b1) zps_errors = zps_errors + 1;
    if (z_rd) begin zq = {zram[{ab[16:1], 1'b1}], zram[{ab[16:1], 1'b0}]}; #60; end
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
  task report(input [8*5-1:0] n, input integer dt); begin contention = contention + 1; if (contention < 20) $display("%t bus fight on %0s for %0d ns", $time, n, dt); end endtask
endmodule
