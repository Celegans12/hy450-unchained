#!/bin/bash
D=~/ota-work/dt/sunxi.dts
sed -n 1077,1345p $D | grep -v -E "^\s*$" 
echo ======
sed -n 1470,1502p $D
echo ======USB
sed -n 2396,2530p $D | grep -E "\{|status|usb_|port|detect|vbus|compatible"
echo ======STBY
sed -n 2797,2960p $D
sed -n 2960,3020p $D
