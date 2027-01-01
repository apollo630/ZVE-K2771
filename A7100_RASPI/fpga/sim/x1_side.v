// Connection of the card to X1 (slot 4): level shifters between the backplane and the FPGA. Second top-level module.
`timescale 1ns / 100ps
`ifndef BP
`define BP tests.bp
`endif
module x1_side;
  `define C `BP.dut.AHDS
  parameter real D = 7;                 // level shifter and track, each direction
  parameter real OE = 8;                // enable and disable
  wire [19:0] adr = {`BP.ADR13_n, `BP.ADR12_n, `BP.ADR11_n, `BP.ADR10_n, `BP.ADRF_n, `BP.ADRE_n, `BP.ADRD_n, `BP.ADRC_n, `BP.ADRB_n, `BP.ADRA_n,
                     `BP.ADR9_n, `BP.ADR8_n, `BP.ADR7_n, `BP.ADR6_n, `BP.ADR5_n, `BP.ADR4_n, `BP.ADR3_n, `BP.ADR2_n, `BP.ADR1_n, `BP.ADR0_n};
  wire [15:0] dat = {`BP.DATF_n, `BP.DATE_n, `BP.DATD_n, `BP.DATC_n, `BP.DATB_n, `BP.DATA_n, `BP.DAT9_n, `BP.DAT8_n,
                     `BP.DAT7_n, `BP.DAT6_n, `BP.DAT5_n, `BP.DAT4_n, `BP.DAT3_n, `BP.DAT2_n, `BP.DAT1_n, `BP.DAT0_n};
  wire [7:0] irq = {`BP.INT7_n, `BP.INT6_n, `BP.INT5_n, `BP.INT4_n, `BP.INT3_n, `BP.INT2_n, `BP.INT1_n, `BP.INT0_n};
  wire [19:0] adr_d; wire [15:0] dat_d, slow_d; wire a_on, d_in, d_out, s_on; wire [19:0] xb_d; wire x_on, i_on;
  wire [11:0] ctl = {1'b0, `BP.INIT_n, `BP.XACK_n, `BP.BCLK_n, `BP.CBRQ_n, `BP.INTA_n, `BP.BUSY_n, `BP.IOWC_n, `BP.IORC_n, `BP.MWTC_n, `BP.MRDC_n, `BP.BHEN_n};
  // every line has its own delay: with one delay for all, a change of one line would hold back the others
  genvar g;
  generate for (g = 0; g < 20; g = g + 1) begin : lines
    assign #(D) adr_d[g] = adr[g]; assign #(D + 5) xb_d[g] = `C.xb[g];
    if (g < 16) assign #(D) dat_d[g] = dat[g];
    if (g < 16) assign #(D) slow_d[g] = (g < 8) ? irq[g] : 1'b1;
    if (g < 12) assign #(D) `C.xi[g] = ctl[g];
  end endgenerate
  assign #(OE) a_on = ~`C.adr_oe_n; assign #(OE) d_in = ~`C.dat_oe_n & ~`C.dat_dir; assign #(OE) d_out = ~`C.dat_oe_n & `C.dat_dir; assign #(OE) s_on = ~`C.slow_oe_n;
  assign `C.xb = a_on ? adr_d : 20'hzzzzz;
  assign `C.xb = d_in ? {4'hf, dat_d} : 20'hzzzzz;
  assign `C.xb = s_on ? {4'hf, slow_d} : 20'hzzzzz;
  assign {`BP.DATF_n, `BP.DATE_n, `BP.DATD_n, `BP.DATC_n, `BP.DATB_n, `BP.DATA_n, `BP.DAT9_n, `BP.DAT8_n,
          `BP.DAT7_n, `BP.DAT6_n, `BP.DAT5_n, `BP.DAT4_n, `BP.DAT3_n, `BP.DAT2_n, `BP.DAT1_n, `BP.DAT0_n} = d_out ? xb_d[15:0] : 16'hzzzz;
  assign #(OE + 5) x_on = ~`C.xack_oe_n; assign `BP.XACK_n = x_on ? 1'b0 : 1'bz;
  assign #(20) i_on = `C.init_drv; assign `BP.INIT_n = i_on ? 1'b0 : 1'bz;
  // latch with open-collector outputs for /INT0-7
  reg [7:0] il; initial il = 0; always @(posedge `C.int_clk) il <= `C.xb[7:0];
  assign {`BP.INT7_n, `BP.INT6_n, `BP.INT5_n, `BP.INT4_n, `BP.INT3_n, `BP.INT2_n, `BP.INT1_n, `BP.INT0_n} =
         {il[7] ? 1'b0 : 1'bz, il[6] ? 1'b0 : 1'bz, il[5] ? 1'b0 : 1'bz, il[4] ? 1'b0 : 1'bz, il[3] ? 1'b0 : 1'bz, il[2] ? 1'b0 : 1'bz, il[1] ? 1'b0 : 1'bz, il[0] ? 1'b0 : 1'bz};
  // two drivers on the shared lines of the card
  integer fights; initial fights = 0;
  always @(posedge `C.osc) if (a_on + d_in + s_on + `C.fpga.xb_oe > 1) begin fights = fights + 1; if (fights < 5) $display("%t shared lines of X1: two drivers", $time); end
  final $display("card: conflicts on XB %0d, AD %0d, Raspberry Pi %0d; repeated orders %0d", fights, `C.onboard, `C.link_fights, `C.retries);
endmodule
