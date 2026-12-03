#
# Copyright (C) 2026 hy450-unchained
#
# SPDX-License-Identifier: Apache-2.0
#
# aosp_hy450_tv with the closed Mali-G31 driver (Rockchip g15p0 userspace, Arm kbase g29p1, Arm gralloc).
# The userspace blob is not part of the public tree: re/newos/166 prepares it locally.

HY450_GPU := mali
$(call inherit-product, device/magcubic/hy450/aosp_hy450_tv.mk)

PRODUCT_DEVICE := hy450m
PRODUCT_NAME := aosp_hy450_tv_mali
