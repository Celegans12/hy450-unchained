#!/bin/bash
# Vendor set = added CUs + any CU whose path names sunxi/sunNi/ccu (vendor-replaced files that share a vanilla name).
O=<project>/re/vendor-drivers/out
cd $O
{ cat cu_added.txt; grep -E "sunxi|/sun[0-9]+i|sunxi-ng/|mach-sunxi" cu_rel.txt; } | grep -vE "keymaps/|asn1|\.S$" | sort -u > cu_vendor_set.txt
wc -l cu_vendor_set.txt
awk 'NR==FNR{want[$1]=1;next} NF>=4 {split($4,a,":"); if(a[1] in want) printf "%s\t%s\t%s\t0x%s\n",a[1],a[2],$3,$1}' cu_vendor_set.txt nm_l.txt | sort -u > vendor_funcs.tsv
wc -l vendor_funcs.tsv
comm -13 cu_added.txt cu_vendor_set.txt
