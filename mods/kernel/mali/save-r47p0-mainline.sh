#!/bin/bash
# Copy the built r47p0 mainline module + log into the project and checksum it.
set -e
[ -f ~/SHA256SUMS ] && [ ! -s ~/SHA256SUMS ] && rm ~/SHA256SUMS   # empty stray from a mis-quoted command
O=<project>/mods/kernel/mali/out-r47p0-mainline; mkdir -p $O
cp ~/build/h713/kbase-r47p0/work/drivers/gpu/arm/midgard/mali_kbase.ko $O/
cp ~/build/h713/kbase-r47p0/build.log $O/build.log
cd $O; sha256sum mali_kbase.ko > SHA256SUMS; ls -la; cat SHA256SUMS
