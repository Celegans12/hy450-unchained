#!/bin/bash
cd ~/ota-work
O=<project>/re/drivers-misc
{
echo "== file_contexts for relevant nodes"
grep -hE "input|uinput|sunxi_smc|soc_info|bootevent|sunxi_ir|sunxi-reg|hwrng|video|i2c|sunxi_standby|sunxi_info|sys_info" julyx/vendor/etc/selinux/vendor_file_contexts 2>/dev/null
grep -hE "genfscon.*(bootevent|sunxi_ir|sunxi_info|sunxi_standby)" julyx/vendor/etc/selinux/*.cil julyx/sys/etc/selinux/*.cil 2>/dev/null
echo "== allow rules on input_device (vendor + plat)"
grep -hE "\(allow [^ ]+ input_device \(chr_file" julyx/vendor/etc/selinux/vendor_sepolicy.cil julyx/sys/etc/selinux/plat_sepolicy.cil 2>/dev/null | head -40
grep -hE "input_device" julyx/vendor/etc/selinux/vendor_sepolicy.cil | head -40
echo "== typeattributeset for appdomain/untrusted on input"
grep -hE "neverallow.*input_device" julyx/sys/etc/selinux/plat_sepolicy.cil | head
} > $O/18_se.txt 2>&1
ls julyx/sys/etc/selinux/ julyx/vendor/etc/selinux/ >> $O/18_se.txt 2>&1
