#
# Copyright (C) 2021-2023 KonstaKANG (aosp_rpi5_tv.mk, the template)
# Copyright (C) 2026 hy450-unchained
#
# SPDX-License-Identifier: Apache-2.0
#
# Android TV 17 for the Magcubic HY450 projector (Allwinner H713, 2 GB).
# Differences from aosp_rpi5_tv: low-RAM ATV defaults, no camera / CEC / ethernet / virtualization.

DEVICE_PATH := device/magcubic/hy450

# No camera: atv_system.mk adds cameraserver + CameraExtensionsProxy unless this is false. It must be set here,
# in the product file's own body: the build imports inherited files sorted by path, so atv_system.mk
# (device/google/...) is read before device.mk (device/magcubic/...) and never saw device.mk's value
# (2026-12-11: cameraserver ran on build 2e although device.mk said false). false also sets
# config.disable_cameraservice=true, so the camera API does not look for the service.
PRODUCT_SUPPORTS_CAMERA := false

$(call inherit-product, $(DEVICE_PATH)/device.mk)

PRODUCT_AAPT_PREF_CONFIG := xhdpi
PRODUCT_CHARACTERISTICS := tv

$(call inherit-product, device/google/atv/products/atv_base.mk)
# 2 GB, about 1.3 GB free after boot on stock: ro.config.low_ram, Go system defaults, speed-profile system_server
$(call inherit-product, device/google/atv/products/atv_lowram_defaults.mk)
$(call enforce-product-packages-exist,com.android.ranging vendor_tracing_descriptors)

# Android TV
PRODUCT_PACKAGES += \
    DocumentsUI \
    LeanbackIME \
    TvSettingsTwoPanel

# Google apps (decided 2026-12-06: Play Store + YouTube): only in local builds that have the generated, unpublished
# vendor/gapps-atv (re/newos/185_gapps_atv.sh from a MindTheGapps ATV zip). Then Google's TV launcher and setup
# wizard take the place of the AOSP sample launcher and TvProvision.
ifneq ($(wildcard vendor/gapps-atv/gapps.mk),)
$(call inherit-product, vendor/gapps-atv/gapps.mk)
else
PRODUCT_PACKAGES += \
    TvProvision \
    TvSampleLeanbackLauncher
endif

# Bluetooth: class of device = audio/video, display + loudspeaker
PRODUCT_VENDOR_PROPERTIES += \
    bluetooth.device.class_of_device=34,4,36

# Boot animation: one still frame, the androidtv wordmark (last frame of the ATV animation, user 2026-12-11),
# drawn centred at 1 fps; U-Boot shows the same picture (bootanimation/bootlogo.bmp, installed by 220).
# The ATV animation (360 PNG frames at 60 fps) cost bootanimation + SurfaceFlinger 11.5 s of CPU in
# the first 34 s of boot (perfetto boot trace 2026-12-11, performance.md "Closing the gaps to stock").
PRODUCT_COPY_FILES += \
    device/magcubic/hy450/bootanimation/bootanimation.zip:$(TARGET_COPY_OUT_SYSTEM)/media/bootanimation.zip

# Zygote preload list without telephony/SMS, phone numbers, instant-app hashing, RTP and CamcorderProfile (2026-12-12,
# boot trace: GsmAlphabet alone 387 ms of the 2.5 s PreloadClasses; 1487 of 18807 classes dropped). Must win over
# base_system.mk's copy of the same file (first PRODUCT_COPY_FILES entry wins): check with
# get_build_var PRODUCT_COPY_FILES | tr ' ' '\n' | grep preloaded-classes
PRODUCT_COPY_FILES += \
    device/magcubic/hy450/preload/preloaded-classes:$(TARGET_COPY_OUT_SYSTEM)/etc/preloaded-classes

# Keylayout (generic ATV layout; the IR remote arrives as a kernel rc keymap)
PRODUCT_PACKAGES += \
    atv_generic_keylayout_rpi

$(call soong_config_set_bool,rpi_keylayout,use_atv_generic_keylayout_rpi,true)

# Overlays (the template's; they only hold generic ATV/Wi-Fi/Bluetooth settings)
PRODUCT_PACKAGES += \
    AndroidTvRpiOverlay \
    BluetoothRpiOverlay \
    SettingsProviderTvRpiOverlay \
    WifiRpiOverlay

# Device identifier. This must come after all inclusions.
PRODUCT_DEVICE := hy450
PRODUCT_NAME := aosp_hy450_tv
PRODUCT_BRAND := Magcubic
PRODUCT_MODEL := HY450
PRODUCT_MANUFACTURER := Magcubic
