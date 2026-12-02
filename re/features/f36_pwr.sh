#!/bin/bash
cd ~/ota-work/vapps/jadx/MagcubicOS/sources
F=com/softwinner/tv/AwTvSystemManager.java
grep -n -E "PowerOnMode|PowerMode|Timer|Standby|Wakeup|Cec|CEC|Arc" $F | head -40
L=$(grep -n "setPowerOnMode" $F | head -1 | cut -d: -f1); [ -n "$L" ] && sed -n "${L},$((L+25))p" $F
grep -rn "E_AW_POWER_MODE" com/softwinner/tv/common/AwTvSystemTypes.java 2>/dev/null | head
T=~/ota-work/tree/july/vendor
strings -n 5 $T/bin/hw/tvserver 2>/dev/null | grep -i -E "power_?mode|powermode|poweron|power_on|ac_on|bootmode|standby" | head -20
L2=$(find $T/lib -name "libtvpq.so" -o -name "libtvsystem*.so" -o -name "libhaldevice*.so" | head -5); for l in $L2 $(ls $T/lib/*.so | xargs grep -l -i "PowerMode" 2>/dev/null | head -5); do echo "## $l"; strings -n 5 $l | grep -i -E "powermode|power_mode|poweron|power_on|ac_on|setenv|bootmode" | head -10; done
