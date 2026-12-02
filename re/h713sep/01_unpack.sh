#!/bin/bash
# Unpack Sep-2025 H713 update.img (read-only on input). Also extract the July factory image's boot-chain entries.
set -u
A=<project>/device-audit; O=<project>/re/h713sep/out
S=~/fwdl/h713_20250922_gd; W=$S/work; mkdir -p $W/ex $W/lp $W/tree $W/jul
cd $W
python3 -I $A/awimg_list.py $S/update.img > $O/01_imglist_sep.txt
cat $O/01_imglist_sep.txt
python3 -I $A/awimg_list.py $S/update.img $W/ex $(awk 'NR>1{print $NF}' $O/01_imglist_sep.txt | grep -E '\.(fex|bin|img|TSE|cfg|ini)$' | grep -v '^super.fex$' | tr '\n' ' ') >/dev/null 2>&1
python3 -I $A/awimg_list.py $S/update.img $W/ex super.fex >/dev/null
ls -la ex | head -80
if [ "$(xxd -p -l4 ex/super.fex)" = "3aff26ed" ]; then simg2img ex/super.fex super.raw && rm ex/super.fex; else mv ex/super.fex super.raw; fi
python3 -I $A/lp_unpack.py super.raw lp | tee $O/01_lp_sep.txt
for n in system_a vendor_a product_a; do f=lp/$n.img; [ -s $f ] || continue; mkdir -p tree/$n; debugfs -R "rdump / tree/$n" $f >/dev/null 2>&1; done
rm -f super.raw
du -sh tree/*
J="<project>/vendor-fw/hy450-androidpctv/Magcubic HY450 Allwinner H726.img"
python3 -I $A/awimg_list.py "$J" > $O/01_imglist_jul.txt
python3 -I $A/awimg_list.py "$J" $W/jul boot0_nand.fex boot0_sdcard.fex sys_partition.fex toc0.fex toc1.fex u-boot.fex boot_package.fex boot-resource.fex env.fex boot.fex vendor_boot.fex dtbo.fex sunxi.fex scp.fex optee.fex monitor.fex config.fex sys_config.fex board.fex >/dev/null 2>&1
ls -la jul
