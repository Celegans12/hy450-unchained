#!/bin/bash
V=$(find ~/ota-work -maxdepth 4 -name "vmlinux*" 2>/dev/null | head -3); echo "$V"
V=$(echo "$V" | head -1)
strings -n 4 $V | grep -iE "sensor_calib|gsensor_data|/oem/|sensor_offset|xyz_data|ANGLE=|SWAY=|XSND|prj343x|sensor_report|sensor_angle|sensor_type|keystone|cali" | sort -u | head -60
echo ---
nm $V 2>/dev/null | grep -iE "prj343x|sensor_(offset|angle|report|type)|xyz_data|gsensor" | head -40
