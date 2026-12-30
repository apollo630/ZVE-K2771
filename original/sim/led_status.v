`timescale 1ns/100ps
// RUN and HALT LED: shares of the raw status and of the status latched for the front panel (X4)
// iverilog -g2012 -I . -s led_status -o build/led.vvp config.vh models_ttl.v models_lsi.v cpu_bfm.v build/board.v backplane.v led_status.v && vvp -n build/led.vvp
module led_status;
  backplane bp();
  `define CPU bp.dut.AHDS
  reg [15:0] r; integer i; wire [2:0] raw={bp.dut.S2_n,bp.dut.S1_n,bp.dut.S0_n}; wire [2:0] l={bp.dut.ADV_IO_ADR_n,bp.dut.S1L_n,bp.dut.S0L_n};
  integer n, nr, ng, npass, nz, ract; reg m; initial m=0;
  always #5 if (m) begin n=n+1; if (raw!==7) ract=ract+1; if (l===3'b011) nr=nr+1; else if (l===3'b111) npass=npass+1; else if (^l===1'bx) nz=nz+1; else ng=ng+1; end
  task go; begin n=0;nr=0;ng=0;npass=0;nz=0;ract=0;m=1; end endtask
  task rep(input [8*40-1:0] s); begin m=0; $display("%0s: raw status active %0.1f%% | latched: green %0.1f%% red %0.1f%% dark %0.1f%% open %0.1f%%", s,100.0*ract/n,100.0*ng/n,100.0*nr/n,100.0*npass/n,100.0*nz/n); end endtask
  initial begin
    wait (bp.dut.RESET===0); #20000; @(negedge bp.dut.CLK);
    `CPU.cycle(3'd4,20'hFE000,1'b0,0,r); go; for(i=0;i<50;i=i+1) begin `CPU.cycle(3'd4,20'hFE000,1'b0,0,r); `CPU.idle(20); end rep("EPROM fetch, 20 idle clocks");
    go; for(i=0;i<50;i=i+1) begin `CPU.cycle(3'd5,20'h10000+2*i,1'b0,0,r); `CPU.idle(20); end rep("system RAM read, 20 idle clocks");
    go; for(i=0;i<50;i=i+1) begin `CPU.write(1,20'hC2,0,i); `CPU.idle(20); end rep("port write, 20 idle clocks");
    go; `CPU.idle(2000); rep("no cycle at all after a port write");
    `CPU.halt; go; `CPU.idle(2000); rep("after one HALT status");
    `CPU.cycle(3'd4,20'hFE000,1'b0,0,r); go; `CPU.idle(2000); rep("after one EPROM fetch");
    $finish; end
endmodule
