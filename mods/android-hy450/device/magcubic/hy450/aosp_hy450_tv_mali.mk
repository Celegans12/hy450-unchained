#
# Copyright (C) 2026 hy450-unchained
#
# SPDX-License-Identifier: Apache-2.0
#
# aosp_hy450_tv with the closed Mali-G31 driver (Rockchip g15p0 userspace, Arm kbase g29p1, Arm gralloc).
# The userspace blob is not part of the public tree: re/newos/166 prepares it locally.

HY450_GPU := mali
# Zygote preload list without telephony/SMS, phone numbers, instant-app hashing, RTP and CamcorderProfile (2026-12-12,
# boot trace: GsmAlphabet alone 387 ms of the 2.5 s PreloadClasses; 1487 of 18807 classes dropped). Must win over
# base_system.mk's and atv lowram's copies (first PRODUCT_COPY_FILES entry wins; entries are ordered by where
# inherit-product is called, so this stays ABOVE the inherit line; below it, or in aosp_hy450_tv.mk, it lost - build 3): check with
# get_build_var PRODUCT_COPY_FILES | tr ' ' '\n' | grep preloaded-classes
PRODUCT_COPY_FILES += \
    device/magcubic/hy450/preload/preloaded-classes:$(TARGET_COPY_OUT_SYSTEM)/etc/preloaded-classes
$(call inherit-product, device/magcubic/hy450/aosp_hy450_tv.mk)


PRODUCT_DEVICE := hy450m
PRODUCT_NAME := aosp_hy450_tv_mali
