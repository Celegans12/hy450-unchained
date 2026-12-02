#!/bin/bash
# What the stock Mali r20p0 blob offers (read-only, from the extracted vendor tree of the current firmware).
V=~/ota-work/tree/new/vendor; B=$V/lib/egl/libGLES_mali.so
ls -la $V/lib/egl/ $V/lib64/egl/ 2>/dev/null
echo "== vulkan / opencl / renderscript files"
find $V ~/ota-work/tree/new/system 2>/dev/null -maxdepth 4 \( -iname '*vulkan*' -o -iname '*opencl*' -o -iname 'libRSDriver*' -o -iname '*mali*' \) | grep -v '\.rc$' | head -20
echo "== props"
grep -hE 'opengles|vulkan|egl|gralloc|hwcomposer|hwui|renderer' $V/build.prop $V/default.prop ~/ota-work/tree/new/system/build.prop 2>/dev/null | sort -u
echo "== feature xmls"
ls $V/etc/permissions 2>/dev/null | grep -iE 'vulkan|opengl|gles' ; grep -h 'feature name' $V/etc/permissions/*vulkan* 2>/dev/null
echo "== blob: file, size, API versions"
file -b $B | cut -c1-80; stat -c %s $B
strings -a $B | grep -E '^OpenGL ES [0-9]|OpenGL ES-CM|^v1\.r[0-9]+p[0-9]|EGL_VERSION|^1\.[0-9] Android|OpenCL [0-9]' | sort -u | head
echo "== GLES extensions in blob (GL_*)"
strings -a $B | grep -oE '^GL_(OES|EXT|KHR|ARM|ANDROID|IMG|NV|OVR)_[A-Za-z0-9_]+$' | sort -u > /tmp/stock_gl.txt; wc -l < /tmp/stock_gl.txt
strings -a $B | grep -oE '^EGL_(KHR|EXT|ANDROID|ARM|IMG)_[A-Za-z0-9_]+$' | sort -u > /tmp/stock_egl.txt; wc -l < /tmp/stock_egl.txt
cp /tmp/stock_gl.txt /tmp/stock_egl.txt <project>/re/newos/
strings -a $B | grep -ciE 'afbc'; strings -a $B | grep -iE 'astc|etc2' | head -3
