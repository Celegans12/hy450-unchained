#!/bin/bash
# Inspect the GPU parts of both packages (read only).
cd ~/tools/dl/yukawa
O=p-20241217/vendor/amlogic/yukawa/gpu/20241217
N=p-20251218/vendor/amlogic/yukawa/gpu/20251218
echo "#### OLD (20241217) Mali blob"; cat $O/README $O/version.mk; grep -v '^\s*$' $O/vendor.mk | head -30
head -40 $O/END_USER_LICENCE_AGREEMENT.txt | grep -v '^\s*$' | head -12
for f in $O/*/*.so; do
  echo "-- $f"; file -b $f | cut -c1-90; ls -l $f | awk '{print $5}'
  strings -a $f | grep -E '^r[0-9]+p[0-9]+|-r[0-9]+p[0-9]+|BX[0-9]|DDK|git_sha|Mali-G[0-9]+|BUILD_ID' | sort -u | head -8
  readelf -d $f | grep NEEDED | awk '{print $5}' | tr '\n' ' '; echo
done
echo "#### NEW (20251218) Mesa"; cat $N/version.mk $N/product.prop; grep -v '^\s*$' $N/vendor.mk | head -40
cat $N/mesa/a55/Android.bp | head -40
for d in a55 a73; do
  f=$N/mesa/$d/lib64/egl/libgallium_dri.so
  echo "-- $f"; file -b $f | cut -c1-90; ls -l $f | awk '{print $5}'
  strings -a $f | grep -iE 'Mesa [0-9]+\.[0-9]|mesa-[0-9]|panfrost|bifrost|Mali-G31|Mali-G52|git-[0-9a-f]{7}' | sort -u | head -12
  readelf -A $f 2>/dev/null | head -5; readelf -n $f | grep -iE 'feature|aarch64' | head
done
cat $N/mesa/a55/etc/vulkan/icd.d/vulkan_mesa.json
