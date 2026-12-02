#!/bin/bash
# Mark vendor-added CUs (no file in vanilla 5.4.99) and size each by its .text bytes (from DWARF aranges).
O=<project>/re/vendor-drivers/out
V=~/ota-work/apctv/vmx/vmlinux
VAN=~/kbuild/kdir
cd $O
while read f; do [ -e "$VAN/$f" ] || echo "$f"; done < cu_rel.txt > cu_added.txt
# Functions per CU with decl_file==CU: use llvm-style via readelf --debug-dump=decodedline is heavy; instead
# count code bytes per CU from aranges.
readelf --debug-dump=aranges -W $V 2>/dev/null | awk '
 /Offset into .debug_info:/ {cu=$NF}
 /^ +0x[0-9a-f]+ +0x[0-9a-f]+/ {sz[cu]+=strtonum($2)}
 END{for(c in sz)print c, sz[c]}' > aranges_sizes.txt
readelf --debug-dump=info -W $V 2>/dev/null | awk '
 /<0><[0-9a-f]+>: Abbrev Number: .*DW_TAG_compile_unit/ {match($0,/<0><[0-9a-f]+>/); off=substr($0,RSTART+4,RLENGTH-5); want=1; next}
 want && /DW_AT_name/ {s=$0; sub(/^.*: /,"",s); print "0x" off, s; want=0}' > cu_offsets.txt
wc -l cu_added.txt aranges_sizes.txt cu_offsets.txt
