#!/bin/bash
# Builds and runs the LUT arithmetic test on the host (WSL, g++). Writes only to a temp dir.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/inc/hy450" "$tmp/inc/drm"
cp "$here/../hwc/Hy450Picture.h" "$tmp/inc/hy450/"
# the one struct the module needs from the kernel's uapi drm_mode.h
cat > "$tmp/inc/drm/drm_mode.h" <<'EOF'
#pragma once
#include <stdint.h>
struct drm_color_lut { uint16_t red, green, blue, reserved; };
EOF
g++ -std=c++17 -Wall -Wextra -Werror -DHY450_PQ_HOST_TEST -I"$tmp/inc" \
    "$here/../hwc/Hy450Picture.cpp" "$here/hy450_picture_host_test.cpp" -o "$tmp/t"
"$tmp/t"

# the settings app's model (plain Java, no Android)
mkdir -p "$tmp/j"
javac -d "$tmp/j" "$here/../app/src/org/hy450/picture/PictureModel.java" "$here/PictureModelTest.java"
java -cp "$tmp/j" PictureModelTest
