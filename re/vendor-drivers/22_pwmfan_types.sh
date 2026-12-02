#!/bin/bash
# Struct layouts + type list for pwm_fan.c, from DWARF via gdb.
O=<project>/re/vendor-drivers/out/pwm_fan; mkdir -p $O
V=~/ota-work/apctv/vmx/vmlinux
# types declared in pwm_fan.c (gdb 'info types' groups by file)
gdb -q -batch -nx -ex "set width 0" -ex "info types ." $V 2>/dev/null \
 | awk '/^File .*pwm_fan\/pwm_fan.c:/{f=1;next} /^File /{f=0} f' > $O/types_in_file.txt
cat $O/types_in_file.txt
{ echo "set width 0"; echo "set print type hex on"
  grep -oE "(struct|enum|union) [A-Za-z0-9_]+" $O/types_in_file.txt | sort -u | while read k n; do echo "echo \\n==== $k $n\\n"; echo "ptype /o $k $n"; done
  for t in pwm_fan_data; do echo "echo \\n==== struct $t\\n"; echo "ptype /o struct $t"; done
} > $O/types.gdb
gdb -q -batch -nx -x $O/types.gdb $V > $O/types.txt 2>&1
wc -l $O/types.txt
