#!/bin/bash
cd ~
for d in ota-work/tree ota-work/new ota-work/ota-v3 ota-work/apctv fwdl/mf_hy450 fwdl/repos tools/ghproj; do
  echo "== $d"; ls -la $d 2>/dev/null | awk 'NR>1{print $5, $6, $7, $9}' | head -12
  du -s --block-size=1M $d/* 2>/dev/null | sort -rn | head -6 | awk '{printf "   %6.2f GB %s\n", $1/1024, $2}'
done
echo "== final OTA v3 package(s)"; find ota-work/ota-v3 -maxdepth 2 -name '*.zip' -printf '%s %p\n' 2>/dev/null | head
ls <project>/ota/old | head; ls <project>/ota | head
