#!/bin/bash
# Robust CU list: name + comp_dir, low_pc, code size; then mark vendor-added files.
O=<project>/re/vendor-drivers/out
V=~/ota-work/apctv/vmx/vmlinux
VAN=~/kbuild/kdir
P='/home/hotack/hotack_workspace/Allwiner/H713_SDK_V1.3_NEW/longan/kernel/linux-5.4/'
readelf --debug-dump=info -W $V 2>/dev/null | awk '
 /DW_TAG_compile_unit/ {if(n!="")print n; n=""; cu=1; next}
 /Abbrev Number/ && cu && !/compile_unit/ {cu=0}
 cu && /DW_AT_name/ {s=$0; sub(/^.*DW_AT_name[ \t]*:[ \t]*/,"",s); sub(/^\(indirect[^)]*\):[ \t]*/,"",s); sub(/^\(string\)[ \t]*/,"",s); n=s}
 END{if(n!="")print n}' | sed "s#^$P##" | sort -u > $O/cu_rel.txt
: > $O/cu_added.txt
while read f; do [ -e "$VAN/$f" ] || echo "$f"; done < $O/cu_rel.txt > $O/cu_added.txt
wc -l $O/cu_rel.txt $O/cu_added.txt
grep -iE "prj|tv|disp|keystone|motor|fan|hdmi|panel|afbd|decd|mips" $O/cu_rel.txt
