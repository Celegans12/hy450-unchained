#!/bin/bash
# Register kernel patch 0914 in the kernel series after 0912 (rule: patches/kernel/ AND series), after a
# dry run against build 2c's tree (adf48783: has 0911 + 0912).
set -eu
P=<project>/mods/mainline-hy450/patches-av1/0914-media-verisilicon-h713-av1-capture-without-mv-space.patch
S=$HOME/build/h713/mainline/patches/kernel
K=$(ls -d "$HOME"/build/h713/mainline/build/linux-6.18.38-adf48783*)
( cd "$K" && patch -p1 --dry-run < "$P" )
cp "$P" "$S/"
if ! grep -q '^0914-' "$S/series"; then
  sed -i '/^0912-media-verisilicon-no-kernel-mapping-attr-with-cache-hints.patch$/a 0914-media-verisilicon-h713-av1-capture-without-mv-space.patch' "$S/series"
fi
grep -n '091' "$S/series"
