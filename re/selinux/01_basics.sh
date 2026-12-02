#!/bin/bash
# Basic look at the July policy tree (read-only).
cd ~/ota-work/tree/july
V=vendor/etc/selinux; S=system/system/etc/selinux; P=product/etc/selinux
cat $V/plat_sepolicy_vers.txt
ls system/system/system_ext/etc/selinux 2>/dev/null
ls $P $P/mapping
wc -l $V/*.cil $S/*.cil $P/*.cil
echo "== types of interest"
grep -hoE "^\(type (tvserver|multi_ir|oemfs|hal_audio_default|hy[a-z_]*|sysfs_prj[a-z_]*|[a-z_]*tv[a-z_]*_device)\)" $V/*.cil $S/*.cil $P/*.cil | sort -u
echo "== oemfs in vendor cil"
grep -n "oemfs" $V/vendor_sepolicy.cil | head -40
echo "== oemfs in plat cil (allow lines)"
grep -n "oemfs" $S/plat_sepolicy.cil | head -40
