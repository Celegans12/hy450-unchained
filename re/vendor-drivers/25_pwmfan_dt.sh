#!/bin/bash
# Print the HY450's pwm-fan device-tree node (and its children) from the stock DT.
D=~/ota-work/dt/sunxi.dts
n=$(grep -n 'compatible = "pwm-fan";' $D | head -1 | cut -d: -f1)
start=$(awk -v n=$n 'NR<n && /\{$/ {s=NR} END{print s}' $D)
awk -v s=$start 'NR>=s { print; o+=gsub(/\{/,"{"); c+=gsub(/\}/,"}"); if (NR>s && o==c) exit }' $D
