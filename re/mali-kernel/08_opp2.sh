#!/bin/bash
D=~/ota-work/dt/sunxi.dts
sed -n '2720,2900p' $D | grep -E 'opp@|opp-hz|microvolt' | awk '/opp@/{printf "\n%s ",$1} /microvolt/{printf "%s ",$0}' | sed 's/opp-microvolt-//g; s/\t//g'
echo; sed -n '2880,2909p' $D
