#!/bin/bash
# Stage the Android-configured HY450 kernel for device/magcubic/hy450-kernel: Image (uncompressed), DTB,
# all modules of that build. Prints a check of the key Android options first.
set -e
M=~/build/h713/mainline/build
T=$(ls -d $M/linux-6.18.38-02ff3de5*/ | head -1)
for o in ANDROID_BINDER_IPC ANDROID_BINDERFS SECURITY_SELINUX BPF_SYSCALL PSI MEMCG CPUSETS FUSE_FS DM_VERITY \
         DMABUF_HEAPS_SYSTEM ZRAM_BACKEND_LZ4 LRU_GEN CFI SHADOW_CALL_STACK RANDOMIZE_BASE COMPAT ARM64_4K_PAGES DRM_PANFROST DRM_SUN50I_H713_AFBD; do
  printf "%-22s %s\n" $o "$(grep -E "^(# )?CONFIG_${o}[= ]" $T/.config | head -1)"; done
O=~/build/h713/hy450-kernel; rm -rf $O; mkdir -p $O/dtb $O/modules
gunzip -c $M/out/Image-android.gz > $O/Image
cp $M/out/sun50i-h713-hy450.dtb $O/dtb/
# hdmirx waits for the HDCP key from secure storage (the Debian image blocks it from udev too); ce-test is a test module
find $M/modroot.02ff3de5 -name '*.ko' ! -name 'sun50i-h713-hdmirx.ko' ! -name 'h713-ce-test.ko' -exec cp {} $O/modules/ \;
cp $T/.config $O/config-6.18.38-android
# AIC8800 Wi-Fi/BT (build.sh aic8800 against this same kernel tree) + the SDIO D80 firmware from the pinned tarball
for m in aic8800_bsp aic8800_fdrv aic8800_btlpm; do cp $M/out/modules/$m.ko $O/modules/; done
[ "$(modinfo -F vermagic $O/modules/aic8800_fdrv.ko)" = "$(modinfo -F vermagic $O/modules/panfrost.ko)" ] || { echo "aic8800 vermagic mismatch"; exit 1; }
# Closed Mali kbase g29p1 built against this Android kernel tree (mods/kernel/mali/build-g29p1-mainline.sh);
# loaded only by aosp_hy450_tv_mali (each product blocklists the other GPU driver)
cp <project>/mods/kernel/mali/out-g29p1-android/bifrost_kbase.ko $O/modules/
[ "$(modinfo -F vermagic $O/modules/bifrost_kbase.ko)" = "$(modinfo -F vermagic $O/modules/panfrost.ko)" ] || { echo "bifrost_kbase vermagic mismatch"; exit 1; }
mkdir -p $O/firmware
tar xzf $M/cache/aic8800-*.tar.gz -C $O/firmware --strip-components=5 --wildcards '*/src/SDIO/driver_fw/fw/aic8800D80/*'
ls $O/firmware/aic8800D80
ls -la $O $O/dtb; ls $O/modules | wc -l; file $O/Image
