#!/bin/bash
T=~/ota-work/tree/july
grep -n dontaudit $T/vendor/etc/selinux/vendor_sepolicy.cil | head -20
grep -c dontaudit $T/vendor/etc/selinux/vendor_sepolicy.cil
echo "== permissive domains"; grep -n "typepermissive" $T/vendor/etc/selinux/*.cil $T/system/system/etc/selinux/*.cil | head
echo "== multi_ir_vendor oemfs"; python3 <project>/re/selinux/cilq.py rules multi_ir_vendor oemfs
echo "== hal_tv_input oemfs/sysfs"; python3 <project>/re/selinux/cilq.py rules hal_tv_input_default oemfs
