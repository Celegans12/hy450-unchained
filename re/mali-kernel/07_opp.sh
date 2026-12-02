#!/bin/bash
D=~/ota-work/dt/sunxi.dts
sed -n '2617,2720p' $D
grep -n -B2 -A12 'phandle = <0x60>' $D | head -30
grep -n -B5 -A5 'phandle = <0x12>' $D | head -20
sed -n 525,545p $D
