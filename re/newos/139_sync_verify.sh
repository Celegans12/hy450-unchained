#!/bin/bash
# Verify the finished ~/aosp17 sync: log result, sizes, key projects present, repo status summary.
cd ~/aosp17
grep -E '^== ' sync.log | tail -4
grep -iE 'error|fatal|failed' sync.log | grep -v '^== ' | tail -5
du -sh ~/aosp17 .repo 2>/dev/null
for p in build/make build/soong device/brcm/rpi5 device/brcm/rpi5-kernel external/mesa3d external/drm_hwcomposer external/minigbm frameworks/base prebuilts/clang/host/linux-x86 vendor/brcm; do
  [ -d "$p" ] && echo "ok   $p" || echo "MISS $p"
done
ls device/brcm/rpi5 | head -20
grep -rlE 'aosp_rpi5_tv' device/brcm/rpi5/*.mk device/brcm/rpi5/AndroidProducts.mk 2>/dev/null | head -3
df -h ~ | tail -1
