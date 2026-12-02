#!/bin/bash
# NEEDED/SONAME of every library in our Mesa Panfrost Android tarball (read-only, extracts to /tmp/mesachk).
rm -rf /tmp/mesachk && mkdir -p /tmp/mesachk && cd /tmp/mesachk || exit 1
tar xf <project>/mods/gpu-android/mesa-26.3.1-panfrost-android37-arm64.tar.xz
for f in $(find . -name '*.so' | sort); do
  echo "== $f $(stat -c %s "$f")"
  readelf -d "$f" | grep -E 'NEEDED|SONAME' | sed 's/.*\(Shared library\|Library soname\): /   /'
done
cat vendor/etc/vulkan/icd.d/vulkan_mesa.json
