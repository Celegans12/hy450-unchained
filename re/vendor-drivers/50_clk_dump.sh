#!/bin/bash
# Normalized data dump for diffing vendor vs. a compiled source.
# usage: 50_clk_dump.sh vendor <relpath.c> <out>
#        50_clk_dump.sh obj <relpath.c> <object.o> <out>     (object compiled with -g)
#        50_clk_dump.sh build <tag> <src.c> <incdir>          (compile src as module -> prints .o path)
. <project>/mods/kernel/env.sh
R=<project>/re/vendor-drivers
V=~/ota-work/apctv/vmx/vmlinux
W=$KB/clkwork; mkdir -p $W
[ -f $W/vmlinux.nm ] || ${CROSS_COMPILE}nm -S $V > $W/vmlinux.nm
case $1 in
vendor)
  F=$2; B=$(basename $F .c); O=$3
  awk '{print $3}' $R/out/prep/$B/globals.txt | grep -v __of_table > $W/$B.vsyms
  DUMP_SRC=$B.c DUMP_SYMS=$W/$B.vsyms DUMP_NM=$W/vmlinux.nm DUMP_OUT=$O \
    gdb -q -batch -nx -ex "set width 0" -x $R/50_clk_dump.py $V 2>&1 | grep -v "^$" | head
  ;;
obj)
  F=$2; B=$(basename $F .c); OBJ=$3; O=$4
  E=$W/$B.$(basename $OBJ .o).elf
  # resolve undefined symbols to their stock vmlinux addresses so pointers symbolize the same way
  ${CROSS_COMPILE}nm -u $OBJ | awk '{print $2}' | sort -u > $W/undef.txt
  DS=$(awk 'NR==FNR{u[$1]=1;next} ($NF in u) && !seen[$NF]++ {printf " --defsym=%s=0x%s", $NF, $1}' $W/undef.txt $W/vmlinux.nm)
  ${CROSS_COMPILE}ld -o $E -e 0 -Ttext=0x10000 --unresolved-symbols=ignore-all $DS $OBJ 2>&1 | head -5
  ${CROSS_COMPILE}nm -S $E > $E.nm
  cat $E.nm $W/vmlinux.nm > $E.nmall
  ${CROSS_COMPILE}nm $OBJ | awk '$2 ~ /^[dDrRbB]$/ {print $3}' | grep -vE "^__(compound_literal|func__|UNIQUE_ID|of_table|initcall|exitcall|mod_|kstrtab|ksymtab|crc_)|^_+(this_module|module)|\.$" > $W/$B.osyms
  DUMP_SRC=$(basename $OBJ | sed 's/\.o$/.c/') DUMP_SYMS=$W/$B.osyms DUMP_NM=$E.nm DUMP_OUT=$O \
    gdb -q -batch -nx -ex "set width 0" -x $R/50_clk_dump.py $E 2>&1 | grep -v "^$" | head
  ;;
build)
  TAG=$2; SRC=$3; INC=$4
  D=$KB/clkwork/src-$TAG; rm -rf $D; mkdir -p $D
  b=$(basename $SRC .c)_$TAG; { echo "#undef MODULE /* keep OF_DECLARE tables for the data dump */"; cat $SRC; } > $D/$b.c
  printf 'obj-m := %s.o\nccflags-y := -Wall -g -I%s\n' $b $INC > $D/Kbuild
  bash <project>/mods/kernel/08_check.sh $D 2>&1 | grep -E "error|warning|versions|MISMATCH" | grep -v "defined but not used"
  echo "OBJ $KB/build/src-$TAG/$b.o"
  ;;
esac
