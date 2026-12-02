#!/bin/bash
D=~/ota-work/dt/sunxi.dts
sed -n 55,135p $D; echo ....; sed -n 640,730p $D; echo ....; sed -n 1060,1076p $D; echo ...; sed -n 2230,2400p $D
echo "== opp_table"; awk '/opp_table \{|opp_table@|opp-table/{f=1} f{print; if(/^\t\t\};/) exit}' $D | head -60
