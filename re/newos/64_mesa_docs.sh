#!/bin/bash
cd ~/build/h713/gpu-android/mesa-26.3.1
sed -n '1,170p' docs/android.rst
echo "=== options"
grep -nE -A3 "'(android|platform-sdk)[a-z-]*'" meson.options | head -60
grep -n "meson_version" meson.build | head -2
