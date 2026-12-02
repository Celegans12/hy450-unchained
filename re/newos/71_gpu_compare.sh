#!/bin/bash
# Stock blob vs Mesa 26.3.1 Panfrost on G31: extensions, API levels, OpenCL, Vulkan.
B=~/ota-work/tree/new/vendor/lib/egl/libGLES_mali.so; M=~/build/h713/gpu-android/mesa-26.3.1
O=<project>/re/newos/gpu-compare; mkdir -p $O
strings -a -n 6 $B | grep -oE '\bGL_(OES|EXT|KHR|ARM|ANDROID|IMG|NV|OVR|AMD)_[A-Za-z0-9_]+' | sort -u > $O/stock_gl.txt
strings -a -n 6 $B | grep -oE '\bEGL_(KHR|EXT|ANDROID|ARM|IMG|NV|MESA)_[A-Za-z0-9_]+' | sort -u > $O/stock_egl.txt
echo "stock GL tokens $(wc -l < $O/stock_gl.txt), EGL tokens $(wc -l < $O/stock_egl.txt)"
echo "stock OpenCL symbols: $(strings -a $B | grep -cE '^cl[A-Z][a-zA-Z]+$')  ($(strings -a $B | grep -E '^clGetPlatformIDs$|OpenCL [0-9]\.[0-9]' | head -3 | tr '\n' ' '))"
echo "stock Vulkan symbols: $(strings -a $B | grep -cE '^vk[A-Z][a-zA-Z]+$')"
echo "== Mesa features.txt: lines that name panfrost for GLES/GL/Vulkan versions"
grep -nE '^(GL|GLES|Vulkan|OpenCL) [0-9.]+ ---' $M/docs/features.txt | head -30
for v in 'GLES3.0' 'GLES3.1' 'GLES3.2' 'GL 3.1' 'GL 3.3' 'GL 4.'; do :; done
awk '/^(GL|GLES|Vulkan) [0-9.]+ ---/{h=$0} /panfrost|panvk/{ if (h!=last){print "## " h; last=h}; print }' $M/docs/features.txt | cut -c1-160 | head -80
echo "== panvk API version per arch"
grep -rnE 'VK_MAKE_API_VERSION|api_version|PAN_ARCH *[<>=]' $M/src/panfrost/vulkan/panvk_vX_physical_device.c $M/src/panfrost/vulkan/panvk_physical_device.c 2>/dev/null | grep -iE 'api|VERSION' | head -15
grep -rnE 'PANVK_DEBUG|is_conformant|conformant|PAN_ARCH (<|>|==) ?[67]' $M/src/panfrost/vulkan/panvk_physical_device.c 2>/dev/null | head -15
echo "== panfrost GLES version for Bifrost"
grep -rnE 'PIPE_CAP_GLSL_FEATURE_LEVEL|glsl_feature_level|max_es|ES_VERSION|essl_feature_level' $M/src/gallium/drivers/panfrost/pan_screen.c | head -10
echo "== AFBC / AFRC / transaction elimination in panfrost"
grep -rlE 'afbc' $M/src/gallium/drivers/panfrost | wc -l; grep -nE 'has_afbc|PAN_MOD|AFBC.*arch|arch.*afbc' $M/src/panfrost/lib/pan_afbc.h 2>/dev/null | head -5
