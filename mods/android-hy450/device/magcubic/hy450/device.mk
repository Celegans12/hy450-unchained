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
    $(DEVICE_PATH)/media/media_codecs_ffmpeg_c2.xml:$(TARGET_COPY_OUT_VENDOR)/etc/media_codecs_ffmpeg_c2.xml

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

# Arm gralloc reads per-IP capability files from /vendor/etc/gralloc; without the GPU one the allocator aborts
# and SurfaceFlinger crash-loops (2026-12-06). All IPs listed, AFBC off (the AFBD display scans out linear only).
PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/mali/gralloc/hy450-gralloc-capabilities.xml:$(TARGET_COPY_OUT_VENDOR)/etc/gralloc/hy450.xml

# Arm gralloc: the display (AFBD) scans out only contiguous memory and only linear buffers. SurfaceFlinger's
# client target carries COMPOSER_CLIENT_TARGET (= GRALLOC_USAGE_HW_FB), which this switch sends to the CMA heap
# (renamed to our kernel's default_cma_region by patch 0006); and no AFBC for it.
$(call soong_config_set_bool,arm_gralloc,gralloc_use_contiguous_display_memory,true)
$(call soong_config_set_bool,arm_gralloc,gralloc_hwc_fb_disable_afbc,true)

PRODUCT_VENDOR_PROPERTIES += \
    ro.hardware.egl=mali \
    ro.hardware.vulkan=mali \
    ro.hardware.hwcomposer=drm \
    debug.hwui.renderer=skiagl \
    ro.opengles.version=196610
# ro.opengles.version is the GLES level the Play Store filters on (reqGlEsVersion): unset it read 0.0 and YouTube
# was "not compatible with this device" (2026-12-06). The g15p0 library reports OpenGL ES 3.2.
else
# Mesa Panfrost (external/mesa3d-rpi regenerated with Panfrost, mods/android-hy450/n2s),
# GBM allocator on the AFBD display (kmsro pairs it with Panfrost).
PRODUCT_PACKAGES += \
    com.android.hardware.egl.mesa \
    com.android.hardware.graphics.allocator.minigbm_gbm_mesa

PRODUCT_VENDOR_PROPERTIES += \
    ro.hardware.egl=mesa \
    ro.hardware.hwcomposer=drm \
    debug.hwui.renderer=skiagl \
    ro.opengles.version=196609
# (Play Store filter, see the Mali branch; Mesa Panfrost exposes OpenGL ES 3.1 on the G31)
endif

# Display + shared memory on a mainline kernel (first Android boot logs, 2026-12-06):
# - SurfaceFlinger's client target stays RGBA_8888 (DRM ABGR8888): its GL RenderEngine (Skia Ganesh) cannot
#   draw into BGRA buffers (abort "Failed to create a valid texture ... format:5"). The AFBD primary plane
#   takes ABGR/XBGR8888 through its byte-order word (kernel patch 0901), so no composition-format override.
# - Mainline has no /dev/ashmem (removed in 5.18) and no "memfd_class" SELinux policy capability (an Android
#   common kernel patch), so libcutils fell back to /dev/ashmem and system_server died ("Failed to create
#   ashmem"). sys.use_memfd forces memfd. It is a system property (use_memfd_prop, not settable by
#   vendor_init), so it goes into the system partition's build.prop.
# - AFBD scans out only physically contiguous (CMA) memory; GPU/app buffers from Panfrost are scattered, so
#   putting a layer straight on the plane failed to import ("could not create drm fb -22", every frame of the
#   boot animation). drm_hwcomposer's "client" backend (what it uses for pl111/kirin/mediatek) lets
#   SurfaceFlinger compose everything on the GPU into its one framebuffer, the only buffer that goes to AFBD.
# - Power-off: the simple-KMS CRTC check refuses drm_hwcomposer's DPMS-style off (ACTIVE=0, mode and connector
#   kept, planes off: "primary plane missing", -22), so every power-off is a full teardown (patch 0002).
PRODUCT_VENDOR_PROPERTIES += \
    ro.vendor.hwc.use_overlay_planes=0 \
    vendor.hwc.drm.teardown_on_power_off=1
ifeq ($(HY450_GPU),mali)
# Mali (2026-12-07, measured): Arm gralloc puts composer buffers in CMA (patch 0010, cma=256M), so drm_hwcomposer's
# normal backend shows app layers on the AFBD plane directly (DEVICE composition, no GPU pass per frame: 15.9 ->
# 14.0 % janky). Four buffers per window instead of three: apps stop waiting for the display to release one
# (dequeueBuffer p50 4.4 -> 0.2 ms, input -> frame p50 36 -> 20 ms). Panfrost keeps the client backend.
PRODUCT_VENDOR_PROPERTIES += \
    ro.surface_flinger.min_acquired_buffers=2
# V8 (2026-12-07): decoded video goes on AFBD's video plane under the UI (patch 0032, kernel 0915 for the colour);
# YouTube: video + UI both DEVICE, SurfaceFlinger 19 -> 12 %. setprop vendor.hwc.use_overlay_planes 0 turns it off live.
PRODUCT_VENDOR_PROPERTIES += \
    vendor.hwc.use_overlay_planes=1
else
PRODUCT_VENDOR_PROPERTIES += \
    vendor.hwc.backend_override=client
endif
PRODUCT_SYSTEM_PROPERTIES += \
    sys.use_memfd=true

# Standby, speaker and first-boot defaults (init.hy450.rc): tinymix sets the speaker level at boot,
# hy450_defaults.sh sets the 5-minute standby once. The lamp + fan switch is the kernel's board-mgr "light".
PRODUCT_PACKAGES += \
    tinymix \
    HY450Hdmi \
    HY450FrameworkOverlay \
    HY450Focus \
    HY450Keystone \
    HY450Picture \
    android.hardware.tv.input-service.hy450
# Build 2 (2026-12-07, parallel sessions): keystone (keystone/, patches 0020/0021, wiki/keystone.md; auto keystone
# off until the board's accelerometer axes are measured) and picture modes (picture/, patch 0030,
# wiki/picture-quality.md).
PRODUCT_SYSTEM_PROPERTIES += \
    persist.display.keystone_auto=0
PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/wifi/hy450_defaults.sh:$(TARGET_COPY_OUT_VENDOR)/etc/hy450_defaults.sh

# Hardware video decoding: the Cedrus VPU (MPEG-2, H.264, HEVC, VP8, VP9 up to 4096x2304, measured) through
# FFmpeg's V4L2 request-API hwaccels (LibreELEC's series, patch 0003) in the ffmpeg Codec2 service (patch 0004).
PRODUCT_VENDOR_PROPERTIES += \
    persist.vendor.ffmpeg_codec2.v4l2.request=true

# Widevine L3 (decided 2026-12-06): this unit's stock 32-bit service with its Android 11 libraries, only in local
# builds that have the generated, unpublished vendor/magcubic/hy450-widevine (re/newos/186_widevine_l3.sh). Needs
# the 32-bit secondary ABI (BoardConfig) for LLNDK and the HIDL drm 1.3 entry in our compatibility matrix.
ifneq ($(wildcard vendor/magcubic/hy450-widevine/widevine.mk),)
$(call inherit-product, vendor/magcubic/hy450-widevine/widevine.mk)
# a HIDL service registers with hwservicemanager, which Android 17 leaves out unless HIDL is enabled (2026-12-06:
# without it the service never started - "Cannot list manifest ... without hwservicemanager")
PRODUCT_HIDL_ENABLED := true
PRODUCT_PACKAGES += hwservicemanager
# the service maps the app's decrypt buffers through android.hidl.memory@1.0::IMapper/ashmem (passthrough); without
# the vendor library and its manifest entry (vintf/hidl-memory-ashmem.xml) every decrypt failed with
# ERROR_DRM_CANNOT_HANDLE (2026-12-06, verified live: YouTube then plays Widevine VP9)
PRODUCT_PACKAGES += android.hidl.memory@1.0-impl.vendor
endif

# HDMI-in + audio DSP firmware from this unit's own stock dump (decided 2026-12-06): the vendor ARISC image (EDID/HPD
# for the HDMI receiver, modules.options firmware=vendor), the EDID and the MSP patch, staged locally and unpublished
# by re/newos/187_vendorfw.sh; the kernel finds them via firmware_class.path=/vendor/firmware (BoardConfig).
ifneq ($(wildcard vendor/magcubic/hy450-vendorfw/vendorfw.mk),)
$(call inherit-product, vendor/magcubic/hy450-vendorfw/vendorfw.mk)
endif

# Audio: the RPi AIDL HAL defaults to the Pi's HDMI card through alsa-lib ("default:CARD=vc4hdmi0"); that card does
# not exist here, so every output stream failed to start (snd_pcm_open EPERM, no presentation position) - no Android
# sound at all, and YouTube froze on its first frame waiting for the audio clock (2026-12-06). "dac" = tinyalsa on
# the first card that is not a Pi HDMI/headphone card = card 0, the H713 codec (speaker).
PRODUCT_VENDOR_PROPERTIES += \
    persist.vendor.audio.device=dac
# The speaker thumps when the output powers up and when AudioFlinger puts it in standby 3 s after the last sound
# (user, 2026-12-07). Keep the output open: standby only after ~24 days (AudioFlinger reads this as int32 ms).
# To verify on the device (thump gone at app start/close); costs the mixer writing silence while idle.
PRODUCT_VENDOR_PROPERTIES += \
    ro.audio.flinger_standbytime_ms=2147483647
# Audio mixer defaults, route and sound modes (build 2, audio/README.md, wiki/audio.md, patches 0050-0052): the
# script sets the speaker level from the property (it replaces the tinymix lines that were in init.hy450.rc).
# persist.vendor.audio.device stays "dac" until the bridge route (audio test B) is verified on the device.
PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/audio/hy450_audio_mixer.sh:$(TARGET_COPY_OUT_VENDOR)/bin/hy450_audio_mixer.sh \
    $(DEVICE_PATH)/audio/init.hy450.audio.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/init.hy450.audio.rc
PRODUCT_VENDOR_PROPERTIES += \
    persist.vendor.audio.hy450.route=codec \
    persist.vendor.audio.hy450.speaker_level=4 \
    persist.vendor.audio.hy450.sound_mode=standard

# Time zone of the owner (no telephony or location here to detect it)
PRODUCT_SYSTEM_PROPERTIES += \
    persist.sys.timezone=Europe/Amsterdam

# Apps fully compiled at build time: with the low-RAM ATV defaults they were only "verify" (interpreted/JIT),
# and the menus missed frames on the CPU side (2026-12-06: compiling Settings/SystemUI/launcher by hand cut
# janky frames 12.8 -> 10.8 % and Settings' start 1115 -> ~940 ms). 2 GB plus zram has room for it.
PRODUCT_DEX_PREOPT_DEFAULT_COMPILER_FILTER := speed

# ADB over Wi-Fi for debugging without the USB socket (it carries the system stick): adbd listens on 5555,
# and the developer PC's public adb key is trusted from the start (userdebug only; the key lives in a local,
# unpublished directory, see re/newos/161).
PRODUCT_SYSTEM_PROPERTIES += \
    persist.adb.tcp.port=5555
HY450_LOCAL_ADB_KEYS := device/magcubic/hy450-local/adb_keys
ifneq ($(wildcard $(HY450_LOCAL_ADB_KEYS)),)
PRODUCT_ADB_KEYS := $(HY450_LOCAL_ADB_KEYS)
endif
# ... and the Wi-Fi network to join at boot (wifi/hy450_wifi.sh), only from the same local directory
HY450_LOCAL_WIFI := device/magcubic/hy450-local/wifi.conf
ifneq ($(wildcard $(HY450_LOCAL_WIFI)),)
PRODUCT_COPY_FILES += \
    $(HY450_LOCAL_WIFI):$(TARGET_COPY_OUT_VENDOR)/etc/hy450-wifi.conf \
    $(DEVICE_PATH)/wifi/hy450_wifi.sh:$(TARGET_COPY_OUT_VENDOR)/etc/hy450_wifi.sh
endif

# IR remote: Linux keys from the kernel keymap rc-h713-fd02 -> Android keys (OK = KEY_OK is not in Generic.kl)
PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/keylayout/sunxi-ir.kl:$(TARGET_COPY_OUT_VENDOR)/usr/keylayout/sunxi-ir.kl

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
    $(DEVICE_PATH)/media/media_codecs_google_c2_video.xml:$(TARGET_COPY_OUT_VENDOR)/etc/media_codecs_google_c2_video.xml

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

# Power: our IPower service with real boosts (power/, 2026-12-07) instead of the example APEX (which did nothing);
# the power-stats example service stays, installed on its own.
PRODUCT_PACKAGES += \
    android.hardware.power-service.hy450 \
    android.hardware.power.stats-service.example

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

# Boot logger on the stick's hy450_boot (bootlog/, 2026-12-07): logcat + dmesg + hang stacks, no /data needed.
# Debug builds only: its service runs in the su domain.
ifneq ($(filter userdebug eng,$(TARGET_BUILD_VARIANT)),)
PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/bootlog/hy450-bootlog.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/hy450-bootlog.rc \
    $(DEVICE_PATH)/bootlog/hy450_bootlog.sh:$(TARGET_COPY_OUT_VENDOR)/bin/hy450_bootlog.sh
endif

# Boot prefetch (2026-12-12, init.hy450.rc): record once, replay the boot's reads early on every later boot
PRODUCT_VENDOR_PROPERTIES += \
    ro.prefetch_boot.enabled=true

# Projection mode (wiki/projection.md, 2026-12-12): vendor init applies persist.sys.hy450.projection to the afbd
# sysfs (kernel 0930) at boot and on change. Missing from build 3's first pass.
PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/keystone/init/init.hy450.projection.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/init.hy450.projection.rc
