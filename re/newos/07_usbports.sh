#!/bin/bash
# Which USB controller is wired to the HY450's USB-A port? FEL (BROM) only talks on USB0 (OTG).
D=~/ota-work/dt/sunxi.dts
[ -f $D ] || D=$(ls ~/ota-work/dt/*.dts | head -1)
echo "dts: $D"
for u in usbc0 usbc1 usbc2; do echo "== $u"; awk -v u="$u@" 'index($0,u){f=1} f{print} f&&/};/{exit}' $D | grep -vE "^\s*$" | head -22; done
grep -nE "ehci[0-9]|ohci[0-9]|udc|otg" $D | head -20
echo "== U-Boot DT (pkg) usb nodes"; grep -n -iE "usbc0|usb_port_type|usb_detect|udisk|auto_update|auto_next" <project>/re/bootloader/out_dt_grep.txt <project>/re/bootloader/out_dt_sysconfig.txt 2>/dev/null | head -20
