#
# Copyright (C) 2026 hy450-unchained
#
# SPDX-License-Identifier: Apache-2.0
#

PRODUCT_MAKEFILES := \
    $(LOCAL_DIR)/aosp_hy450_tv.mk \
    $(LOCAL_DIR)/aosp_hy450_tv_mali.mk

COMMON_LUNCH_CHOICES := \
    aosp_hy450_tv-trunk_staging-userdebug \
    aosp_hy450_tv_mali-trunk_staging-userdebug
