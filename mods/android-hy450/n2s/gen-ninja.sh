#!/usr/bin/env bash
# Copyright 2025 ninja-to-soong authors
# Copyright 2025 KonstaKANG
# Copyright 2026 hy450-unchained
# SPDX-License-Identifier: Apache-2.0
#
# Meson setup of Mesa for the HY450 (Panfrost + PanVK + GBM), called by ninja-to-soong with
# <src> <build> <ndk>. Needs host mesa_clc / panfrost precomp on PATH (MESA_HOST_TOOLS) and a
# Meson >= 1.4 (MESON, default: meson).

set -xe

[ $# -eq 3 ]
SRC_PATH="$1"
BUILD_PATH="$2"
NDK_PATH="$3"

SCRIPT_DIR="$(dirname "$(realpath "${BASH_SOURCE[0]}")")"
MESON_LOCAL_PATH="${HOME}/.local/share/meson/cross"
AOSP_AARCH64="aosp-aarch64-hy450"
ANDROID_PLATFORM="37"
MESON="${MESON:-meson}"
[ -n "${MESA_HOST_TOOLS}" ] && export PATH="${MESA_HOST_TOOLS}/bin:${PATH}"
mkdir -p "${MESON_LOCAL_PATH}"
ANDROID_PLATFORM="${ANDROID_PLATFORM}" NDK_PATH="${NDK_PATH}" \
envsubst < "${SCRIPT_DIR}/aosp-aarch64.template" > "${MESON_LOCAL_PATH}/${AOSP_AARCH64}"

${MESON} setup \
    --cross-file "${AOSP_AARCH64}" \
    --libdir lib64 \
    --sysconfdir=/system/vendor/etc \
    -Dbuildtype=release \
    -Dplatforms=android \
    -Dplatform-sdk-version=${ANDROID_PLATFORM} \
    -Dandroid-stub=true \
    -Dallow-fallback-for=libdrm \
    -Degl-lib-suffix=_mesa \
    -Dgles-lib-suffix=_mesa \
    -Dgallium-drivers=panfrost \
    -Dvulkan-drivers=panfrost \
    -Dgbm=enabled \
    -Dgbm-backends-path=/apex/com.android.hardware.graphics.allocator.minigbm_gbm_mesa/lib64 \
    -Degl=enabled \
    -Dllvm=disabled \
    -Dmesa-clc=system \
    -Dprecomp-compiler=system \
    -Dcpp_rtti=false \
    -Dlmsensors=disabled \
    -Dandroid-libbacktrace=disabled \
    -Dxmlconfig=disabled \
    -Dzstd=disabled \
    -Dvideo-codecs= \
    -Dbuild-tests=false \
    -Dvalgrind=disabled \
    -Dlibunwind=disabled \
    -Dstrip=true \
    --reconfigure \
    --wipe \
    "${BUILD_PATH}" \
    "${SRC_PATH}"
