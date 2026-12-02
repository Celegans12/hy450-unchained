#!/bin/bash
# Compile-test one or more reconstructed .c files as a module against the stock kit and check symbol CRCs.
# usage: 30_buildtest.sh name file1.c [file2.c ...]   (paths relative to src-reconstructed/)
R=<project>/re/vendor-drivers/src-reconstructed
N=$1; shift
T=$R/build-test-$N; rm -rf $T; mkdir -p $T
objs=""
for f in "$@"; do b=$(basename $f .c)_rc; cp $R/$f $T/$b.c; objs="$objs $b.o"; done
if [ $# -eq 1 ]; then echo "obj-m := $objs" > $T/Kbuild
else echo "obj-m := ${N}_rc.o" > $T/Kbuild; echo "${N}_rc-y :=$objs" >> $T/Kbuild; fi
echo "ccflags-y := -Wall $EXTRA_CFLAGS" >> $T/Kbuild
bash <project>/mods/kernel/08_check.sh $T 2>&1 \
 | grep -E "error|warning|WARNING|versions|LD \[M\]|MISMATCH" | grep -v "defined but not used" | sed 's#~/kbuild/build/##'
