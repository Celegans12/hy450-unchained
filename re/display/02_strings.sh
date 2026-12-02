#!/bin/bash
O=<project>/re/display/out
cd $O/jul/mips
strings -n 5 display.bin > $O/display_strings.txt
wc -l $O/display_strings.txt
grep -inE 'version|build|20[12][0-9]|svn|git|v[0-9]+\.[0-9]' $O/display_strings.txt | head -40
echo ---KEYSTONE
grep -iE 'keystone|warp|corner|trape|ks_|kstn|8pt|curve|point' $O/display_strings.txt | head -80
echo ---TSE
grep -iE 'tse|database|project|pq_|logo' $O/display_strings.txt | head -60
