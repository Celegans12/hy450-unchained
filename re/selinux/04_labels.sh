#!/bin/bash
cd ~/ota-work/tree/july
V=vendor/etc/selinux; S=system/system/etc/selinux
echo "== vendor_file_contexts: dev nodes / oem / data vendor"
grep -nE "hidtvreg|cpu_comm|demux|mcu_comm|memremap|cedar|sunxi_smc|mali|/oem|/data/vendor|tvconfig|audio_d|/dev/input|bufmem|prj|multi_ir|tvserver" $V/vendor_file_contexts
echo "== plat_file_contexts: /oem /data/vendor"
grep -nE "^/oem|^/data/vendor|^/data/ota_package|^/dev/block/mmcblk0" $S/plat_file_contexts
echo "== genfscon in vendor cil"
grep -n "genfscon" $V/vendor_sepolicy.cil | head -80
echo "== fstab oem"
grep -rn "oem" vendor/etc/fstab* 2>/dev/null | head; ls vendor/etc | grep -i fstab
