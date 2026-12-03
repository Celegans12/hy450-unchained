#
# Copyright (C) 2021-2023 KonstaKANG (rpi5 device.mk, the template)
# Copyright (C) 2026 hy450-unchained
#
# SPDX-License-Identifier: Apache-2.0
#
# What we keep from the Raspberry Pi 5 template, and what we drop for a 2 GB projector:
#   kept   : generic HALs (ALSA audio, HCI Bluetooth, nl80211 Wi-Fi, health, suspend, USB host), FFmpeg codec2,
#            Mesa EGL (regenerated with Panfrost), minigbm gbm_mesa allocator, drm_hwcomposer
#   dropped: camera (none), CEC / HDMI output (a projector has an HDMI *input*), ethernet (none),
#            touchscreen, DSI backlight, emergency info, virtualization (pKVM VMs on 2 GB: no),
#            the Broadcom Vulkan driver

DEVICE_PATH := device/magcubic/hy450
RPI_PATH := device/brcm/rpi5
KERNEL_PATH := device/magcubic/hy450-kernel

# 64-bit only (single ABI as the Android 17 CDD wants below 2 GB; one zygote)
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit_only.mk)
# Heap: the 2 GB phone preset, with a lower growth limit below (TV apps, 1.3 GB free on stock)
$(call inherit-product, frameworks/native/build/phone-xhdpi-2048-dalvik-heap.mk)

# APEX
$(call inherit-product, $(SRC_TARGET_DIR)/product/updatable_apex.mk)
OVERRIDE_PRODUCT_COMPRESSED_APEX := false

# API level
PRODUCT_SHIPPING_API_LEVEL := 37

# Audio (the template's ALSA HAL; card and device names are set in vendor.prop after the first boot)
PRODUCT_PACKAGES += \
    com.android.hardware.audio.rpi

PRODUCT_COPY_FILES += \
    $(RPI_PATH)/audio/audio_effects_config.xml:$(TARGET_COPY_OUT_VENDOR)/etc/audio_effects_config.xml \
    $(RPI_PATH)/audio/audio_policy_configuration.xml:$(TARGET_COPY_OUT_VENDOR)/etc/audio_policy_configuration.xml \
    $(RPI_PATH)/audio/usb_audio_policy_configuration.xml:$(TARGET_COPY_OUT_VENDOR)/etc/usb_audio_policy_configuration.xml \
    frameworks/av/services/audiopolicy/config/audio_policy_volumes.xml:$(TARGET_COPY_OUT_VENDOR)/etc/audio_policy_volumes.xml \
    frameworks/av/services/audiopolicy/config/bluetooth_audio_policy_configuration_7_0.xml:$(TARGET_COPY_OUT_VENDOR)/etc/bluetooth_audio_policy_configuration_7_0.xml \
    frameworks/av/services/audiopolicy/config/default_volume_tables.xml:$(TARGET_COPY_OUT_VENDOR)/etc/default_volume_tables.xml \
    frameworks/av/services/audiopolicy/config/r_submix_audio_policy_configuration.xml:$(TARGET_COPY_OUT_VENDOR)/etc/r_submix_audio_policy_configuration.xml

# Bluetooth
PRODUCT_PACKAGES += \
    com.android.hardware.bluetooth.rpi

PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.bluetooth.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.bluetooth.xml \
    frameworks/native/data/etc/android.hardware.bluetooth_le.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.bluetooth_le.xml

# Camera: none
PRODUCT_SUPPORTS_CAMERA := false

# DRM
PRODUCT_PACKAGES += \
    com.android.hardware.drm.clearkey

# FFmpeg (software codecs until the H713 video engine is wired up through cedrus / V4L2)
PRODUCT_PACKAGES += \
    com.android.hardware.media.c2.ffmpeg

PRODUCT_COPY_FILES += \
    $(RPI_PATH)/media/media_codecs_ffmpeg_c2.xml:$(TARGET_COPY_OUT_VENDOR)/etc/media_codecs_ffmpeg_c2.xml

# Gatekeeper / Keymint (non-secure: no TEE we can use)
PRODUCT_PACKAGES += \
    com.android.hardware.gatekeeper.nonsecure \
    com.android.hardware.keymint.rust_nonsecure

PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.keystore.app_attest_key.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.keystore.app_attest_key.xml

# Graphics. Two products share this file: aosp_hy450_tv (HY450_GPU unset = panfrost) and aosp_hy450_tv_mali
# (HY450_GPU := mali). Both use drm_hwcomposer on the AFBD display; only the GPU driver and gralloc differ.
PRODUCT_PACKAGES += \
    com.android.hardware.graphics.composer.drm_hwcomposer

ifeq ($(HY450_GPU),mali)
# Closed Mali-G31: Rockchip g15p0 libGLES_mali (vendor/magcubic/hy450-mali, local only) on Arm kbase g29p1,
# Arm gralloc (stable-C mapper 5 + AIDL allocator), our mapper 4.0 adapter for the blob.
PRODUCT_PACKAGES += \
    libGLES_mali \
    vulkan.mali.symlink \
    libOpenCL.mali.symlink \
    libhy450_mapper4 \
    libhy450_mali_v4deps \
    mapper.arm \
    android.hardware.graphics.allocator-service

PRODUCT_SOONG_NAMESPACES += vendor/magcubic/hy450-mali

PRODUCT_VENDOR_PROPERTIES += \
    ro.hardware.egl=mali \
    ro.hardware.vulkan=mali \
    ro.hardware.hwcomposer=drm \
    debug.hwui.renderer=skiagl
else
# Mesa Panfrost (external/mesa3d-rpi regenerated with Panfrost, mods/android-hy450/n2s),
# GBM allocator on the AFBD display (kmsro pairs it with Panfrost).
PRODUCT_PACKAGES += \
    com.android.hardware.egl.mesa \
    com.android.hardware.graphics.allocator.minigbm_gbm_mesa

PRODUCT_VENDOR_PROPERTIES += \
    ro.hardware.egl=mesa \
    ro.hardware.hwcomposer=drm \
    debug.hwui.renderer=skiagl
endif

# Health (no battery)
PRODUCT_PACKAGES += \
    com.android.hardware.health.rpi

# Kernel
PRODUCT_COPY_FILES += \
    $(KERNEL_PATH)/Image:$(PRODUCT_OUT)/kernel

# Media
PRODUCT_COPY_FILES += \
    $(RPI_PATH)/media/media_codecs.xml:$(TARGET_COPY_OUT_VENDOR)/etc/media_codecs.xml \
    frameworks/av/media/libstagefright/data/media_codecs_google_c2_audio.xml:$(TARGET_COPY_OUT_VENDOR)/etc/media_codecs_google_c2_audio.xml \
    frameworks/av/media/libstagefright/data/media_codecs_google_c2_tv.xml:$(TARGET_COPY_OUT_VENDOR)/etc/media_codecs_google_c2_tv.xml \
    frameworks/av/media/libstagefright/data/media_codecs_google_c2_video.xml:$(TARGET_COPY_OUT_VENDOR)/etc/media_codecs_google_c2_video.xml

# Memory: zram (lz4, half of RAM), lmkd tuned by PSI, smaller heaps for TV apps
PRODUCT_VENDOR_PROPERTIES += \
    dalvik.vm.heapgrowthlimit=128m \
    dalvik.vm.heapsize=256m \
    ro.lmk.use_psi=true \
    ro.lmk.use_minfree_levels=false \
    ro.lmk.kill_heaviest_task=true \
    ro.lmk.psi_partial_stall_ms=70 \
    ro.lmk.psi_complete_stall_ms=700 \
    ro.lmk.thrashing_limit=30 \
    ro.lmk.swap_free_low_percentage=10 \
    ro.zram.mark_idle_delay_mins=60 \
    ro.zram.first_wb_delay_mins=1440 \
    ro.zram.periodic_wb_delay_hours=24

# Power
PRODUCT_PACKAGES += \
    com.android.hardware.power

# Ramdisk / init
PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/ramdisk/fstab.hy450:$(TARGET_COPY_OUT_RAMDISK)/fstab.hy450 \
    $(DEVICE_PATH)/ramdisk/fstab.hy450:$(TARGET_COPY_OUT_VENDOR)/etc/fstab.hy450 \
    $(DEVICE_PATH)/ramdisk/init.hy450.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/hw/init.hy450.rc \
    $(DEVICE_PATH)/ramdisk/ueventd.hy450.rc:$(TARGET_COPY_OUT_VENDOR)/etc/ueventd.rc

# AIC8800D80 Wi-Fi/BT firmware (SDIO, the "_h_" files the 2026 driver needs), staged by re/newos/160 from the
# pinned radxa-pkg/aic8800 tarball
PRODUCT_COPY_FILES += $(foreach f,$(notdir $(wildcard $(KERNEL_PATH)/firmware/aic8800D80/*)),     $(KERNEL_PATH)/firmware/aic8800D80/$(f):$(TARGET_COPY_OUT_VENDOR)/etc/firmware/aic8800D80/$(f))

# Seccomp
PRODUCT_COPY_FILES += \
    $(RPI_PATH)/seccomp_policy/mediacodec.policy:$(TARGET_COPY_OUT_VENDOR)/etc/seccomp_policy/mediacodec.policy \
    $(RPI_PATH)/seccomp_policy/mediaswcodec.policy:$(TARGET_COPY_OUT_VENDOR)/etc/seccomp_policy/mediaswcodec.policy

# Soong: our namespace, plus the template's for its generic HALs and overlays
# Bluetooth attach for the AIC8800 (no hciattach on Android)
PRODUCT_PACKAGES += hy450_btattach

PRODUCT_SOONG_NAMESPACES += $(DEVICE_PATH) $(RPI_PATH)

# Storage
$(call inherit-product, $(SRC_TARGET_DIR)/product/emulated_storage.mk)

# Suspend
PRODUCT_PACKAGES += \
    com.android.hardware.suspend_blocker.rpi

# Thermal
PRODUCT_PACKAGES += \
    com.android.hardware.thermal

# USB (host only: the two USB-A ports)
PRODUCT_PACKAGES += \
    com.android.hardware.usb

PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.usb.host.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.usb.host.xml

# Wifi
PRODUCT_PACKAGES += \
    com.android.hardware.wifi \
    com.android.hardware.wifi.hostapd.rpi \
    com.android.hardware.wifi.supplicant.rpi \
    libwpa_client \
    wificond

PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.wifi.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.wifi.xml \
    frameworks/native/data/etc/android.hardware.wifi.direct.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.wifi.direct.xml
