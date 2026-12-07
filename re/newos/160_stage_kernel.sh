#!/bin/bash
# Stage the Android-configured HY450 kernel for device/magcubic/hy450-kernel: Image (uncompressed), DTB,
# all modules of that build. Prints a check of the key Android options first.
set -e
M=~/build/h713/mainline/build
# the current Android tree: android fragment (binder) + ext4 security labels (2026-12-05)
T=""
for t in $(ls -dt $M/linux-6.18.38-*/); do
  grep -q '^CONFIG_ANDROID_BINDER_IPC=y' $t/.config && grep -q '^CONFIG_EXT4_FS_SECURITY=y' $t/.config && { T=$t; break; }
done
[ -n "$T" ] || { echo "no Android kernel tree with EXT4_FS_SECURITY (run 151)"; exit 1; }
H=$(basename $T | sed 's/linux-6.18.38-//'); echo "kernel tree $H"
[ "$(cat $T/include/config/kernel.release)" = 6.18.38 ] || exit 1
for o in EXT4_FS_SECURITY ANDROID_BINDER_IPC ANDROID_BINDERFS SECURITY_SELINUX BPF_SYSCALL PSI MEMCG CPUSETS FUSE_FS DM_VERITY \
         DMABUF_HEAPS_SYSTEM ZRAM_BACKEND_LZ4 LRU_GEN CFI SHADOW_CALL_STACK RANDOMIZE_BASE COMPAT ARM64_4K_PAGES DRM_PANFROST DRM_SUN50I_H713_AFBD; do
  printf "%-22s %s\n" $o "$(grep -E "^(# )?CONFIG_${o}[= ]" $T/.config | head -1)"; done
O=~/build/h713/hy450-kernel; rm -rf $O; mkdir -p $O/dtb $O/modules
cp $T/arch/arm64/boot/Image $O/Image
# Android DTB = the HY450 tree + USB0 as a host (mods/mainline-hy450/usbhost: dr_mode host on EHCI0/OHCI0, the
# one USB-A socket carries the Android stick); same name, so BoardConfig and 163 need no change
D=$T/arch/arm64/boot/dts/allwinner; W=$(mktemp -d)
cp <project>/mods/mainline-hy450/usbhost/sun50i-h713-hy450-usbhost.dts $W/
cpp -nostdinc -undef -D__DTS__ -x assembler-with-cpp -I $D -I $T/scripts/dtc/include-prefixes $W/sun50i-h713-hy450-usbhost.dts 	| $T/scripts/dtc/dtc -I dts -O dtb -q -o $O/dtb/sun50i-h713-hy450.dtb -
$T/scripts/dtc/dtc -I dtb -O dts $O/dtb/sun50i-h713-hy450.dtb 2>/dev/null | grep -c 'dr_mode = "host"' | grep -qx 2 || { echo "DTB without dr_mode host"; exit 1; }
# hdmirx is included since 2026-12-06: on Android ueventd answers its missing HDCP 2.2 key file at once (the 60 s wait
# was desktop udev's user-helper fallback); it needs the vendor ARISC firmware for EDID/HPD (vendor/magcubic/hy450-vendorfw,
# modules.options firmware=vendor). ce-test is a test module
find $M/modroot.${H:0:8} -name '*.ko' ! -name 'h713-ce-test.ko' -exec cp {} $O/modules/ \;
cp $T/.config $O/config-6.18.38-android
# AIC8800 Wi-Fi/BT (build.sh aic8800 against this same kernel tree) + the SDIO D80 firmware from the pinned tarball
for m in aic8800_bsp aic8800_fdrv aic8800_btlpm; do cp $M/out/modules/$m.ko $O/modules/; done
[ "$(modinfo -F vermagic $O/modules/aic8800_fdrv.ko)" = "$(modinfo -F vermagic $O/modules/panfrost.ko)" ] || { echo "aic8800 vermagic mismatch"; exit 1; }
# Closed Mali kbase g29p1 built against this Android kernel tree (mods/kernel/mali/build-g29p1-mainline.sh);
# loaded only by aosp_hy450_tv_mali (each product blocklists the other GPU driver)
KB=<project>/mods/kernel/mali/out-g29p1-android/bifrost_kbase.ko
# vermagic alone does not catch a kbase built for another config of the same version (2026-12-06: "this_module
# section size must match"): it must be newer than the kernel it was built against
[ $KB -nt $T/arch/arm64/boot/Image ] || { echo "bifrost_kbase.ko is older than the kernel Image - rebuild kbase (build-g29p1-mainline.sh)"; exit 1; }
cp $KB $O/modules/
[ "$(modinfo -F vermagic $O/modules/bifrost_kbase.ko)" = "$(modinfo -F vermagic $O/modules/panfrost.ko)" ] || { echo "bifrost_kbase vermagic mismatch"; exit 1; }
mkdir -p $O/firmware
tar xzf $M/cache/aic8800-*.tar.gz -C $O/firmware --strip-components=5 --wildcards '*/src/SDIO/driver_fw/fw/aic8800D80/*'
ls $O/firmware/aic8800D80
ls -la $O $O/dtb; ls $O/modules | wc -l; file $O/Image
