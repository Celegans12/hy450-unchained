#!/bin/bash
# Save the packaged Android Mesa build + recipe into the project folder.
set -e
[ -f ~/SHA256SUMS ] && [ ! -s ~/SHA256SUMS ] && rm ~/SHA256SUMS   # empty stray from a mis-quoted command
G=~/build/h713/gpu-android; D=<project>/mods/gpu-android; mkdir -p $D
tar -C $G/pkg -cJf $D/mesa-26.3.1-panfrost-android37-arm64.tar.xz vendor
cp $G/android-aarch64.ini $D/
cd $D; sha256sum mesa-*.tar.xz > SHA256SUMS; ls -la; du -sh $G
