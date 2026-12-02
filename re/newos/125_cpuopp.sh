#!/bin/bash
# CPU + GPU OPP tables in our HY450 mainline DTB (decompiled in the container), and patch 0055's change.
DTB=<project>/mods/mainline-hy450/out/sun50i-h713-hy450.dtb
cp $DTB ~/build/h713/.hy450.dtb
podman start h713-build >/dev/null 2>&1
podman exec h713-build bash -c 'dtc -I dtb -O dts -q /work/.hy450.dtb' > /tmp/hy450.dts
podman kill h713-build >/dev/null 2>&1; rm -f ~/build/h713/.hy450.dtb
awk '/opp-table-cpu|cpu-opp-table|opp_table_cpu/{f=1} f{print} f&&/^\t};/{exit}' /tmp/hy450.dts | grep -E 'opp-[0-9]+ \{|opp-hz|microvolt|supported-hw|turbo' | sed -E 's/^\s+//' | paste - - - | head -20
echo "== cpu nodes / cpu-supply"; grep -nE 'cpu-supply|operating-points-v2' /tmp/hy450.dts | head
echo "== patch 0055 header"; P=$(ls ~/build/h713/mainline/patches/kernel/0055* 2>/dev/null | head -1); echo $P; sed -n 1,25p "$P" | grep -vE '^\s*$'
