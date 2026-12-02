#!/bin/bash
# List IMAGEWTY entries of official and AndroidPCtv images, compare V*.fex checksums, extract small boot/env items.
A=~/fwdl/hy350max_20260113/update.img
B=~/fwdl/hy350max_h713_apctv/x/HY350_MAX_H713.img
S=<project>/device-audit/awimg_list.py
W=~/fwdl/hy350max_20260113/work
python3 -I $S $A > $W/imglist_official.txt
python3 -I $S $B > $W/imglist_apctv.txt
cat $W/imglist_official.txt
echo ==== diff official vs apctv entry lists; diff -a <(awk '{print $1,$4,$5}' $W/imglist_official.txt) <(awk '{print $1,$4,$5}' $W/imglist_apctv.txt)
V=$(grep -ao '^V[^ ]*\.fex' $W/imglist_official.txt | tr '\n' ' ')
mkdir -p $W/vA $W/vB
python3 -I $S $A $W/vA $V boot.fex vendor_boot.fex init_boot.fex env.fex dtbo.fex vbmeta.fex vbmeta_system.fex vbmeta_vendor.fex boot-resource.fex >/dev/null
python3 -I $S $B $W/vB $V boot.fex vendor_boot.fex init_boot.fex env.fex dtbo.fex vbmeta.fex >/dev/null
echo ==== V checksum compare
for f in $W/vA/V*.fex; do n=$(basename $f); a=$(xxd -p $f|head -c 8); b=$(xxd -p $W/vB/$n 2>/dev/null|head -c 8); [ "$a" = "$b" ] && s=same || s=DIFF; echo "$n $a $b $s"; done
echo ==== sha of extracted items
cd $W; sha256sum vA/*.fex vB/*.fex | grep -v '/V' | sort -k2
