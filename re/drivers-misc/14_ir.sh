#!/bin/bash
cd ~/ota-work
O=<project>/re/drivers-misc
V=~/ota-work/apctv/vmx/vmlinux
{
echo "== multi_ir_vendor.rc"; cat julyx/vendor/etc/init/multi_ir_vendor.rc
grep -rn "multi_ir" julyx/sys/etc/init 2>/dev/null; find . -name '*.rc' -path '*julyx*' | xargs grep -ln multi_ir 2>/dev/null
echo "== multi_ir_vendor strings"; strings -n 4 julyx/vbin/multi_ir_vendor | grep -viE "^_|^\.|gnu|libc|cxa" | head -120
echo "== multi_ir (system) strings"; strings -n 4 julyx/sbin/multi_ir | grep -iE "/|kl|uinput|ir|key|mouse|map|conf" | head -80
echo "== libXcTouch strings"; strings -n 4 tree/new/product/app/tpjz_allwinner/lib/arm/libXcTouch.so | grep -viE "^_Z|^\.|gnu_|__cxa" | head -80
echo "== sunxi-ir-dev strings in vmlinux (around ir)"
strings -a $V | grep -iE "ir_rx|sunxi_ir|ir_protocol|ir_cmd|ir_addr|ir-uinput|sunxi-ir|ir_power|ir_key|rc_map_sunxi|rc-sunxi|multi_ir|NEC|RC5|cir_param|ir_rx_data" | sort -u | head -80
} > $O/14_ir.txt 2>&1
