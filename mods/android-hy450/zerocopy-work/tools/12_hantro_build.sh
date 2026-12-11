#!/bin/bash
# AV1 zero-copy kernel fix: build hantro-vpu.ko out of tree for the running kernel (build 2b tree) with 0912
# (already live on the device) + the new 0914. Works on a copy of drivers/media/platform/verisilicon in
# ~/build/h713/zc-hantro; no kernel tree is modified. Writes the patch to mods/mainline-hy450/patches-av1.
set -eu
W=<project>/mods/android-hy450/zerocopy-work
PA=<project>/mods/mainline-hy450/patches-av1
B=$HOME/build/h713/mainline/build
# the tree whose compile.h has the running kernel's build time
K=""
for t in "$B"/linux-6.18.38-*/; do
  if grep -q 'Mon Dec  7 12:48:00 UTC 2026' "$t/include/generated/utsversion.h" 2>/dev/null; then K=${t%/}; fi
done
[ -n "$K" ] || { echo "running kernel tree not found"; exit 1; }
echo "kernel tree: $K"
D=$HOME/build/h713/zc-hantro
rm -rf "$D"; mkdir -p "$D/a" "$D/b"
V=drivers/media/platform/verisilicon
cp "$K/$V"/*.[ch] "$K/$V"/Makefile "$K/$V"/Kconfig "$D/a/"
cd "$D/a"
patch -p5 --quiet < "$PA/0912-media-verisilicon-no-kernel-mapping-attr-with-cache-hints.patch"
cp -r "$D/a/." "$D/b/"

# --- 0914: the H713 AV1 core keeps its motion vectors in its own per-slot buffers ---
python3 - "$D/b" <<'EOF'
import sys, re
d = sys.argv[1]
def edit(f, old, new, count=1):
    s = open(f'{d}/{f}').read()
    assert s.count(old) == count, (f, old[:60], s.count(old))
    open(f'{d}/{f}', 'w').write(s.replace(old, new))
edit('hantro.h', '\tunsigned int late_postproc : 1;\n',
     '\tunsigned int late_postproc : 1;\n'
     '\t/*\n'
     '\t * HY450: the AV1 core keeps its motion vectors in buffers of its own\n'
     '\t * (H713: per reference slot), not behind the picture in the capture\n'
     '\t * buffer, so CAPTURE needs no room for them.\n'
     '\t */\n'
     '\tunsigned int av1_mv_internal : 1;\n')
edit('hantro_v4l2.c',
     '\t\telse if (ctx->vpu_src_fmt->fourcc == V4L2_PIX_FMT_AV1_FRAME &&\n\t\t\t !hantro_needs_postproc(ctx, fmt))\n',
     '\t\telse if (ctx->vpu_src_fmt->fourcc == V4L2_PIX_FMT_AV1_FRAME &&\n\t\t\t !hantro_needs_postproc(ctx, fmt) &&\n\t\t\t !ctx->dev->variant->av1_mv_internal)\n')
edit('sunxi_h713_av1_hw.c', '\t.codec = HANTRO_AV1_DECODER,\n',
     '\t.codec = HANTRO_AV1_DECODER,\n\t.av1_mv_internal = 1,\n')
EOF

cd "$D"
{
  cat <<'EOF'
From: HY450 owner's local build
Subject: media: verisilicon: no motion-vector space in H713 AV1 capture buffers

hantro sizes every AV1 capture buffer as picture + hantro_av1_mv_size(), because the VPU981 writes the
motion vectors behind the picture. The H713 AV1 core keeps reconstruction, header and motion vectors in
per-slot buffers of its own (sunxi_h713_av1_hw.c, slot[][SLOT_MV]) and writes only the NV12 display picture
into the capture buffer, so the extra 392192 bytes at 1080p were never used - and they kept a plain NV12
buffer from another device (gralloc, for zero-copy decode, ffmpeg patches 0044/0045) from being imported.
New variant flag av1_mv_internal, set for the H713 AV1 variant: CAPTURE sizeimage = the picture alone.
---
EOF
  diff -u a b | sed -e 's#^--- a/\([^\t]*\).*#--- a/drivers/media/platform/verisilicon/\1#' \
                    -e 's#^+++ b/\([^\t]*\).*#+++ b/drivers/media/platform/verisilicon/\1#' | grep -v '^diff -u'
} > "$PA/0914-media-verisilicon-h713-av1-capture-without-mv-space.patch" || true
echo "patch: $(grep -c '^+++' "$PA/0914-media-verisilicon-h713-av1-capture-without-mv-space.patch") files"

# build the module in the container against the running kernel's tree (paths inside: /work = ~/build/h713)
podman start h713-build > /dev/null
KC=/work/${K#$HOME/build/h713/}
podman exec h713-build bash -c "make -s -C $KC ARCH=arm64 LLVM=1 M=/work/zc-hantro/b modules 2>&1 | tail -n 20"
ls -la "$D/b/hantro-vpu.ko"
modinfo "$D/b/hantro-vpu.ko" | grep -E 'vermagic|srcversion'
cp "$D/b/hantro-vpu.ko" "$W/out/hantro-vpu-0914.ko"
sha256sum "$W/out/hantro-vpu-0914.ko"
