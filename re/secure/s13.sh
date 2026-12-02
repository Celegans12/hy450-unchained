#!/bin/bash
D=~/ota-work/dt/sunxi.dts
for l in 2007 2140; do awk -v L=$l 'NR<=L && /\{$/ {h=$0; n=NR} NR==L{print n": "h; exit}' $D; done
grep -n "suspend\|standby" $D | head -20
