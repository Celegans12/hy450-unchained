#!/bin/bash
# List the BayLibre vendor package directory and what AOSP yukawa pins (read-only HTTP).
curl -fsSL https://public.amlogic.binaries.baylibre.com/ci/vendor_packages/ | grep -oE 'href="[^"]+"' | sed 's/href=//' | tail -30
echo "== AOSP yukawa main: vendor package references"
curl -fsSL 'https://android.googlesource.com/device/amlogic/yukawa/+/refs/heads/main/yukawa.mk?format=TEXT' | base64 -d | grep -iE "vendor_package|baylibre|mali|egl" | head
curl -fsSL 'https://android.googlesource.com/device/amlogic/yukawa/+/refs/heads/main/device.mk?format=TEXT' | base64 -d | grep -iE "vendor|baylibre|mali|egl|gralloc" | head -20
