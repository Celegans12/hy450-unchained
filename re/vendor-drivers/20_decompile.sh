#!/bin/bash
# Run DecompileByFile.java on the analysed project (read-only on the program; -noanalysis).
export GHIDRA_HEADLESS_MAXMEM=15G; export JAVA_HOME=$HOME/tools/jdkroot/usr/lib/jvm/java-25-openjdk-amd64
G=~/tools/ghidra_new/ghidra_12.2_PUBLIC
R=<project>/re/vendor-drivers
OUT=$R/src-decompiled; mkdir -p $OUT
cp $R/out/vendor_funcs.tsv /tmp/vendor_funcs.tsv
time $G/support/analyzeHeadless ~/tools/ghproj hy450 -process vmlinux-hy450 -noanalysis -readOnly \
  -scriptPath $R/ghidra -postScript DecompileByFile.java /tmp/vendor_funcs.tsv $OUT \
  > ~/tools/ghproj/decompile.log 2>&1
grep -E "DONE|ERROR|Exception" ~/tools/ghproj/decompile.log | head -5
find $OUT -name '*.c' | wc -l; du -sh $OUT
