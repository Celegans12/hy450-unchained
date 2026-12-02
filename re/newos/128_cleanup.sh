#!/bin/bash
# Delete the user-approved "safe" list (2026-12-02). Each path is checked to exist before removal.
cd ~
before=$(df --output=used -B1M ~ | tail -1)
for p in build/h713/gpu-android fwdl/mf_hy450 ota-work/v3-applied ota-work/jadx ota-work/wvrepack \
         fwdl/h618-t95/T95-H616-a12-u6-user.img.xz ota-work/ota-v3/payload.bin ota-work/vapps ota-work/casting ota-work/julyx; do
  if [ -e "$p" ]; then s=$(du -s --block-size=1M "$p" | cut -f1); rm -rf -- "$p" && echo "deleted $p (${s} MB)"; else echo "missing $p (skipped)"; fi
done
# what must still be there
for k in fwdl/h618-t95/tree/vendor/lib64/egl/libGLES_mali.so ota-work/ota-v3/update.zip ota-work/tree/new ota-work/apctv/boot_july_magisk31.img; do
  [ -e "$k" ] && echo "kept   $k" || echo "WARNING missing $k"
done
after=$(df --output=used -B1M ~ | tail -1); echo "freed inside WSL: $(( (before-after)/1024 )) GB; used now $(( after/1024 )) GB"
