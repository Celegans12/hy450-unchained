#!/bin/bash
# Dump the DWARF of one CU (by offset) and list its subprograms (incl. inline-only) with decl lines.
# usage: 51_aud_dwarf.sh <cu_offset_hex> <outname>
R=<project>/re/vendor-drivers
. <project>/mods/kernel/env.sh >/dev/null 2>&1
V=~/ota-work/apctv/vmx/vmlinux
O=$R/out/prep/$2; mkdir -p $O
RE=${CROSS_COMPILE}readelf; command -v $RE >/dev/null || RE=readelf
$RE --debug-dump=info --dwarf-start=$1 $V 2>/dev/null | awk '/DW_TAG_compile_unit/{c++} c>1{exit} {print}' > $O/dwarf.txt
wc -l $O/dwarf.txt
# subprograms: name, decl_file, decl_line, inline attr
awk '/DW_TAG_subprogram/{if(n!="")print n"\t"f"\t"l"\t"i; n="";f="";l="";i=""; insp=1; next}
     /DW_TAG_/{if(insp && n!="")print n"\t"f"\t"l"\t"i; insp=0; n="";f="";l="";i=""; next}
     insp && /DW_AT_name/{sub(/.*: /,""); n=$0}
     insp && /DW_AT_decl_file/{f=$NF}
     insp && /DW_AT_decl_line/{l=$NF}
     insp && /DW_AT_inline/{i=$0; sub(/.*DW_AT_inline *: */,"",i)}' $O/dwarf.txt | sort -t$'\t' -k3,3n -u > $O/subprograms.txt
wc -l $O/subprograms.txt
# file table for decl_file numbers
grep -m1 -n "DW_AT_stmt_list" $O/dwarf.txt
