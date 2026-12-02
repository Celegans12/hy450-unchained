#!/bin/bash
O=<project>/re/newos/out
echo "== warning (hy450)"; grep Warning $O/hy450.dtc.err
dtc -I dtb -O dts $O/sun50i-h713-hy450.dtb 2>/dev/null > $O/hy450.decomp.dts
echo "== model / compatible"; grep -m2 -E "^\s*(model|compatible) =" $O/hy450.decomp.dts
echo "== accelerometer"; grep -A3 "accelerometer@18" $O/hy450.decomp.dts | head -4
echo "== motor"; awk '/motor/ && /\{/ {f=1} f{print} f&&/status/{exit}' $O/hy450.decomp.dts | grep -E "motor|status" | head -4
echo "== diff hy310 vs hy450 (decompiled)"
dtc -I dtb -O dts $O/sun50i-h713-hy310.dtb 2>/dev/null > $O/hy310.decomp.dts
diff $O/hy310.decomp.dts $O/hy450.decomp.dts
