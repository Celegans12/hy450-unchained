#!/bin/bash
# Download both yukawa vendor packages; verify the pinned one against AOSP's SHA-512. Untar only (the .tgz
# contains a self-extracting script: we carve its payload by hand later, never run it).
set -e
D=~/tools/dl/yukawa; cd $D
SHA=$(grep -oE 'EXPECTED_YUKAWA_VENDOR_SHA[ :?]*=[ ]*[0-9a-f]{128}' fetch-vendor-package.sh.txt vendor-package-ver.mk 2>/dev/null | grep -oE '[0-9a-f]{128}' | head -1)
echo "AOSP pinned sha512: ${SHA:-not found in fetched files}"
for v in 20241217 20251218; do
  f=extract-yukawa_devices-$v.tgz
  [ -f $f ] || curl -fsSL -o $f https://public.amlogic.binaries.baylibre.com/ci/vendor_packages/$v/$f
  ls -la $f; sha512sum $f | cut -c1-32
  mkdir -p x-$v && tar -xzf $f -C x-$v && ls -la x-$v
done
[ -n "$SHA" ] && echo "$SHA  extract-yukawa_devices-20241217.tgz" | sha512sum -c
