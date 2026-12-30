#!/usr/bin/env python3
"""Interrupt acknowledge of the ZVE K2771 at a fast CPU clock: which vector does the CPU read?

Takes the board netlist and the models of original/sim, changes the clock, the CPU timing and a few delays in a copy
(build/) and runs inta.v. Needs Icarus Verilog. Explanation and results: README.md
"""
import os
import re
import shutil
import subprocess

HERE = os.path.dirname(os.path.abspath(__file__))
SIM = os.path.join(HERE, "..", "..", "original", "sim")
BUILD = os.path.join(HERE, "build")
SOURCES = ["config.vh", "models_ttl.v", "models_lsi.v", "cpu_bfm.v", "build/board.v", "backplane.v", "inta.v"]


def edit(name, changes):
    path = os.path.join(BUILD, name)
    text = open(path).read()
    for old, new in changes:
        assert text.count(old) >= 1, (name, old)
        text = text.replace(old, new)
    open(path, "w").write(text)


def prepare():
    subprocess.run(["make", "-s", "-C", SIM, "build/board.v"], check=True)
    shutil.rmtree(BUILD, ignore_errors=True)
    os.makedirs(os.path.join(BUILD, "build"))
    for f in SOURCES[:-1] + ["build/ports.vh", "prom_cwcl.hex"]:
        shutil.copy(os.path.join(SIM, f), os.path.join(BUILD, f))
    shutil.copy(os.path.join(HERE, "inta.v"), BUILD)
    # the two inverters in front of ENCO pin 12 (../docs/zve-changes.md, no. 4)
    edit("build/board.v", [(".p11(F_INTA_ACK_n), .p12(LB_INTA)", ".p11(F_INTA_ACK_n), .p12(LB_INTA_DEL)"),
                           ("\nendmodule", "\n  wire lb_n, lb_d, LB_INTA_DEL;\n  assign #(10) lb_n = ~LB_INTA;\n  assign #(10) lb_d = ~lb_n;\n"
                            "  assign LB_INTA_DEL = tests.fix ? lb_d : LB_INTA;\nendmodule")])
    # IDE decoder, READY and /LB-ADR of the piggyback board, earlier and present version (../docs/zve-changes.md, divide error)
    edit("build/board.v", [(".p08(LB_ADR_n), .p09(LB_ZPS_REQ_n)", ".p08(LBADDRIN_n), .p09(LB_ZPS_REQ_n)"),
                           (".p21(RESET), .p22(READY)", ".p21(RESET), .p22(READY_IDE)"),
                           (".p11(IO_WT_n), .p12(), .p13(IO_RD_n)", ".p11(IO_WT_n), .p12(AIOWC_n), .p13(IO_RD_n)"),
                           ("\nendmodule", "\n  wire LBADDRIN_n, READY_IDE, IDEVALID, AIOWC_n;\n"
                            "  wire io = tests.ide == 1 ? ~ADV_IO_ADR_n : tests.ide == 2 ? ~IO_RD_n | ~AIOWC_n : 1'b0;\n"
                            "  assign #(20) IDEVALID = (io & ABF & ABE & ABD & ~ABC) === 1'b1;\n"
                            "  assign #(20) READY_IDE = READY | IDEVALID;\n"
                            "  assign LB_ADR_n = LBADDRIN_n & ~IDEVALID;\n"
                            "  assign #(15) {DBF, DBE, DBD, DBC, DBB, DBA, DB9, DB8} = IDEVALID ? tests.dd[15:8] : 8'bz;\n"
                            "  assign (supply0, supply1) #(15) {DB7, DB6, DB5, DB4, DB3, DB2, DB1, DB0} = IDEVALID ? tests.dd[7:0] : 8'bz;\nendmodule")])
    # CPU clock with 50 % duty cycle; delays that decide about the cascade address
    edit("models_lsi.v", [("  wire clk = (div == 2);", "  reg c50 = 0; always #(tests.P/2.0) c50 = ~c50;\n"
                           "  wire clk = HALF > 40 ? (div == 2) : c50;"),
                          ("#(15) p05 = (t == 1)", "#(15, `ALE_OFF) p05 = (t == 1)"),
                          ("#(15) p17 = inta", "#(`MCE_ON) p17 = inta")])
    path = os.path.join(BUILD, "models_ttl.v")
    text = open(path).read()
    i, j = re.search(r"module M125.*?endmodule", text, re.S).span()
    open(path, "w").write(text[:i] + text[i:j].replace("#(12)", "#(`EN_125)") + text[j:])
    # CPU outputs of a faster type (estimated, not from the data sheet of the V30)
    edit("cpu_bfm.v", [("@(posedge clk); #20 doe = 0; #20 s = st;", "@(posedge clk); #4 doe = 0; #8 s = st;"),
                       ("@(negedge clk); #60; ", "@(negedge clk); #15; "),
                       ("begin #15 dout = ~wd; #50 dout = wd; end", "begin #5 dout = ~wd; #10 dout = wd; end"),
                       ("else begin #40 doe = 0; #25; end", "else begin #10 doe = 0; #5; end"),
                       ("#80; if (ready === 1'b1) s = PASSIVE;", "#1;"),
                       ("@(posedge clk); #20 doe = 0; repeat (n)", "@(posedge clk); #4 doe = 0; repeat (n)"),
                       ("#40 lock_n = 0", "#10 lock_n = 0"), ("#40 lock_n = 1", "#10 lock_n = 1")])


def build(name, en_125=12, mce_on=15, ale_off=15):
    out = name + ".vvp"
    subprocess.run(["iverilog", "-g2012", "-I", ".", "-DEN_125=%d" % en_125, "-DMCE_ON=%d" % mce_on, "-DALE_OFF=%d" % ale_off,
                    "-s", "tests", "-o", out] + SOURCES, cwd=BUILD, check=True)
    return out


def run(vvp, mhz, **arg):
    opts = ["+P=%.2f" % (1000.0 / mhz)] + ["+%s=%s" % a for a in arg.items()]
    r = subprocess.run(["vvp", "-n", vvp] + opts, cwd=BUILD, capture_output=True, text=True, check=True)
    line = [x for x in r.stdout.splitlines() if x.startswith(("vector", "no end", "IDE read"))]
    print("  %5.2f MHz  %-36s %s" % (mhz, " ".join("%s=%s" % a for a in arg.items()), "; ".join(line)))


def main():
    prepare()
    typ = build("typical")
    print("A: PIC alone as in the ACT, typical delays. Correct vector: 23")
    for fix in (0, 1):
        for mhz in (3.6864, 4.9152, 8, 10, 12.5, 14, 15, 15.4, 15.6, 16, 16.6, 17):
            run(typ, mhz, fix=fix)
    print("B: slave PIC with the address 3 on the system bus (ASP), typical delays. Correct vector: 5c")
    for mhz in (4.9152, 10, 15, 16):
        run(typ, mhz, fix=1, casc=1)
    for ns in (20, 22, 25):
        print("B: the same with 74125 enable %d ns, MCE on after 20 ns, ALE off after 10 ns" % ns)
        slow = build("slow%d" % ns, ns, 20, 10)
        for pull in ("00", "01", "10", "11"):
            run(slow, 15, fix=1, casc=1, pullup=pull)
        run(slow, 4.9152, fix=1, casc=1)
    print("C: PIC alone, AD12-AD15 float at E in some INTA cycles, idle IDE data lines at dd. Correct vector: 23")
    for mhz in (3.6864, 15):
        for e, dd in (("00", "0000"), ("01", "0000"), ("01", "FFFF"), ("10", "0000"), ("10", "FFFF"), ("11", "0000")):
            run(typ, mhz, fix=1, ide=1, e=e, dd=dd)
        run(typ, mhz, fix=1, ide=1, e="11", dd="0000", ad14low=1)
        run(typ, mhz, fix=1, ide=2, e="11", dd="0000")


if __name__ == "__main__":
    main()
