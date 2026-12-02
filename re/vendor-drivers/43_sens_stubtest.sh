#!/bin/bash
# Like 30_buildtest.sh for one reconstructed file, plus a test-only stub .c (absolute path) that defines the
# non-exported register-layer symbols, so modpost can finish and the CRC check runs.
# usage: 43_sens_stubtest.sh name path/relative/to/src-reconstructed.c /abs/stub.c
R=<project>/re/vendor-drivers/src-reconstructed
N=$1; T=$R/build-test-$N; rm -rf $T; mkdir -p $T
cp $R/$2 $T/main_rc.c; cp $3 $T/stub_rc.c
printf 'obj-m := %s_rc.o\n%s_rc-y := main_rc.o stub_rc.o\nccflags-y := -Wall\n' $N $N > $T/Kbuild
bash <project>/mods/kernel/08_check.sh $T 2>&1 \
 | grep -E "error|warning|WARNING|ERROR|versions|LD \[M\]|MISMATCH" | grep -v "defined but not used" | sed 's#~/kbuild/build/##'
