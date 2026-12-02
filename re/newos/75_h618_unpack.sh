#!/bin/bash
# Unpack the T95 H616 Android 12 IMAGEWTY: list entries, extract super/vendor, unsparse, lpunpack, pull GPU files.
set -e
D=~/fwdl/h618-t95; cd $D; I=T95-H616-a12-u6-user.img
A=<project>/device-audit/awimg_list.py
python3 -I $A $I > list.txt; grep -E 'super|vendor|system|boot|\.fex' list.txt | head -40
LP=$(command -v lpunpack || ls ~/ota-tools/*/lpunpack ~/ota-tools/lpunpack ~/ota-tools/bin/lpunpack 2>/dev/null | head -1); echo "lpunpack: $LP"
mkdir -p ex; N=$(awk '/super/{print $1}' list.txt | head -1)
if [ -n "$N" ]; then
  python3 -I $A $I ex $N >/dev/null; S=ex/$(basename $N)
  file $S | cut -c1-120
  if file $S | grep -q 'sparse'; then simg2img $S ex/super.raw; S=ex/super.raw; fi
  mkdir -p parts; $LP $S parts/; ls -la parts
else
  V=$(awk '/vendor/{print $1}' list.txt | head -3 | tr '\n' ' '); python3 -I $A $I ex $V; ls -la ex
fi
