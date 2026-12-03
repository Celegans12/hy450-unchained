#!/bin/bash
# Put Arm's reference gralloc (BX304EG31-SW-99005-r54p3-02eac0, Mali-G31, Apache-2.0, md5 489345491213945d...)
# into the AOSP 17 tree as vendor/arm/wsialloc and configure it for aosp_hy450_tv_mali.
#
#  - Arm's configure knows Android 13-16; run it for 16 (AIDL allocator V2 + stable-C mapper 5, VINTF on,
#    no drm_hwcomposer glue: drm_hwcomposer reads buffers through the standard mapper metadata).
#  - One addition (ours): the module "mapper.arm" is rebuilt from Arm's stable-C mapper *plus* Arm's HIDL
#    mapper 4.0 source in the same library. libui uses mapper 5 (AIMapper_loadIMapper); the closed Mali blob
#    uses IMapper 4.0 through libhy450_mapper4 (HIDL_FETCH_IMapper from this same library). One library =
#    one RegisteredHandlePool, so buffers imported through mapper 5 are known to the mapper 4 calls.
#    Arm's own module is kept under the name mapper.arm.upstream (not installed).
# Source tarball unpacked in ~/build/h713/gralloc/arm-r54p3-g31/src (from the user's Arm download).
set -e
S=~/build/h713/gralloc/arm-r54p3-g31/src/driver/product/wsialloc
A=~/aosp17/vendor/arm/wsialloc
pgrep -f "soong_ui|out/soong" >/dev/null && { echo "an AOSP build is running - not touching the tree"; exit 1; }
[ -d $S/android ] || { echo "missing $S"; exit 1; }
mkdir -p $A; rsync -a --delete $S/ $A/
cd $A/android
env -u ANDROID_BUILD_TOP bash ./configure ANDROID_16=y DRM_HWC=n VINTF=y
env -u ANDROID_BUILD_TOP bash ../libformat/configure

# Arm's 4.x defaults (arm_gralloc_api_4x_defaults) and the HIDL mapper module, same substitutions as configure
SUB="s/@USE_PRIVATE_FORMATS@/1/g;s/@ARM_GRAPHICS_PACKAGE_VERSION@/5/g"
sed "$SUB" src/4.x/Android.bp.disabled > src/4.x/Android.bp
sed "$SUB" src/4.x/mapper/Android.bp.disabled > src/4.x/mapper/Android.bp
cat >> src/4.x/mapper/Android.bp <<'EOB'

// hy450: the HIDL mapper source, compiled into mapper.arm (see src/stablec/mapper/Android.bp)
filegroup {
    name: "arm_gralloc_mapper4_srcs",
    srcs: ["mapper.cpp"],
}
EOB

M=src/stablec/mapper/Android.bp
grep -q 'name: "mapper.arm",' $M || { echo "unexpected $M"; exit 1; }
sed -i 's/name: "mapper.arm",/name: "mapper.arm.upstream",/' $M
cat >> $M <<'EOB'

// hy450: mapper 5 (stable-C) and mapper 4.0 (HIDL, in-process only, no service) in one library, so the closed
// Mali blob (IMapper 4.0 via libhy450_mapper4) and libui (mapper 5) share one table of imported buffers.
cc_library_shared {
    name: "mapper.arm",
    defaults: [
        "arm_gralloc_defaults",
        "libgralloc_mapper_deps",
        "arm_gralloc_stablec_defaults",
    ],
    vintf_fragments: ["mapper.arm.xml"],
    static_libs: [
        "libgralloc_mapper_common",
        "libgralloc_mapper_hidl",
        // the HIDL mapper code asks the capability tables (ip_support_feature), as in arm_gralloc_api_4x_defaults
        "libgralloc_capabilities",
        "libgralloc_xml_configuration",
        "libxml2",
    ],
    shared_libs: [
        "android.hardware.graphics.mapper@4.0",
        "libhidlbase",
        "libdrm",
    ],
    header_libs: [
        "libbase_headers",
        "libimapper_stablec",
        "libimapper_providerutils",
        "libnativebase_headers",
    ],
    srcs: [
        "mapper.cpp",
        ":arm_gralloc_mapper4_srcs",
    ],
}
EOB
find $A -name Android.bp | sed "s#$A/##" | sort
grep -rh 'name: "[^"]*"' $A --include=Android.bp | sed 's/.*name: //' | sort | tr '\n' ' '; echo
