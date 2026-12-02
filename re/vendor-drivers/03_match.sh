#!/bin/bash
# Does the DWARF vmlinux match the kernel in our boot image? Compare .text against the decompressed Image.
V=~/ota-work/apctv/vmx/vmlinux
O=<project>/re/vendor-drivers/out; mkdir -p $O
which pahole llvm-dwarfdump dwarfdump gdb-multiarch ghidra java 2>/dev/null
ls ~/ota-work/apctv/kernel ~/ota-work/apctv/vmx
# running kernel Image: boot_july_stock.img kernel (zImage) -> find decompressed
for k in ~/ota-work/apctv/kernel/* ~/ota-work/kre/* ; do [ -f "$k" ] && echo "$k $(stat -c %s $k) $(strings -n 20 $k | grep -m1 'Linux version' | cut -c1-120)"; done 2>/dev/null
# list of compile units (source files) with their DW_AT_name
readelf --debug-dump=info -W $V 2>/dev/null | awk '/DW_TAG_compile_unit/{cu=1;next} cu&&/DW_AT_name/{sub(/.*: /,"");print;cu=0}' > $O/cu_all.txt
wc -l $O/cu_all.txt
grep -iE "sunxi|sun50|/aw|allwinner|prj|tvtop|tvd|disp|cpu_comm|mips|nsi|arisc|hdmirx|afbd|decd" $O/cu_all.txt | sort > $O/cu_vendor.txt
wc -l $O/cu_vendor.txt
