#!/bin/bash
V=~/ota-work/apctv/vmx/vmlinux
O=<project>/re/drivers-misc
arm-linux-gnueabi-readelf --debug-dump=info --dwarf-depth=1 $V 2>/dev/null | grep -A8 "DW_TAG_compile_unit" | grep "DW_AT_name" | sed 's/.*: //' | sort -u > $O/07_cu_all.txt
wc -l $O/07_cu_all.txt
