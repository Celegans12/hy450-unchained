#!/bin/bash
# Build-test reconstructed SoC files: 53_soc_build.sh name relpath [extra-include-dir-under-gk]
R=<project>/re/vendor-drivers
N=$1; F=$2; I=$3
if [ -n "$I" ]; then export EXTRA_CFLAGS="-I~/tools/bsp/gk/$I"; fi
bash $R/30_buildtest.sh $N $F
