#!/bin/bash
# usage: 50_clk_run.sh <relpath.c> [pub|rec]   -> dumps vendor + compiled (public or reconstructed) and diffs
R=<project>/re/vendor-drivers
F=$1; K=${2:-pub}; B=$(basename $F .c); D=$(dirname $F)
OD=$R/out/clkcmp; mkdir -p $OD
G=~/tools/bsp/gk
if [ $K = pub ]; then mkdir -p ~/kbuild/clkwork/pubfix; S=~/kbuild/clkwork/pubfix/$B.c; sed -E "$PUBFIX" $G/$F > $S; else S=$R/src-reconstructed/$F; fi
[ -f $OD/$B.vendor.txt ] || bash $R/50_clk_dump.sh vendor $F $OD/$B.vendor.txt
OBJ=$(bash $R/50_clk_dump.sh build $K $S $G/$D | tee $OD/$B.$K.build.log | awk '/^OBJ/{print $2}')
bash $R/50_clk_dump.sh obj $F $OBJ $OD/$B.$K.txt
python3 -I $R/50_clk_diff.py $OD/$B.vendor.txt $OD/$B.$K.txt > $OD/$B.$K.diff
wc -l $OD/$B.$K.diff
