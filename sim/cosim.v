// Lets an external instruction set simulator (cosim.py) run its bus cycles on the simulated board.
// Commands come in through the named pipe build/cmd, answers go out through build/rsp (one line each).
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

  // terminal on the IFSS line, 9600 Bd 8N1
  localparam BIT = 104167;
  reg [7:0] ch; integer i, j;
  always @(negedge bp.loop_tx) if (bp.dut.RESET === 0) begin : uart
    #(BIT / 2) if (bp.loop_tx === 0) begin
      for (i = 0; i < 8; i = i + 1) #(BIT) ch[i] = bp.loop_tx;
      #(BIT) if (bp.loop_tx === 1) $fwrite(fo, "T %0d\n", ch);
    end
  end
  reg [7:0] key; event send;
  always @(send) begin
    bp.loop_rx = 0; #(BIT);
    for (j = 0; j < 8; j = j + 1) begin bp.loop_rx = key[j]; #(BIT); end
    bp.loop_rx = 1;
  end

  initial begin
    bp.zps_on = $test$plusargs("zps");
    fi = $fopen("build/cmd", "r"); fo = $fopen("build/rsp", "w");
    wait (bp.dut.RESET === 0); repeat (8) @(negedge bp.dut.CLK);
    `CPU.nmi_seen = 0;
    forever begin
      n = $fscanf(fi, " %c %h %h %h %h", c, a, b, d, k);
      if (n != 5) $finish;
      if (k != 0) `CPU.idle(k);
      case (c)
        "C": begin `CPU.cycle(a[2:0], b[19:0], b[31], d[15:0], r); end        // status, address + BHE in bit 31, data
        "A": begin `CPU.intack(v); r = v; end
        "N": r = 0;
        "P": begin bp.ram[b[17:0]] = d[7:0]; end                               // poke without a bus cycle
        "I": begin bp.ior[b[7:0]] = d[7:0]; end
        "L": begin irq_n = ~b[7:0]; r = 0; end                                 // /INTn lines of the system bus
        "K": begin key = b[7:0]; -> send; r = 0; end                           // key pressed on the terminal
      endcase
      if (c != "P" && c != "I") begin
        $fwrite(fo, "R %h %0d %b %b %0d\n", r, `CPU.tw, `CPU.p18, `CPU.nmi_seen, $time);
        `CPU.nmi_seen = 0; $fflush(fo);
      end
    end
  end
endmodule
