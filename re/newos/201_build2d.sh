#!/bin/bash
# build 2d (2026-12-08): 2c + CPU idle on (cmdline; needs the TF-A 0033 BL31 in the FEL U-Boot, rebuilt by 171),
# V8 colour (kernel 0915) + overlay planes on, kernel 0916 (start_off option) and 0917 (VE version line),
# CPU max 1512, frames in flight (0046/0047) and 1080p scale-down (0048/0049).
# 34 (regenerate 0900) -> 182 (kernel, modules, AOSP Mali, image) -> 195 (image checker).
N=<project>/re/newos
L=~/build/h713/build2d-$(date +%Y%m%d-%H%M).log
{
echo "== start $(date)"
sed -i 's/\r$//' $N/34_addboard.sh $N/182_build_mali.sh $N/161_install_hy450_tree.sh $N/176_rebuild_for_android_kernel.sh $N/151_build_android_kernel.sh $N/162_aosp_build_hy450.sh $N/163_make_usb_image.sh $N/195_verify_mali_image.sh
bash $N/34_addboard.sh && grep -c "fel-mode-magic" ~/build/h713/mainline/patches/kernel/0900-arm64-dts-h713-add-the-hy450-board-dts.patch
bash $N/182_build_mali.sh
echo "== 182 rc=$?"
bash $N/195_verify_mali_image.sh
echo "== end $(date)"
} > $L 2>&1
echo $L
