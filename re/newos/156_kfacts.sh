#!/bin/bash
# Facts for the Android device config from the mainline tree (read-only): USB/MMC node addresses, display
# driver names, the module list of the last build, console path.
M=~/build/h713/mainline
T=$(ls -d $M/build/linux-6.18.38-*/ | head -1)
D=$T/arch/arm64/boot/dts/allwinner
echo "== usb / ehci / ohci / otg nodes"; grep -hnE "^\s*(usb|ehci|ohci|usbphy|usb_otg)[^ ]*@[0-9a-f]+ *\{" $D/sun50i-h713*.dtsi | head -20
echo "== mmc nodes"; grep -hnE "^\s*mmc[0-9]?@[0-9a-f]+ *\{" $D/sun50i-h713*.dtsi | head
echo "== stdout-path"; grep -hn "stdout-path\|serial0 =" $D/sun50i-h713*.dts* | head -5
echo "== display/drm compatibles"; grep -hoE 'compatible = "[^"]*(display|tcon|de2|mixer|drm|hdmi|tvtop|h713-(de|vo|disp))[^"]*"' $D/sun50i-h713*.dtsi | sort -u | head -20
echo "== drm drivers (Kconfig, h713)"; grep -rlE "h713" $T/drivers/gpu/drm --include=Kconfig* | head; grep -rhE "^\s*\.name\s*=\s*\"[a-z0-9_-]+\"" $T/drivers/gpu/drm/sun4i/*.c 2>/dev/null | sort -u | head
echo "== modules"; find $M/build/modroot.*/ -name '*.ko' | sed 's|.*/||' | sort | tr '\n' ' '; echo
