#!/bin/bash
set -u
export MTOOLS_SKIP_CHECK=1
O=<project>/re/display/out
mkdir -p $O/jul $O/feb $O/r0_ours $O/r0_jul $O/r0b
J=<project>/vendor-fw/hy450-androidpctv/extracted/boot-resource.fex
F=<project>/backup/partitions/bootloader_a.img
P=<project>/backup/partitions
ls -la $J $F
for pair in "$J:jul" "$F:feb" "$P/Reserve0_a.img:r0_ours" "<project>/vendor-fw/hy450-androidpctv/extracted/Reserve0.fex:r0_jul" "$P/Reserve0_b.img:r0b"; do
 img=${pair%%:*}; d=${pair##*:}
 echo "== $d $img"; mdir -/ -a -i "$img" ::/ 2>&1 | grep -v '^$' | head -80
 mcopy -n -s -i "$img" ::/ $O/$d/ 2>&1 | head
done
cd $O; find . -type f | sort | xargs md5sum > md5.txt; wc -l md5.txt
