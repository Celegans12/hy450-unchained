#!/bin/bash
# Per vendor file: print every initialised global/static (tables!) with DWARF types, then the struct layouts used.
. <project>/mods/kernel/env.sh >/dev/null 2>&1
pkill -x gdb 2>/dev/null
O=<project>/re/vendor-drivers/out
V=~/ota-work/apctv/vmx/vmlinux
P='/home/hotack/hotack_workspace/Allwiner/H713_SDK_V1.3_NEW/longan/kernel/linux-5.4/'
cd $O; mkdir -p data
${CROSS_COMPILE}nm -l --defined-only $V 2>/dev/null | grep -E "^[0-9a-f]+ [dDbBrRgG] " | sed "s#$P##" > nm_l_data.txt
awk 'NR==FNR{want[$1]=1;next} NF>=4 {split($4,a,":"); if(a[1] in want) printf "%s\t%s\t%s\t0x%s\n",a[1],a[2],$3,$1}' cu_vendor_set.txt nm_l_data.txt | sort -t$'\t' -k1,1 -k2,2n -u > vendor_data.tsv
wc -l vendor_data.tsv
# gdb script: one log file per source file
G=data/print.gdb
{ echo "set pagination off"; echo "set width 0"; echo "set print pretty on"; echo "set print symbol on"
  echo "set print elements 4000"; echo "set print repeats 16"; echo "set print array-indexes on"
  prev=""
  while IFS=$'\t' read f l n a; do
    case "$n" in *.*) continue;; esac   # skip compiler-local names like foo.12345
    if [ "$f" != "$prev" ]; then
      [ -n "$prev" ] && echo "set logging off"
      safe=$(echo "$f" | tr '/' '_'); echo "set logging file $O/data/$safe.txt"; echo "set logging overwrite on"; echo "set logging redirect on"; echo "set logging on"
      prev="$f"; b=$(basename "$f")
    fi
    echo "echo \\n// ---- line $l: $n @ $a\\n"
    echo "whatis '$b'::$n"
    echo "print '$b'::$n"
  done < vendor_data.tsv; echo "set logging off"; } > $G
wc -l $G
time gdb -q -batch -nx -x $G $V > data/gdb.err 2>&1
ls data | wc -l; tail -3 data/gdb.err; grep -c "No symbol" data/*.txt | awk -F: '{s+=$2}END{print "unresolved:",s}'
