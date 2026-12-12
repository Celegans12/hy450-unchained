# P18 (2026-12-12): drop installs nobody uses on this projector. Only modules of class EXECUTABLES, SHARED_LIBRARIES
# or ETC carry LOCAL_OVERRIDES_MODULES into Make's product module filter (build/make/core/base_rules.mk, main.mk
# module-overrides); a soong phony's `overrides` and a Make phony's LOCAL_OVERRIDES_PACKAGES both had no effect
# (builds 3b/3c, 2026-12-12). So: a small ETC file (the list itself, /vendor/etc/hy450_removed_packages.txt).
#   com.android.hardware.biometrics.fingerprint.virtual  base_product.mk: virtual fingerprint HAL APEX
#   com.android.apex.cts.shim.v1_prebuilt                updatable_apex.mk: CTS test shim APEX
#   TvFeedbackConsent                                     atv_system_ext.mk: feedback consent (GoogleFeedback is out)
# ClearKey DRM stays (EME ClearKey in WebView / players).
LOCAL_PATH := $(call my-dir)
include $(CLEAR_VARS)
LOCAL_MODULE := hy450_removed_packages
LOCAL_MODULE_CLASS := ETC
LOCAL_MODULE_STEM := hy450_removed_packages.txt
LOCAL_SRC_FILES := removed_packages.txt
LOCAL_VENDOR_MODULE := true
LOCAL_LICENSE_KINDS := SPDX-license-identifier-Apache-2.0
LOCAL_LICENSE_CONDITIONS := notice
LOCAL_OVERRIDES_MODULES := \
    com.android.hardware.biometrics.fingerprint.virtual \
    com.android.apex.cts.shim.v1_prebuilt \
    TvFeedbackConsent
include $(BUILD_PREBUILT)
