#!/bin/bash
# Verify the Android Mesa build: setup summary, linkage, API level, A53-safety, G31 support; then package it
# with the names Android's loaders expect.
G=~/build/h713/gpu-android; L=$G/out/vendor/lib64
sed -n '/^Message: Configuration summary/,/^Build targets/p' $G/build.log | grep -vE '^\s*$' | head -70
grep -E "panfrost|panvk|Bifrost|arch" $G/mesa-26.3.1/build-android/meson-logs/meson-log.txt | grep -iE "pan.*arch|panvk_per_arch|PAN_ARCH" | sort -u | head
echo "== files"
for f in $L/libgallium_dri.so $L/libvulkan_panfrost.so $L/libEGL.so $L/libGLESv2.so $L/libGLESv1_CM.so $L/libgbm_mesa.so $L/gbm/dri_gbm.so $L/libdrm.so; do
  printf '%-22s %9s  ' $(basename $f) $(stat -c %s $f); readelf -d $f | awk '/NEEDED/{gsub(/[\[\]]/,"",$5);printf "%s ",$5} /SONAME/{gsub(/[\[\]]/,"",$5);printf "(soname %s) ",$5}'; echo
done
readelf -n $L/libgallium_dri.so | grep -A3 Android | head -4
strings -a $L/libgallium_dri.so | grep -E 'Mesa 26|Mali-G31|Mali-G52' | sort -u | head
echo "== GPU ids known to panfrost (G31 = 0x7093)"
grep -nE '0x7093|G31' $G/mesa-26.3.1/src/panfrost/model/pan_model.c | head
echo "== panvk archs built"; ls $G/mesa-26.3.1/build-android/src/panfrost/vulkan | grep -oE 'v[0-9]+' | sort -uV | tr '\n' ' '; echo
cat $G/out/vendor/share/vulkan/icd.d/*.json
echo "== ARMv8.1+ instructions (outside the __aarch64_* outline helpers)"
podman start h713-build >/dev/null
for f in libgallium_dri libvulkan_panfrost; do
  podman exec h713-build bash -c "llvm-objdump -d --no-show-raw-insn /work/gpu-android/out/vendor/lib64/$f.so | awk '/^[0-9a-f]+ <.*>:/{fn=\$2} /\t(cas|casa|casal|casl|ldadd|ldadda|ldaddal|ldaddl|ldset|ldsetal|ldclr|ldclral|swp|swpal|stadd|sdot|udot|sqrdmlah|ldapr)[a-z]*\t/{print fn}' | sort | uniq -c | grep -v __aarch64_ | head; echo $f: done"
done
podman kill h713-build >/dev/null 2>&1
echo "== package (names Android loads)"
P=$G/pkg/vendor; rm -rf $G/pkg; mkdir -p $P/lib64/egl $P/lib64/hw $P/lib64/gbm $P/etc/vulkan/icd.d
cp $L/libEGL.so $P/lib64/egl/libEGL_mesa.so; cp $L/libGLESv2.so $P/lib64/egl/libGLESv2_mesa.so; cp $L/libGLESv1_CM.so $P/lib64/egl/libGLESv1_CM_mesa.so
cp $L/libgallium_dri.so $L/libgbm_mesa.so $L/libdrm.so $L/libexpat.so $P/lib64/ 2>/dev/null; cp $L/gbm/dri_gbm.so $P/lib64/gbm/
cp $L/libvulkan_panfrost.so $P/lib64/hw/vulkan.mesa.so
printf '{\n  "file_format_version": "1.0.1",\n  "ICD": { "library_path": "/vendor/lib64/hw/vulkan.mesa.so", "api_version": "%s" }\n}\n' $(grep -oE '"api_version": *"[^"]+"' $G/out/vendor/share/vulkan/icd.d/*.json | cut -d'"' -f4) > $P/etc/vulkan/icd.d/vulkan_mesa.json
(cd $G/pkg && find . -type f | sort && du -sh vendor)
