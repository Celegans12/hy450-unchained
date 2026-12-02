#!/bin/bash
# Shallow clones of the gralloc candidates (source only, nothing built or run).
set -e
D=~/build/h713/gralloc; mkdir -p $D; cd $D
cl(){ [ -d "$3/.git" ] || git clone -q --depth 1 -b "$2" "$1" "$3"; (cd $3 && echo "$3: $(git log -1 --format='%h %cd %s' --date=short)"); }
cl https://github.com/gugugaga-rockchip/android_hardware_rockchip_libgralloc_bifrost.git lineage-23.2 rk-lineage
cl https://github.com/TinkerBoard-Android/rockchip-android-hardware-libgralloc-bifrost.git android14-rockchip rk-a14
cl https://github.com/codewalkerster/platform_hardware_amlogic_gralloc.git openlinux/ott/u-amlogic aml
cl https://gitlab.arm.com/arm-reference-solutions/gralloc.git r41p0-01eac0 arm-r41p0
du -sh rk-lineage rk-a14 aml arm-r41p0
for t in rk-lineage aml arm-r41p0; do echo "== $t"; (cd $t && ls; ls src 2>/dev/null; ls service 2>/dev/null; ls service/aidl 2>/dev/null; ls src/stablec 2>/dev/null) | tr '\n' ' '; echo; done
