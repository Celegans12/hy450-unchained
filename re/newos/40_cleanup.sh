#!/bin/bash
# Approved cleanup 2026-12-02: other-model firmware downloads (A) and superseded OTA builds (B). Exact paths only.
cd ~ || exit 1
A="fwdl/hy450max_mf fwdl/hy350max_20260113 fwdl/hy300pro_h713_apctv fwdl/h713_20250922_gd fwdl/hy350max_h713_apctv
   fwdl/mf_l018 fwdl/mf_hy310 fwdl/mf_hy300pro_h713 fwdl/hy350_h713_mf fwdl/mf_hy320 fwdl/h713_20250922"
B="ota-work/ota-v0 ota-work/ota-v1 ota-work/ota-v1b ota-work/ota-v1c ota-work/ota-v2
   ota-work/v1-applied ota-work/v1b-applied ota-work/v1c-applied ota-work/v2-applied"
df -h / | tail -1
for d in $A $B; do
  if [ -d "$HOME/$d" ]; then chmod -R u+w "$HOME/$d" 2>/dev/null; rm -rf "$HOME/$d" && echo "deleted $d" || echo "FAILED $d"; else echo "absent $d"; fi
done
df -h / | tail -1
ls ~/fwdl ~/ota-work | tr '\n' ' '
