#!/bin/bash
T=~/ota-work/tree/july/vendor
L=$T/lib/hw/hdmi_cec.ares.so
readelf -d $L | grep NEEDED
strings -n 4 $L | grep -v -E "^_Z|^\.|^__" | grep -i -E "cec|arc|tv|port|hdmi|vendor|/dev|persist|cpu_comm|Trid|SubDevice|error|addr|osd|power|standby|wake" | head -80
