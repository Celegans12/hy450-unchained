#
# Copyright (C) 2026 hy450-unchained
#
# SPDX-License-Identifier: Apache-2.0
#
# Board for aosp_hy450_tv_mali: the same HY450 board as device/magcubic/hy450 (its own device name only so the
# two products build into separate out/ directories), with the closed Mali kernel driver instead of Panfrost.

include device/magcubic/hy450/BoardConfig.mk

BOARD_VENDOR_KERNEL_MODULES_LOAD := sun50i-h713-afbd bifrost_kbase aic8800_bsp aic8800_fdrv
BOARD_VENDOR_KERNEL_MODULES_BLOCKLIST_FILE := $(DEVICE_PATH)/modules.blocklist.mali
