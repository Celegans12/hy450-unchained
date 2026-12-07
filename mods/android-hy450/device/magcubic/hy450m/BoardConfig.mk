#
# Copyright (C) 2026 hy450-unchained
#
# SPDX-License-Identifier: Apache-2.0
#
# Board for aosp_hy450_tv_mali: the same HY450 board as device/magcubic/hy450 (its own device name only so the
# two products build into separate out/ directories), with the closed Mali kernel driver instead of Panfrost.

include device/magcubic/hy450/BoardConfig.mk

# governor_simpleondemand before bifrost_kbase: kbase asks devfreq for "simple_ondemand" at probe; loaded after it, the
# GPU ran without DVFS ("Unable to find governor for the device", 2026-12-06)
BOARD_VENDOR_KERNEL_MODULES_LOAD := sun50i-h713-afbd governor_simpleondemand bifrost_kbase aic8800_bsp aic8800_fdrv
BOARD_VENDOR_KERNEL_MODULES_BLOCKLIST_FILE := $(DEVICE_PATH)/modules.blocklist.mali
# Panfrost is not shipped at all here: the blocklist does not stop ueventd's modalias loading (2026-12-06, first Mali
# boot: panfrost bound the GPU at 15 s with "blocklist panfrost" in modules.blocklist). Without panfrost.ko the
# GPU node's modalias can only find bifrost_kbase.
BOARD_VENDOR_KERNEL_MODULES := $(filter-out %/panfrost.ko,$(BOARD_VENDOR_KERNEL_MODULES))
