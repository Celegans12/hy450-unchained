#!/bin/bash
# addr type name file:line for every text symbol, then the TSV for Ghidra (vendor-added files only).
. <project>/mods/kernel/env.sh >/dev/null 2>&1
O=<project>/re/vendor-drivers/out
V=~/ota-work/apctv/vmx/vmlinux
P='/home/hotack/hotack_workspace/Allwiner/H713_SDK_V1.3_NEW/longan/kernel/linux-5.4/'
time ${CROSS_COMPILE}nm -l --defined-only $V 2>/dev/null | grep -E "^[0-9a-f]+ [tTwW] " | sed "s#$P##" > $O/nm_l.txt
wc -l $O/nm_l.txt
# TSV: file line name addr  (only symbols whose file is a vendor-added CU)
awk 'NR==FNR{want[$1]=1;next} NF>=4 {split($4,a,":"); if(a[1] in want) printf "%s\t%s\t%s\t0x%s\n",a[1],a[2],$3,$1}' $O/cu_added.txt $O/nm_l.txt | sort -u > $O/vendor_funcs.tsv
wc -l $O/vendor_funcs.tsv; cut -f1 $O/vendor_funcs.tsv | sort | uniq -c | sort -rn | head -40
