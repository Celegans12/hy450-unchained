#
# Copyright (C) 2021-2022 KonstaKANG (rpi5 BoardConfig.mk, the template)
# Copyright (C) 2026 hy450-unchained
#
# SPDX-License-Identifier: Apache-2.0
#

DEVICE_PATH := device/magcubic/hy450
KERNEL_PATH := device/magcubic/hy450-kernel

# Architecture: 4x Cortex-A53, 64-bit only userspace (single ABI, one zygote)
TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-a
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_ABI2 :=
TARGET_CPU_VARIANT := cortex-a53
# 32-bit as a secondary ABI only for native vendor code: the stock Widevine L3 service is 32-bit only (decided
# 2026-12-06). Apps and zygote stay 64-bit only (core_64_bit_only.mk in device.mk); the kernel has CONFIG_COMPAT.
TARGET_2ND_ARCH := arm
TARGET_2ND_ARCH_VARIANT := armv8-a
TARGET_2ND_CPU_ABI := armeabi-v7a
TARGET_2ND_CPU_ABI2 := armeabi
TARGET_2ND_CPU_VARIANT := cortex-a53
# the stock Widevine binaries and their Android 11 libraries are installed as files (vendor/magcubic/hy450-widevine)
BUILD_BROKEN_ELF_PREBUILT_PRODUCT_COPY_FILES := true
# No TARGET_BOOTS_16K: the Cortex-A53 has no 16 KB translation granule, and 4 KB pages waste less of 2 GB.

# Bluetooth (AIC8800D80, HCI over the vendor driver)
BOARD_HAVE_BLUETOOTH := true

# Bootloader: our mainline U-Boot (mods/mainline-hy450), loaded over FEL for the first boots
TARGET_NO_BOOTLOADER := true

# Display: 1920x1080 panel
TARGET_SCREEN_DENSITY := 240

# Kernel: mainline 6.18 with the Android fragment (re/newos/149_android_kcfg.sh), standard boot image v2
# with the HY450 DTB inside, which U-Boot's bootm/abootimg understands.
BOARD_KERNEL_BASE := 0x40000000
BOARD_KERNEL_PAGESIZE := 4096
BOARD_BOOT_HEADER_VERSION := 2
BOARD_MKBOOTIMG_ARGS += --header_version $(BOARD_BOOT_HEADER_VERSION)
BOARD_INCLUDE_DTB_IN_BOOTIMG := true
BOARD_PREBUILT_DTBIMAGE_DIR := $(KERNEL_PATH)/dtb
BOARD_KERNEL_CMDLINE := console=ttyS0,115200 earlycon androidboot.hardware=hy450 androidboot.verifiedbootstate=orange
BOARD_KERNEL_CMDLINE += androidboot.selinux=permissive
# The display chain (MIPS, TCON/LVDS clocks, TVFE/TVCAP power domains) is started by U-Boot (h713_disp init)
# and is not fully described to Linux: without these, clk_disable_unused / the genpd cleanup switch it off at
# boot and the panel shows stripes, then goes dark (first Android FEL boot, 2026-12-05). Same as the H713
# project's own cmdline; cma=256M for the afbd framebuffers.
BOARD_KERNEL_CMDLINE += clk_ignore_unused pd_ignore_unused cma=256M
# kernel firmware loads (no user-helper fallback): the ARISC image, the EDID and the audio DSP patch from /vendor/firmware
BOARD_KERNEL_CMDLINE += firmware_class.path=/vendor/firmware
# CPU idle ON (2026-12-07): the DT cpu-sleep-0 state hung the kernel while BL31 closed the core for good on
# CPU_SUSPEND (H616 code); TF-A 0033 (mods/mainline-hy450/patches-tfa) powers it down on WFI as the vendor BL31 does,
# and all four cores come back (verified core by core). Escape hatches: cpuidle.off=1, or
# dt_idle_states.start_off=1 (kernel 0916: states start disabled, enable per CPU in sysfs).
# Needs a BL31 with 0033 (the FEL U-Boot from 171, or the chain image rebuilt after 2026-12-07 23:14).
# First boots run Android from a USB stick (GPT names hy450_system etc.); the eMMC is never touched.
BOARD_KERNEL_CMDLINE += androidboot.boot_devices=soc/4101000.usb,soc/4101400.usb,soc/4200000.usb,soc/4200400.usb,soc/4300000.usb,soc/4300400.usb
BOARD_VENDOR_KERNEL_MODULES := $(wildcard $(KERNEL_PATH)/modules/*.ko)
BOARD_VENDOR_KERNEL_MODULES_LOAD := sun50i-h713-afbd panfrost aic8800_bsp aic8800_fdrv
# Panfrost and the closed Mali kbase both match "arm,mali-bifrost", and ueventd loads drivers by modalias:
# each product blocks the other one (hy450m/BoardConfig.mk swaps both lines for the Mali product).
BOARD_VENDOR_KERNEL_MODULES_BLOCKLIST_FILE := $(DEVICE_PATH)/modules.blocklist.panfrost
# aic8800 reads its firmware from a fixed path (no request_firmware): point it at the vendor copy
BOARD_VENDOR_KERNEL_MODULES_OPTIONS_FILE := $(DEVICE_PATH)/modules.options

# Manifest
DEVICE_FRAMEWORK_COMPATIBILITY_MATRIX_FILE := $(DEVICE_PATH)/framework_compatibility_matrix.xml
DEVICE_MANIFEST_FILE := $(DEVICE_PATH)/manifest.xml
# Widevine L3 (stock HIDL drm 1.3 service, re/newos/186_widevine_l3.sh, local only): VINTF fragments may not go
# through PRODUCT_COPY_FILES (build/make/core/Makefile refuses them), so its manifest joins the device manifest here.
ifneq ($(wildcard vendor/magcubic/hy450-widevine/files/manifest_android.hardware.drm@1.3-service.widevine.xml),)
DEVICE_MANIFEST_FILE += vendor/magcubic/hy450-widevine/files/manifest_android.hardware.drm@1.3-service.widevine.xml
DEVICE_MANIFEST_FILE += $(DEVICE_PATH)/vintf/hidl-memory-ashmem.xml
endif
PRODUCT_MANIFEST_FILES := device/brcm/rpi5/product_manifest.xml

# Partition sizes (images for the USB stick; sized for a trimmed TV build)
BOARD_FLASH_BLOCK_SIZE := 4096
BOARD_USES_METADATA_PARTITION := true
BOARD_BOOTIMAGE_PARTITION_SIZE := 67108864 # 64M
BOARD_METADATAIMAGE_PARTITION_SIZE := 16777216 # 16M
BOARD_SYSTEMIMAGE_PARTITION_SIZE := 3221225472 # 3072M (Google apps + 32-bit secondary ABI libraries)
BOARD_USERDATAIMAGE_PARTITION_SIZE := 134217728 # 128M (grown on the stick)
BOARD_VENDORIMAGE_PARTITION_SIZE := 402653184 # 384M
BOARD_VENDORIMAGE_FILE_SYSTEM_TYPE := ext4
TARGET_USERIMAGES_SPARSE_EXT_DISABLED := true
TARGET_USERIMAGES_USE_EXT4 := true

# Platform
TARGET_BOARD_PLATFORM := sun50iw12p1
TARGET_BOOTLOADER_BOARD_NAME := hy450

# Properties
TARGET_VENDOR_PROP += $(DEVICE_PATH)/vendor.prop

# Recovery
TARGET_NO_RECOVERY := true

# SELinux (permissive until the device-specific policy exists)
BOARD_SEPOLICY_DIRS += device/brcm/rpi5/sepolicy
BOARD_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy
# picture modes service (build 2, picture/sepolicy): the vendor composer reads the settings; the apps write them as
# a system_ext property (an app may not set a vendor property: system/sepolicy private/property.te:496)
BOARD_SEPOLICY_DIRS += $(DEVICE_PATH)/picture/sepolicy
SYSTEM_EXT_PUBLIC_SEPOLICY_DIRS += $(DEVICE_PATH)/picture/sepolicy/system_ext/public
SYSTEM_EXT_PRIVATE_SEPOLICY_DIRS += $(DEVICE_PATH)/picture/sepolicy/system_ext/private

# Treble
TARGET_COPY_OUT_VENDOR := vendor

# Wifi (AIC8800D80 over SDIO, nl80211)
# Must be one of the HAL's known names; the AIC8800 works through plain nl80211, so the template's value stays.
BOARD_WLAN_DEVICE := bcmdhd
BOARD_HOSTAPD_DRIVER := NL80211
BOARD_HOSTAPD_PRIVATE_LIB := lib_driver_cmd_bcmdhd
BOARD_WPA_SUPPLICANT_DRIVER := NL80211
BOARD_WPA_SUPPLICANT_PRIVATE_LIB := lib_driver_cmd_bcmdhd
WPA_SUPPLICANT_VERSION := VER_0_8_X

# HWUI: GL (skiagl) until vulkan_panfrost is checked; core sysprop_config.mk turns this into ro.hwui.use_vulkan
TARGET_USES_VULKAN := false
# file modes (the HDCP 2.2 key file root-only)
TARGET_FS_CONFIG_GEN := $(DEVICE_PATH)/config.fs
