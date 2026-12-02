#!/bin/bash
# Prepare one vendor file for reconstruction: resolved + compact decompile, struct types, globals summary.
# usage: 29_prep.sh drivers/misc/sunxi-tvutils/sunxi_tvsystem_iommu_driver.c
R=<project>/re/vendor-drivers
F=$1; S=$R/src-decompiled/$F; B=$(basename $F .c)
O=$R/out/prep/$B; mkdir -p $O
V=~/ota-work/apctv/vmx/vmlinux
python3 -I $R/21_resolve.py $S >/dev/null
python3 -I - "${S%.c}.resolved.c" "$O/compact.c" <<'EOF'
import re,sys
t=open(sys.argv[1]).read()
t=re.sub(r'/\*.*?\*/','',t,flags=re.S)
open(sys.argv[2],'w').write('\n'.join(l.rstrip() for l in t.split('\n') if l.strip())+'\n')
EOF
# types declared in this file
gdb -q -batch -nx -ex "set width 0" -ex "info types ." $V 2>/dev/null \
 | awk -v f="/$F:" 'index($0,"File ")==1{on=index($0,f)>0;next} on' > $O/types_in_file.txt
{ echo "set width 0"; echo "set print type hex on"
  grep -oE "(struct|enum|union) [A-Za-z0-9_]+" $O/types_in_file.txt | sort -u | while read k n; do echo "echo \\n==== $k $n\\n"; echo "ptype /o $k $n"; done
} > $O/types.gdb
gdb -q -batch -nx -x $O/types.gdb $V 2>/dev/null | grep -vE "^/\* XXX|^\s*$|total size" > $O/types.txt
# globals summary from the gdb data dump
D=$R/out/data/$(echo $F | tr '/' '_').txt
[ -f $D ] && awk '/^\/\/ ----/{print; getline; print; next}' $D | paste - - | sed 's#// ---- ##; s#type = ##' > $O/globals.txt
wc -l $O/compact.c $O/types.txt $O/globals.txt 2>/dev/null | head -3
