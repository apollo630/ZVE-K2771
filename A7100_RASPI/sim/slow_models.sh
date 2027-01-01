#!/bin/sh
# Writes the models of the chips with the slowest delays of their data sheets to DIR/ttl.v and DIR/lsi.v. usage: slow_models.sh DIR
# Called in original/sim.
B=$1; T=models_ttl.v; M=models_lsi.v
sed -E 's/^(`(QUAD|QNOR|HEXINV|NAND4)\(T5[0-9]+, )10/\115/; s/^(`[A-Z0-9]+\([TN][0-9]+, )[345]\b/\17/; s/#\(10\)/#(15)/; s/#\(5\)/#(7)/; s/#\(12\)/#(20)/
  s/#\(13\)/#(22)/; s/#\(14\)/#(22)/; s/#\(18\)/#(30)/; s/#\(45\)/#(60)/' $T > $B/ttl.v
sed -E '/8284 clock/,/^endmodule/!{/module U282/,/^endmodule/s/#\(20\)/#(35)/; /define XCVR/,/^endmodule/s/#\(20\)/#(35)/; /module U226/,/^endmodule/s/#\(20\)/#(30)/
  /module U288/,/^endmodule/{s/#\(15\)/#(25)/; s/#\(25\)/#(50)/; s/#\(20\) p16/#(45) p16/; s/#\(20\)/#(35)/; s/#115/#200/}
  /module U289/,/^endmodule/{s/#\(20\)/#(40)/; s/#\(25\)/#(50)/}}' $M > $B/lsi.v
