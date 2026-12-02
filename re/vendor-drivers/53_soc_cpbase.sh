#!/bin/bash
# Copy a public base file into src-reconstructed (only if the target does not exist yet): 53_soc_cpbase.sh <tree> <path>
R=<project>/re/vendor-drivers/src-reconstructed
mkdir -p $(dirname $R/$2)
[ -e $R/$2 ] && { echo "exists: $2"; exit 1; }
cp ~/tools/bsp/$1/$2 $R/$2 && echo "copied $1/$2"
