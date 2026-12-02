#!/bin/bash
R=~/fwdl/repos/allwinner-h713-linux/docs
sed -n 1,200p $R/subsystems/standby.md
echo ====HDR
sed -n 110,150p $R/subsystems/hdmi-in.md
echo ====HW
grep -n -i -E "fan|tach|accel|sc7a20|stk|led|mic|usb|spdif|headphone|speaker|amp" $R/hardware.md | head -50
