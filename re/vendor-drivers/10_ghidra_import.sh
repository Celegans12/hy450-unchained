#!/bin/bash
# Import + auto-analyse the DWARF vmlinux into a Ghidra project (~/tools/ghproj/hy450). Long-running.
G=~/tools/ghidra_new/ghidra_12.2_PUBLIC
export GHIDRA_HEADLESS_MAXMEM=15G; export JAVA_HOME=$HOME/tools/jdkroot/usr/lib/jvm/java-25-openjdk-amd64
echo "JAVA_HOME=$JAVA_HOME"; ls $JAVA_HOME/bin | grep -c javac
mkdir -p ~/tools/ghproj
cp --update=none ~/ota-work/apctv/vmx/vmlinux ~/tools/ghproj/vmlinux-hy450
time $G/support/analyzeHeadless ~/tools/ghproj hy450 \
  -import ~/tools/ghproj/vmlinux-hy450 -overwrite \
  -processor ARM:LE:32:v8 -max-cpu 14 \
  -scriptPath <project>/re/vendor-drivers/ghidra -preScript NoDiscoveredNoReturn.java \
  >~/tools/ghproj/import2.log 2>&1
grep -E "disabled|option:|REPORT" ~/tools/ghproj/import2.log; tail -5 ~/tools/ghproj/import2.log
