#!/bin/bash
cd ~/ota-work
O=<project>/re/drivers-misc
V=~/ota-work/apctv/vmx/vmlinux
{
echo "== multi_ir.rc"; cat julyx/sys/etc/init/multi_ir.rc
for f in $(find julyx tree/new -name 'libmultiir*.so' 2>/dev/null | head -4); do echo "== $f"; strings -n 4 $f | grep -iE "/|%|kl|uinput|ir|key|mouse|map|conf|addr|code|power|name" | head -80; done
echo "== sunxi-ir-dev.c strings (vmlinux, near)"
strings -a -t x $V | grep -iE "ir_rx|ir_protocol|sunxi-ir|s_cir|rc_map_sunxi|ir_addr|ir_power|power_key|cir_param|ir-power|ir_key|supply_vol|Rx FIFO|ir_boot|ir_wake|wakeup" | grep -viE "wowlan|wow|hci|cfg80211|nl80211|regulator|rtc|usb" | head -60
echo "== proc sunxi ir name"
strings -a $V | grep -iE "^sunxi_ir|^ir_protocol|^sunxi-ir|^ir_|_ir$|^rc-sunxi" | head
} > $O/15_ir2.txt 2>&1
