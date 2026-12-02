#!/bin/bash
V=$(ls ~/ota-work/kre/vmlinux* ~/ota-work/kre/*/vmlinux 2>/dev/null | head -1); echo "V=$V"
[ -z "$V" ] && V=$(find ~/ota-work -maxdepth 3 -name "vmlinux*" 2>/dev/null | head -1)
echo "V=$V"
strings -n 5 $V | grep -iE "sensor_calib|gsensor_data|/oem/|sensor_offset|xyz_data|ANGLE=%|SWAY=|XSND" | head -20
