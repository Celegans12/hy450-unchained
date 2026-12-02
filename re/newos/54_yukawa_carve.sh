#!/bin/bash
# Carve the tar.gz payload (line 24 on) out of each self-extractor and unpack it; list the GPU parts.
set -e
cd ~/tools/dl/yukawa
for v in 20241217 20251218; do
  mkdir -p p-$v
  tail -n +24 x-$v/extract-yukawa_devices-$v.sh | tar -xz -C p-$v
  echo "== $v"; (cd p-$v && find . -type f | grep -iE 'gpu|mali|gralloc|hwcomposer|egl|gles|vulkan|\.mk$' | head -60)
  du -sh p-$v
done
