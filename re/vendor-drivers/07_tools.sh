#!/bin/bash
for t in gdb-multiarch gdb pahole llvm-dwarfdump-18 llvm-dwarfdump llvm-objdump r2 java ghidra analyzeHeadless; do printf "%-18s %s\n" $t "$(command -v $t)"; done
java -version 2>&1 | head -1
ls ~/kbuild/tools/root/usr/bin 2>/dev/null | grep -iE "gdb|pahole|dwarf"
ls ~/kbuild | head; ls /opt 2>/dev/null
head -5 ~/ota-work/kre/gdb_prj.txt
