#!/bin/bash
# build 2c: 34 (regenerate 0900: FEL marker back on, vdd-cpu ramp 25) -> 182 (kernel, modules, AOSP Mali, image)
N=<project>/re/newos
L=~/build/h713/build2c-$(date +%Y%m%d-%H%M).log
{
echo "== start $(date)"
sed -i 's/\r$//' $N/34_addboard.sh $N/182_build_mali.sh $N/161_install_hy450_tree.sh $N/176_rebuild_for_android_kernel.sh $N/151_build_android_kernel.sh $N/162_aosp_build_hy450.sh $N/163_make_usb_image.sh
bash $N/34_addboard.sh && grep -c "fel-mode-magic" ~/build/h713/mainline/patches/kernel/0900-arm64-dts-h713-add-the-hy450-board-dts.patch
bash $N/182_build_mali.sh
echo "== end $(date) rc=$?"
} > $L 2>&1
echo $L
