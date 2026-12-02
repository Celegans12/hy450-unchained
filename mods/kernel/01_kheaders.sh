#!/bin/bash
# Extract the built-in kernel headers (CONFIG_IKHEADERS) and CRC table from our July vmlinux.
set -e
VM=~/ota-work/apctv/vmx/vmlinux
OUT=~/kbuild/stock; mkdir -p $OUT
file $VM
strings -n 20 $VM | grep -m1 "Linux version"
NM=$(which arm-linux-gnueabi-nm || which nm)
$NM $VM | grep -E "kernel_headers_data(_end)?$" | tee $OUT/kh_syms.txt
# address -> file offset via section headers
# address -> file offset via readelf section table
S=$(awk 'NR==1{print $1}' $OUT/kh_syms.txt); E=$(awk 'NR==2{print $1}' $OUT/kh_syms.txt)
readelf -SW $VM | awk -v s=$((16#$S)) '$0 ~ /\]/ {sub(/.*\] /,""); a=strtonum("0x"$3); o=strtonum("0x"$4); z=strtonum("0x"$5); if(a<=s && s<a+z && $2!="NOBITS") {print $1, o+s-a; exit}}' > $OUT/kh_off.txt
cat $OUT/kh_off.txt
OFF=$(awk '{print $2}' $OUT/kh_off.txt)
dd if=$VM of=$OUT/kheaders_data.tar.xz skip=$OFF count=$((16#$E - 16#$S)) status=none iflag=skip_bytes,count_bytes bs=1M
nm $VM | awk '$3 ~ /^__crc_/ {sub(/^__crc_/,"",$3); print "0x"$1"	"$3}' | sort -k2 > $OUT/crcs.txt
wc -l $OUT/crcs.txt
mkdir -p $OUT/kheaders && tar -xJf $OUT/kheaders_data.tar.xz -C $OUT/kheaders
ls $OUT/kheaders; du -sh $OUT/kheaders
ls $OUT/kheaders/include | head; ls $OUT/kheaders/arch/arm/include 2>/dev/null
find $OUT/kheaders -path '*sunxi*' | head
