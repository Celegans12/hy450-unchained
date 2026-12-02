#!/bin/bash
# Decompile July framework jars (code only) for vendor-mod analysis
FW=~/ota-work/julyx/fw/framework
OUT=~/ota-work/julyx/fwjadx
J=~/ota-tools/jadx/bin/jadx
mkdir -p $OUT
free -g; nproc
for j in services framework awbms pppoe-service ethernet-service; do
  [ -d $OUT/$j/sources ] && continue
  echo "== $j $(date)"
  JAVA_OPTS="-Xmx6g" $J --no-res --show-bad-code -j 4 -d $OUT/$j $FW/$j.jar > $OUT/$j.log 2>&1
  tail -2 $OUT/$j.log
done
echo done $(date)
