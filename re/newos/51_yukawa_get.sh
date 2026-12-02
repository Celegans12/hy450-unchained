#!/bin/bash
# Fetch the newest yukawa vendor package (and AOSP's pinned version + fetch script for reference) into an
# isolated folder. Nothing is executed.
set -e
D=~/tools/dl/yukawa; mkdir -p $D && cd $D
G='https://android.googlesource.com/device/amlogic/yukawa/+/refs/heads/main'
curl -fsSL "$G/vendor-package-ver.mk?format=TEXT" | base64 -d > vendor-package-ver.mk
curl -fsSL "$G/fetch-vendor-package.sh?format=TEXT" | base64 -d > fetch-vendor-package.sh.txt
cat vendor-package-ver.mk | grep -v "^#"
grep -E "http|wget|curl|tar|sha|md5" fetch-vendor-package.sh.txt | head
echo "== 20251218 directory"
curl -fsSL https://public.amlogic.binaries.baylibre.com/ci/vendor_packages/20251218/ | grep -oE 'href="[^"#?]+"' | sed 's/href=//'
