#!/bin/bash
T=$(ls -d ~/build/h713/mainline/build/linux-6.18.38-fcb6*/ | head -1)
f=$(grep -rl "DRM_SUN50I_H713_AFBD\|h713-afbd" $T/drivers/gpu/drm/tiny/Makefile >/dev/null; ls $T/drivers/gpu/drm/tiny/*afbd*.c)
echo "$f"; grep -nE "\.name|DRIVER_NAME|\.desc|drm_driver |DRIVER_(MODESET|GEM|ATOMIC)|dumb_create|prime|formats\[\]|DRM_FORMAT_" $f | head -30
S=~/build/h713/n2s-aosp/external/mesa3d-hy450
grep -n "sun4i-drm" -B2 -A2 $S/src/gallium/targets/dri/meson.build $S/src/gallium/drivers/*/meson.build $S/meson.build 2>/dev/null | head -20
grep -rn "sun4i_drm" $S/src/gallium --include=*.h --include=*.c | head -5
