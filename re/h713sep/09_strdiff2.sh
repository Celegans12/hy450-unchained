#!/bin/bash
# Readable-string diffs (>=8 chars, word-like) for kernel Image and changed vendor binaries/apks configs.
W=~/fwdl/h713_20250922_gd/work; J=~/ota-work/tree/july; SV=$W/tree/vendor_a
sd(){ diff <(strings -n 8 "$1" | awk '{n=gsub(/[A-Za-z_ ]/,"&"); if(n/length($0)>0.85 && $0~/[a-z][a-z][a-z][a-z]/) print}' | grep -v H713_SDK | sort -u) <(strings -n 8 "$2" | awk '{n=gsub(/[A-Za-z_ ]/,"&"); if(n/length($0)>0.85 && $0~/[a-z][a-z][a-z][a-z]/) print}' | grep -v H713_SDK | sort -u) | grep '^[<>]' | head -${3:-40}; }
echo "######## kernel Image"; sd $W/jul/kernel $W/ex/kernel 120
for f in bin/hw/hostapd bin/hw/wpa_supplicant bin/hw/tvserver lib/libtvpq.so lib/libvideo.so lib/libOmxVdec.so lib/hw/audio.primary.ares.so lib/hw/hdmi_cec.ares.so; do echo "######## $f"; sd $J/vendor/$f $SV/$f 40; done
echo "######## SDK path tags"; strings $J/vendor/lib/modules/mali_kbase.ko | grep -o 'H713_SDK[^/]*' | sort -u; strings $SV/lib/modules/mali_kbase.ko | grep -o 'H713_SDK[^/]*' | sort -u
