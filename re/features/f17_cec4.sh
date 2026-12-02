#!/bin/bash
cd ~/ota-work/julyx
ls vbin | head; grep -i -E "cec|tv_input" vbin.txt | head
B=$(find . -path "*bin/hw/android.hardware.tv.cec@1.0-service" 2>/dev/null | head -1); echo B=$B
[ -n "$B" ] && { readelf -d $B | grep NEEDED; strings -n 5 $B | grep -i -E "cec|tvserver|arc|hdmi|/dev|dlopen|\.so" | head -40; }
find . -iname "hdmi_cec*.so" -o -iname "libhdmicec*" 2>/dev/null | head
