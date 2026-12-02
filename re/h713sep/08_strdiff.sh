#!/bin/bash
# String-level diffs for source-changed modules, kernel Image, and changed vendor binaries.
W=~/fwdl/h713_20250922_gd/work; J=~/ota-work/tree/july; SV=$W/tree/vendor_a
sd(){ diff <(strings -n 6 "$1" | grep -v H713_SDK | sort -u) <(strings -n 6 "$2" | grep -v H713_SDK | sort -u) | grep '^[<>]' | head -${3:-40}; }
for m in aic8800_fdrv aic8800_bsp 88x2bs; do echo "######## $m"; sd $J/vendor/lib/modules/$m.ko $SV/lib/modules/$m.ko 40; done
echo "######## sections size fdrv"; for f in $J/vendor/lib/modules/aic8800_fdrv.ko $SV/lib/modules/aic8800_fdrv.ko; do size -A $f | grep -E '^\.(text|data|rodata) '; done
echo "######## kernel Image strings diff"; sd $W/jul/kernel $W/ex/kernel 80
for f in bin/hw/hostapd bin/hw/wpa_supplicant bin/hw/tvserver lib/libtvpq.so lib/libvideo.so lib/libOmxVdec.so lib/hw/audio.primary.ares.so lib/hw/hdmi_cec.ares.so lib/libbt-xradio.so; do echo "######## $f ($(stat -c%s $J/vendor/$f) -> $(stat -c%s $SV/$f))"; sd $J/vendor/$f $SV/$f 30; done
