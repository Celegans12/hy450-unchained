#!/bin/bash
# Unpack HY300Pro H713 May-2025 super (vendor/system/product) + boot images for all three. Read-only on inputs.
set -u
A=<project>/device-audit
H3=~/fwdl/hy300pro_h713_apctv; W=$H3/drv; mkdir -p $W/lp $W/tree $W/img
IMG="$H3/x/Magcubic HY300 Pro Allwinner H713.img"
python3 -I $A/awimg_list.py "$IMG" > $W/imglist.txt
python3 -I $A/awimg_list.py "$IMG" $W/img boot.fex vendor_boot.fex boot_package.fex dtbo.fex >/dev/null
grep -E 'boot|vmlinux|super|package|dtbo' $W/imglist.txt
cd $W
if [ ! -f super.raw ]; then
  if [ "$(xxd -p -l4 $H3/ex/super.fex)" = "3aff26ed" ]; then simg2img $H3/ex/super.fex super.raw; else ln -sf $H3/ex/super.fex super.raw; fi
fi
python3 -I $A/lp_unpack.py super.raw lp | tee lp_list.txt
for n in vendor_a system_a product_a vendor_dlkm_a; do f=lp/$n.img; [ -s $f ] || continue; mkdir -p tree/$n
  if dump.erofs $f >/dev/null 2>&1; then fsck.erofs --extract=tree/$n $f >/dev/null 2>&1 || true; else debugfs -R "rdump / tree/$n" $f >/dev/null 2>&1 || true; fi; done
du -sh tree/*
# H726 boot packages
for d in hy450max_mf hy350max_20260113; do
  mkdir -p ~/fwdl/$d/drv/img
  python3 -I $A/awimg_list.py ~/fwdl/$d/$( [ $d = hy450max_mf ] && echo HY450MAX_Root.img || echo update.img ) ~/fwdl/$d/drv/img boot.fex vendor_boot.fex boot_package.fex dtbo.fex vmlinux.fex >/dev/null
  ls -la ~/fwdl/$d/drv/img
done
