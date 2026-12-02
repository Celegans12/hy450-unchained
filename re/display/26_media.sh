#!/bin/bash
export MTOOLS_SKIP_CHECK=1
P=<project>/backup/partitions
O=<project>/re/display/out/media_data; mkdir -p $O
mdir -/ -a -i $P/media_data.img ::/ 2>&1 | grep -vE '^\s*$' | head -60
mcopy -n -s -i $P/media_data.img ::/ $O/ 2>/dev/null
cd $O; find . -type f -exec md5sum {} \; | head -40
for f in $(find . -name '*.ini' -o -name '*.txt' -o -name '*.cfg' -o -name '*.json' -o -name '*.xml' | head); do echo "== $f"; head -c 600 $f; echo; done
md5sum bootlogo.bmp ../jul/bootlogo.bmp ../feb/bootlogo.bmp 2>/dev/null
file ../jul/bootlogo.bmp ../feb/bootlogo.bmp ../jul/mips/LogoRegData.bin ../jul/bat/bootlogo.bmp
