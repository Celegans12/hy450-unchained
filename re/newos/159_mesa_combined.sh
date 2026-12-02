#!/bin/bash
# Regenerate external/mesa3d-rpi with Panfrost added next to the Pi drivers (vc4, v3d, broadcom Vulkan),
# keeping every module name, so both aosp_rpi5_tv and aosp_hy450_tv build from one Mesa.
#  - project : our n2s copy's mesa3d_rpi.rs replaced by a combined one (derived from mesa3d_hy450.rs)
#  - source  : a copy of ~/aosp17/external/mesa3d-rpi without its generated files (+ git, libdrm wrap)
#  - output  : ~/build/h713/n2s-aosp/external/mesa3d-rpi/{Android.bp,meson_generated}
set -e
H=~/build/h713; W=/work; P=<project>/mods/android-hy450/n2s
N=$H/n2s

echo "== combined project"
sed -e 's/Mesa3DHy450/Mesa3DRpi/g' -e 's/mesa3d-hy450/mesa3d-rpi/g' -e 's/mesa3d_hy450_licenses/mesa3d_rpi_licenses/' \
    -e 's|"src/panfrost/vulkan/libvulkan_panfrost.so",|&|' $P/mesa3d_hy450.rs > $N/src/project/mesa3d_rpi.rs
python3 - $N/src/project/mesa3d_rpi.rs <<'PY'
import sys
p=sys.argv[1]; s=open(p).read()
# add the broadcom Vulkan target next to panfrost
s=s.replace('''                target!(
                    "src/panfrost/vulkan/libvulkan_panfrost.so",
                    "vulkan.panfrost"
                ),''','''                target!(
                    "src/panfrost/vulkan/libvulkan_panfrost.so",
                    "vulkan.panfrost"
                ),
                target!(
                    "src/broadcom/vulkan/libvulkan_broadcom.so",
                    "vulkan.broadcom"
                ),''')
s=s.replace('''            "libvulkan_panfrost.so",
        ] {''','''            "libvulkan_panfrost.so",
            "libvulkan_broadcom.so",
        ] {''')
s=s.replace('''        if is("libvulkan_panfrost.so") {''','''        if is("libvulkan_panfrost.so") || is("libvulkan_broadcom.so") {''')
s=s.replace('''            || path_to_string(target).contains("src/panfrost/vulkan/");''','''            || path_to_string(target).contains("src/panfrost/vulkan/")
            || path_to_string(target).contains("src/broadcom/vulkan/");''')
s=s.replace('''        if is("libEGL_mesa.so") || is("libvulkan_panfrost.so") || is("lib_mesa_u_gralloc.a") {''','''        if is("libEGL_mesa.so") || is("libvulkan_panfrost.so") || is("libvulkan_broadcom.so") || is("lib_mesa_u_gralloc.a") {''')
s=s.replace('''        if is("libmesa_util.a") {
            shared_libs.push("libz");
        }''','''        if is("libmesa_util.a") || is("libbroadcom_cle.a") {
            shared_libs.push("libz");
        }
        if is("libbroadcom_cle.a") {
            shared_libs.push("libexpat");
        }''')
open(p,'w').write(s)
PY
grep -c "broadcom" $N/src/project/mesa3d_rpi.rs
sed -e 's/-Dgallium-drivers=panfrost/-Dgallium-drivers=vc4,v3d,panfrost/' -e 's/-Dvulkan-drivers=panfrost/-Dvulkan-drivers=broadcom,panfrost/' \
    -e 's/aosp-aarch64-hy450/aosp-aarch64/' $P/gen-ninja.sh > $N/scripts/mesa3d-rpi/gen-ninja.sh
sed -i 's/\[.ccache., /[/' $N/scripts/mesa3d-rpi/aosp-aarch64.template
grep -n "drivers=" $N/scripts/mesa3d-rpi/gen-ninja.sh

echo "== source: the Pi tree's Mesa without generated files"
S=$H/n2s-aosp/external/mesa3d-rpi
rm -rf $S && mkdir -p $S
rsync -a --exclude .git --exclude Android.bp --exclude meson_generated ~/aosp17/external/mesa3d-rpi/ $S/
mkdir -p $S/subprojects/packagecache && cp $H/gpu-android/src/libdrm-2.4.134.tar.xz $S/subprojects/packagecache/
DSHA=$(sha256sum $H/gpu-android/src/libdrm-2.4.134.tar.xz | cut -c1-64)
grep -q "2.4.134" $S/subprojects/libdrm.wrap || sed -i -e "s/2\.4\.1[0-9][0-9]/2.4.134/g" -e "s/^source_hash = .*/source_hash = $DSHA/" -e '/^source_fallback_url/d' -e '/^wrapdb_version/d' $S/subprojects/libdrm.wrap
cat $S/subprojects/libdrm.wrap | head -4
(cd $S && git init -q && git add -A && git -c user.name=n2s -c user.email=n2s@localhost commit -qm "mesa3d-rpi source" && echo git ok)

echo "== generate"
podman start h713-build >/dev/null
podman exec -w $W/n2s \
  -e N2S_TMP_PATH=$W/n2s-tmp -e N2S_NDK_PATH=$W/gpu-android \
  -e MESON="python3 $W/gpu-android/meson-1.12.1/meson.py" -e MESA_HOST_TOOLS=$W/gpu-android/host-tools \
  -e CARGO_HOME=$W/.cargo \
  h713-build bash -c 'cargo run --release -- --aosp-path /work/n2s-aosp -a mesa3d-rpi' > $H/n2s-rpi-run.log 2>&1
echo "rc=$?"
tail -4 $H/n2s-rpi-run.log
wc -l $S/Android.bp
grep -c "panfrost" $S/Android.bp
grep -n '^cc_library_shared' -A1 $S/Android.bp | grep name
