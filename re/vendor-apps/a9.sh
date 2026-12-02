#!/bin/bash
D=<project>/re/vendor-apps/src/closedialog; mkdir -p $D
S=~/ota-work/vapps/jadx/CloseDialog_QZ/sources/com/htc/closedialog
cp $S/*.java $D/; rm -f $D/R.java; cp -r $S/receiver $S/util $D/ 2>/dev/null
D2=<project>/re/vendor-apps/src/vafocus; mkdir -p $D2
cp -r ~/ota-work/vapps/jadx/tpjz_allwinner/sources/com/hysd/vafocus/* $D2/; rm -f $D2/R.java
find $D $D2 -name "*.java" | xargs wc -l | sort -n | tail -40
