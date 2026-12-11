# Android 17 for the HY450

The second half of the own-OS plan: replace the vendor's 32-bit Android 11 with our own 64-bit Android TV 17,
built from AOSP on top of the [mainline 6.18 kernel](mainline-linux.md). This page explains the choices (AOSP TV
rather than Google TV, 64-bit only, which template), how the build host came together, and what is still to
write. **Status 2026-12-11: Android 17 is installed on the projector's own eMMC and is its only operating system.**
It boots through our own bootloader with stock's power behaviour (standby on mains-on, power key or remote to start),
quietly, straight to the Android TV home screen. Stock was backed up in full first and can be restored.

## Contents

- [Where we are](#where-we-are)
- [Android TV, not Google TV](#android-tv-not-google-tv)
- [The template: raspberry-vanilla](#the-template-raspberry-vanilla)
- [The source tree](#the-source-tree)
- [The build host](#the-build-host)
- [The baseline build](#the-baseline-build)
- [32-bit or 64-bit](#32-bit-or-64-bit)
- [The device/magcubic/hy450 product](#the-devicemagcubichy450-product)
- [Trimming the phone out of it](#trimming-the-phone-out-of-it)
- [Low-RAM tuning](#low-ram-tuning)
- [CDD and VINTF: the graphics rules](#cdd-and-vintf-the-graphics-rules)
- [The projector parts we still have to write](#the-projector-parts-we-still-have-to-write)
- [Installed on the eMMC](#installed-on-the-emmc)
- [Timeline](#timeline)
- [What it will never do](#what-it-will-never-do)
- [Raw notes and sources](#raw-notes-and-sources)

## Where we are

| Piece | State (2026-12-11) |
|---|---|
| Where it runs | **The internal eMMC**, whole disk ours (5 partitions); stock removed after a verified full backup |
| Bootloader | Our U-Boot 2026.07 + TF-A 2.15 (CPU idle) at the stock boot0 position, power gate like stock |
| Kernel | Linux 6.18.38 (mainline + H713 patches + ours), 64-bit |
| Graphics | Closed Mali-G31 driver (Rockchip g15p0 userspace, Arm kbase g29p1 ported to 6.18); Panfrost builds as a second product |
| Video | Hardware decode for H.264, HEVC (8/10-bit), VP8, VP9, AV1 through V4L2 request, zero-copy to the display |
| Wi-Fi, Bluetooth, IR remote, sound, HDMI input | Working |
| Google | Play Store, YouTube (Widevine L3), Google login; Assistant left out on purpose (IR remote has no mic) |
| Projector apps | Ours: HDMI input and focus keys working; keystone and picture modes in the build, only partly tested |
| Not yet | SELinux enforcing, a power-off entry in Settings, deep standby, Bluetooth remote pairing |

## Android TV, not Google TV

People sometimes ask why we don't just put Google TV on it. Short answer: we can't, legally or practically.

Google TV and the Google services on Android TV devices are licensed by Google to device makers who pass
certification. The open part is AOSP, which includes the Android TV form factor (leanback, TV input framework,
TV settings) but none of Google's apps or the Google TV launcher. An uncertified build from AOSP is what anyone
outside a licensing agreement can build and ship. That is what we're making.

What that means in practice (from our research, Play Integrity documentation read 2026-12-02, plus our own
inference):

| Works or should work | Doesn't |
|---|---|
| YouTube via SmartTube, Jellyfin, Kodi, VLC, browsers | Netflix TV app (needs a certified device) |
| Sideloaded APKs, F-Droid | Banking and other apps that check device integrity |
| An Android TV launcher; Play Store via a community GApps package for ATV (MindTheGapps ATV) is planned, at the user's own discretion | Chromecast built-in |
| Widevine L3 (software DRM) at best | Widevine L1 / HD streams from the big services |

The stock firmware isn't certified either, so we're not losing much. We are gaining an OS that gets security
fixes.

## The template: raspberry-vanilla

We are not starting from an empty `device/` directory. The raspberry-vanilla project maintains AOSP builds for the
Raspberry Pi, and its `android-17.0` branch has a TV product, `aosp_rpi5_tv.mk`. It already has nearly the same
graphics and media stack we need:

| Component | raspberry-vanilla Pi 5 TV | Our HY450 plan |
|---|---|---|
| ABI | 64-bit only | 64-bit only |
| GPU driver | Mesa (V3D) | Mesa Panfrost (Mali-G31), later optionally the closed Mali driver |
| Buffer allocator | minigbm, `gbm_mesa` backend | minigbm `gbm_mesa` first, Arm gralloc with mapper 5 for the closed route |
| Composer | drm_hwcomposer | drm_hwcomposer (plus a keystone warp pass) |
| Video | `ffmpeg_codec2` | `ffmpeg_codec2` + FFmpeg V4L2-request for the cedrus decoder |
| Kernel | Pi 6.x | Linux 6.18.38 + H713 series |

The video row needs a note: AOSP's own `v4l2_codec2` has no support for stateless decoders, and cedrus is a
stateless decoder. FFmpeg's V4L2-request hardware acceleration inside `ffmpeg_codec2` is the way around that.

Other options we looked at:

- **KonstaKANG LineageOS 24.0 Android TV** on the Pi 5 (2026-11-18, kernel 6.18.62, Mesa 26.3, requires at least
  2 GB). Good proof that this stack runs on 2 GB, and a useful reference, but LineageOS adds weight we don't need.
- **GloDroid**, the AOSP-on-Allwinner project, has gone quiet for Allwinner; its last all-sunxi release was Android 13.
- **BayLibre's yukawa** (Amlogic G31 boards): its newest vendor package dropped the Mali blob and ships prebuilt Mesa
  Panfrost + minigbm `gbm_mesa` + drm_hwcomposer. The one company that ran the best G31 Android blob switched to the
  exact stack we picked. We took that as a good sign.

## The source tree

| Item | Value |
|---|---|
| Manifest | `platform/manifest`, branch `android-17.0.0_r1`, `--depth=1` |
| Local manifests | raspberry-vanilla `android-17.0`: `manifest_brcm_rpi.xml` and `remove_projects.xml` (25 projects removed) |
| repo tool | 2.71 |
| Sync command | `repo sync -c -j8 --no-tags --no-clone-bundle --optimized-fetch --force-sync` |
| Duration | 14:36 to 15:31, about 55 minutes |
| Hiccup | First try hit HTTP 429 on one kernel prebuilt project; a retry fixed it |
| Size on disk | **139 GB** |
| Present after sync | rpi5 device tree, mesa3d, drm_hwcomposer, minigbm |

The host packages are the standard AOSP Ubuntu list plus git-lfs, raspberry-vanilla's extras (dosfstools,
e2fsprogs, fdisk, kpartx, mtools, rsync) and bc, cpio, lz4, libssl-dev. Commits in the tree use a generic
identity.

## The build host

This took longer than it should have, which is the usual way with build hosts.

### The local machine

| | Value |
|---|---|
| CPU | Intel i9-11900H, 8 cores / 16 threads |
| Environment | WSL 2 on Windows |
| RAM given to WSL | 24 GB |
| Swap | 16 GB at first, **48 GB** now |
| Disk | NVMe; 466 GB free on the system drive before the sync, 326 GB after |

Our original estimate of what an Android build host needs was about 400 GB of disk and 32 GB or more of RAM. We
had the disk only after clearing space (old firmware downloads for other models, superseded OTA builds, a
compacted WSL disk image). We never had the RAM.

### Colab, tried and set aside

Before the disk was cleared, the local machine couldn't hold source plus build output. So we tried Google Colab
as a build host, using Google's official Colab command-line tool (`google-colab-cli` 0.8.0) from WSL.

| Runtime | Threads | RAM | Disk |
|---|---|---|---|
| Standard CPU | 2 | 12.7 GB | 226 GB |
| High-RAM CPU | 8 (4 cores, AMD EPYC 7B12) | 50 GB | 226 GB |
| TPU v6e-1 | not allocated after 8 minutes, and again after 180 s | | |
| TPU v5e-1 | "Service Unavailable" | | |

The high-RAM CPU runtime had more memory than our PC, and cost about 0.26 compute units per hour. It still didn't
fit, for four reasons:

1. **Disk.** 226 GB is less than the 139 GB source plus an output directory we expected at 150-200 GB.
2. **Sessions are ephemeral.** Every session starts empty; the source and outputs would have to live on Google
   Drive and be mounted each time, which is slow for a tree this size.
3. **8 threads.** Half of what the local CPU has, so a first full build would take several hours (estimate), and
   incremental rebuilds, which is where we'll spend most of our time, would be worse still.
4. **No TPU capacity.** We also asked for TPU runtimes. None were allocated, and a compiler wouldn't have used the
   TPU itself anyway.

Once the system drive had 466 GB free, the build moved home. Colab stays a fallback.

### The out-of-memory episode

The first baseline build died after 7 minutes. The culprit wasn't the compiler but `soong_build`, the step that
reads every `Android.bp` file in the tree and builds the dependency graph. It reached **22.3 GB resident and
40 GB virtual** before the kernel's OOM killer stepped in. With 24 GB RAM plus 16 GB swap, that was the ceiling.

| | Before | After |
|---|---|---|
| WSL memory | 24 GB | 24 GB |
| WSL swap | 16 GB | **48 GB** |
| soong_build peak (observed) | 22.3 GB RSS / 40 GB VM | |
| Parallel jobs | -j10 | -j10 |

Raising swap to 48 GB (and restarting WSL to pick it up) was enough to let soong finish. Swap is slower than RAM,
but soong's analysis phase happens once per configuration change; the actual compiling fits in RAM at -j10.

## The baseline build

Before forking anything, we build the unmodified raspberry-vanilla Pi 5 TV product. If that fails, the problem is
our host or toolchain, not our changes. It's the cheapest bug-isolation we'll ever get.

```
source build/envsetup.sh
lunch aosp_rpi5_tv-cp2a-userdebug
make bootimage systemimage vendorimage -j10
```

Status: **built on 2026-12-02** in 4 h 27 min (162,748 build steps, -j10), with boot, system and vendor images and
93 GB in `out/`. No failures once the swap fix was in. Nothing from this build is meant for the projector; it's a
Pi 5 image, and its only job was proving the host and toolchain.

## 32-bit or 64-bit

The stock HY450 runs a 32-bit Android on a 64-bit CPU, as many cheap TV devices do. The usual reason is RAM: 32-bit
processes have smaller pointers, so they use less memory. With about 2 GB, that argument deserves a proper look
instead of a reflex.

### What the Android 17 CDD says

The Android 17 Compatibility Definition Document
(https://source.android.com/docs/compatibility/17/android-17-cdd) sets the rules for certified devices. Two points
matter here:

- **Section 7.6.1, requirement H-1-1:** HANDHELD devices with less than 2 GB of memory available to the kernel and
  userspace must ship a **single ABI**: either 64-bit only or 32-bit only, not both.
- 32-bit userspace is recommended only for devices that declare `android.hardware.ram.low`.

We're a TV, not a handheld, and we're not certifying anyway. But the direction is clear: a mixed 32+64 build on a
small device is the worst of both, because you pay for two zygotes and two sets of libraries.

### Our decision: 64-bit only

Single ABI, arm64-v8a only, one zygote. Reasons:

| Reason | Detail |
|---|---|
| The GPU stack is arm64 | Our Mesa 26.3.1 build is arm64. The only usable closed Mali blob for the G31 (Rockchip g15p0) is arm64. The stock r20p0 blob is 32-bit only and can't be loaded by 64-bit SurfaceFlinger anyway |
| The template is 64-bit only | raspberry-vanilla builds 64-bit only. Whether AOSP 17 still supports a 32-bit-only target is something we haven't verified, and we'd rather not be the ones to find out |
| Apps are moving to 64-bit | New apps and libraries increasingly ship arm64 only |
| The kernel is arm64 | The H713 mainline series is arm64 only |
| Single ABI | Satisfies the spirit of 7.6.1 H-1-1, and avoids a second zygote's memory cost |

The cost: 64-bit processes use more memory than their 32-bit equivalents. **Our estimate is roughly 10-20 % more
RAM per process; we haven't measured it.** The single zygote and the trimming below are how we plan to pay for it.
We'll compare `dumpsys meminfo` on stock against our first build.

## The device/magcubic/hy450 product

Once the baseline builds, we fork the TV product into our own device directory:

| Layer | Choice | Notes |
|---|---|---|
| Kernel | Linux 6.18.38 + H713 series + HY450 DTB | From [mainline-linux.md](mainline-linux.md), prebuilt into the tree |
| GPU, step 1 | Mesa Panfrost | GLES only: `ro.hwui.use_vulkan=false`, SurfaceFlinger and HWUI on GLES. PanVK refuses Bifrost unless forced, and isn't conformant there |
| GPU, step 2 | Closed Arm Mali driver | Rockchip g15p0 blob + our kbase port, only if measurements show Panfrost falling short. Details in [gpu-drivers.md](gpu-drivers.md) |
| Buffers | minigbm with `gbm_mesa` | `ro.hardware.gralloc=minigbm`, `vendor.gralloc.minigbm.backend=gbm_mesa` |
| Composer | drm_hwcomposer | `ro.hardware.hwcomposer=drm`; the display engine plane (AFBD) is the target |
| EGL props | `ro.hardware.egl=mesa`, `ro.hardware.vulkan=mesa` | As BayLibre's yukawa uses |
| Video | `ffmpeg_codec2` + V4L2-request | cedrus H.264 / HEVC / VP8 / VP9 |
| Input, Wi-Fi, BT, audio | From the mainline drivers | AIC8800 Wi-Fi and BT, IR receiver, HDMI audio |

### What the first product builds taught us

The product lives in [`mods/android-hy450/`](../mods/android-hy450/README.md), with the build order and the stick
layout. Getting to a complete build took six fixes, each now in the tree. Three were compile errors:

- **The Wi-Fi HAL only knows a fixed list of chip names.** `BOARD_WLAN_DEVICE := aic8800` is rejected at analysis
  time. The AIC8800 works through plain nl80211, so the template's `bcmdhd` stays.
- **Panfrost needs `libsync`.** `pan_context.c` reaches `android/sync.h` through Mesa's `util/libsync.h`; the
  generator only linked it to the Pi libraries.
- **Mesa's own warning flags win.** Panfrost does arithmetic on `void *`; Mesa adds `-Werror=pointer-arith` per
  target, after our project-wide `-Wno-pointer-arith`. A C-only override (`conlyflags`) comes last and fixes it.

The full image build then stopped three more times, each a rule Android checks while assembling the images:

- **No duplicate SELinux file labels.** Our `file_contexts` repeated `/dev/dri` (already in the Pi policy) and
  `/dev/dma_heap/system` (already in core). The policy compiler refuses that, 91 minutes into the build.
- **No duplicate properties.** `ro.hwui.use_vulkan` is set by the core build from `TARGET_USES_VULKAN`; setting it
  again in `device.mk` fails `vendor/build.prop`. It now comes from `TARGET_USES_VULKAN := false`.
- **Every init service names its user.** `host_init_verifier` rejects a service that would run as root by
  default, so the Wi-Fi module loader says `user root` explicitly.

With those, the build finished: a 22 MB `boot.img`, a 2.5 GiB `system.img` and a 384 MiB `vendor.img`, 64-bit only.
We then checked, in the output and in the source, that the pieces line up without any device properties: Mesa's
EGL opens the Panfrost render node directly; its GBM pairs our display driver (`sun50i-h713-afbd`, a name Mesa
doesn't know) with Panfrost through its generic fallback; the gralloc (`minigbm` with `gbm_mesa`) lists Panfrost
as a GPU with a separate display controller and finds the display node itself; and the kernel has USB storage
and ext4 built in, so Android's first stage can mount system and vendor from the stick.

Other pieces that are in the product now:

- **Wi-Fi:** the AIC8800 driver opens its firmware by path, not through the kernel's firmware loader. The path is a
  module parameter, so a `modules.options` file points it at `/vendor/etc/firmware/aic8800D80`.
- **Bluetooth:** the stock remote is a Bluetooth LE remote, so this matters. The chip's Bluetooth side is H4 on a
  UART, and Android has no `hciattach`. A small tool of ours (`hy450_btattach`) resets the controller and attaches
  it to the kernel's `hci_uart`, the way the mainline Debian image does it.
- **Boot from a USB stick:** our U-Boot reads ext4 from USB but not Android boot images, so the stick's first
  partition holds an `extlinux.conf` with the kernel, device tree and ramdisk unpacked from `boot.img`.
- **Clocks:** the first boot keeps the mainline tables (CPU up to 1296 MHz, GPU 600 MHz). Our unit's stock 1512
  and 700 MHz come back later, one point at a time, after a stable boot and a soak test.

Panfrost comes first for a practical reason: it needs none of the gralloc, kbase and blob-compatibility work, so
it's the shortest road to a picture on the wall. Expect GLES 3.1 plus most of the 3.2 extras rather than the stock
blob's full 3.2; the [GPU page](gpu-drivers.md) has the comparison.

## Trimming the phone out of it

AOSP is built for phones first. A projector has no camera, no modem and no Raspberry Pi hardware. Our plan for
the product makefiles (none of this is done yet):

| Remove | Why |
|---|---|
| Camera HAL and camera apps | No camera on the HY450 |
| Telephony stack, dialer, messaging, contacts-related apps | No modem |
| Raspberry Pi HALs and services (from the template) | Wrong hardware |
| Phone-oriented apps and services that a TV doesn't use | RAM and attack surface |

Each removal is a few hundred KB to a few MB of flash and, more importantly, a process or service that doesn't sit
in RAM. On a 2 GB device every resident process counts.

## Low-RAM tuning

We have 2 GiB DRAM and the GPU, display and video decoder take their share before Android sees any of it. The
plan (inference, to be measured on the first build):

| Knob | Plan |
|---|---|
| zram | lz4 compression, expect roughly 50 % ratio |
| CMA | 128 MB for display and video buffers |
| Zygote | One (64-bit only) |
| lmkd | Tune the low-memory killer for a TV workload: one foreground app, a launcher, few background services |
| Dalvik heap | Size the heap properties for a 2 GB device rather than the template's defaults |
| Services | Trim as above |

LineageOS on the Pi 5 states 2 GB as its minimum for the same Android TV generation, which suggests this is tight
but workable. We'll know once `free` and `dumpsys meminfo` say so.

## CDD and VINTF: the graphics rules

Android 17 is strict about how graphics buffers are handled, and this shapes the closed-GPU route.

- A fresh Android 17 vendor image targets framework compatibility matrix (FCM) level **202604**.
- FCM levels 202404, 202504 and 202604 require the **stable-C mapper version 5** and allow AIDL allocator V1-V2.
  They don't allow the old HIDL mapper.
- FCM level 8 (Android 14) still allows HIDL mapper 4.0, and Android 17's libui still has Gralloc 2/3/4/5 clients
  (it tries 5 first). So a mapper-4-only vendor would work with `target-level` 8, which is fine for an uncertified
  build but ages out.

For the Panfrost route, minigbm handles this. For the closed route, the Rockchip g15p0 blob expects a HIDL mapper
4.0. Our plan: **a stable-C mapper 5 for the system, plus an in-process mapper 4.0 adapter just for the blob**, no
HIDL service, target level 202604. The base is Rockchip's Arm-derived gralloc (LineageOS 23.2 port), with Arm's
stable-C mapper and allocator V2 code taken from Amlogic's public fork of Arm gralloc. This needs the Android 17
tree to compile, which is one reason the baseline build matters. More in [gpu-drivers.md](gpu-drivers.md).

## The projector parts we still have to write

The mainline kernel already drives most projector hardware. What's missing is the Android side that turns kernel
interfaces into features you can reach with a remote. Estimates are ours, in full-time weeks.

| Piece | Mainline basis | Android work | Estimate |
|---|---|---|---|
| Keystone | `h713-warp` GPU homography; tilt from the STK8BA58 accelerometer | Warp pass in drm_hwcomposer, auto-keystone from the tilt sensor, settings UI | 3-5 weeks |
| HDMI input | hdmirx V4L2 driver with HDCP, `h713-tv` ring on the video plane | AIDL `tv.input` HAL + TvInputService + sideband stream | 5-8 weeks |
| Picture settings | `h713-tv` controls | Vendor service driven by the composer, plus a settings app | 3-4 weeks |
| Audio and lip-sync | codec-I2S, MSP DSP | AIDL audio HAL on tinyalsa | 2-3 weeks |
| IR and BT remote, fan and thermal, focus motor, power | Kernel patches exist | Key layouts, thermal HAL, small services | about 5 weeks |

On the stock firmware we already reverse-engineered how the vendor does keystone, picture modes, lip-sync and HDMI
hotplug (see [reverse-engineering.md](reverse-engineering.md)). That tells us what users expect, even though none
of the vendor code carries over.

Fan and thermal deserve a mention: the stock firmware has no temperature-driven fan control at all on this model
and only throttles at 105 C ([hardware.md](hardware.md)). A proper thermal HAL is an easy win.

## Installed on the eMMC

On 2026-12-11 Android 17 moved from the USB stick to the projector's own flash. How, in short:

1. **Full backup of stock first**, read-only, over a Linux that runs only in RAM (booted over USB from the chip's
   ROM, so nothing on the eMMC is touched). 2.7 GB, checked against the projector's own checksums.
2. **Our own bootloader** goes where stock's first stage was. Stock's bootloader could not start our kernel (we
   tried every trick; its fastboot `boot` only accepts a format stock never uses), so stock had to go entirely.
3. **New partition table**, five partitions over the whole disk: boot (kernel, device tree, the vendor display
   files our bootloader needs, boot logs), system, vendor, metadata, and 24.6 GiB of user data. The areas that
   hold the projector's unique data (secure storage, panel tuning) are never written; the installer checks them
   by hash before and after every step.
4. **Every write is read back.** If anything stops halfway, the board falls into the chip's USB recovery mode on
   its own, and the backup restores stock exactly.

After the install we tuned it for daily use:

- **Power behaviour like stock:** mains on = red standby, power key or the remote's power button starts it,
  restarts come straight back, "power off" goes back to standby.
- **Quiet boot:** logo, then the Android animation; logs still go to the boot partition.
- **Debloated:** no Assistant, no movie rows, trailers or Shop tab on the home screen (the home screen app is kept
  off the network), no ad/tracking modules, no camera service. Background apps share two cores, the visible app
  gets all four.

The numbers, against stock, are in the [main README](../README.md#benchmarks). The full story with every check:
[own-os-emmc-install.md](../docs/own-os-emmc-install.md) and [performance.md](../docs/performance.md).

## Timeline

Our phase plan, in full-time weeks. Every number here is an estimate.

| Phase | Content | Weeks |
|---|---|---|
| P0 | USB A-to-A cable, UART, FEL entry, DRAM parameters | 1 |
| P1 | HY450 board profile, FEL boot into RAM, Debian on a USB stick, prove 2 GB DRAM and the hardware | 3-6 |
| P2 | Fork the raspberry-vanilla TV product: Panfrost, `gbm_mesa`, drm_hwcomposer, input, Wi-Fi, BT, audio | 5-8 |
| P3 | Android TV launcher and an ATV GApps package | 1-2 |
| P4 | Video (ffmpeg_codec2 + V4L2-request) | 3-6 |
| P5 | Projector HALs (table above) | 15-22 |
| P6 | SELinux enforcing, A/B OTA, eMMC install through the mainline installer's dump and restore | 3-6 |
| | **Total** | **about 30-50** |

Hobby weeks are longer than full-time weeks. We're not going to translate that into a date.

## What it will never do

To keep expectations honest:

- No Google TV, no certification, no Netflix TV app, Widevine L3 at most (YouTube works; Chromecast built-in is in, unverified).
- No vendor projector apps; everything projector-specific is ours.
- No 32-bit app support (with a 64-bit-only build, 32-bit-only APKs won't install).
- No way back to stock without the full backup: make one before installing and keep it (the restore step needs it).

## Raw notes and sources

Our working notes, unedited:

- [own-os.md](../docs/own-os.md): template choice, build host, Colab measurements, gralloc and FCM rules, phase plan
- [roadmap.md](../docs/roadmap.md) and [log.md](../docs/log.md): dated decisions (sync, OOM, swap change)
- [reverse-engineering.md](../docs/reverse-engineering.md) and [hardware.md](../docs/hardware.md): what the stock
  projector features do
- Scripts: [re/newos/](../re/newos/) (`129`..`133` Colab, `134`..`139` host setup and sync, `140` baseline build,
  `141` OOM check, `142` build status, `119`..`122` gralloc research, `148`..`151` Android kernel config and
  build, `152`..`159` Mesa as Soong modules, `160`..`165` staging, install, product build, the USB-stick image and the FEL boot script)
- GPU work: [mods/gpu-android/](../mods/gpu-android/), [mods/kernel/](../mods/kernel/)

External (read 2026-12-02 unless noted):

- Android 17 CDD: https://source.android.com/docs/compatibility/17/android-17-cdd (section 7.6.1, H-1-1)
- raspberry-vanilla, `android-17.0` branch: https://github.com/raspberry-vanilla
- KonstaKANG LineageOS for the Raspberry Pi: https://konstakang.com/
- Mesa Panfrost documentation: https://docs.mesa3d.org/drivers/panfrost.html
- Google Colab CLI (PyPI `google-colab-cli` 0.8.0)
- Play Integrity documentation: https://developer.android.com/google/play/integrity
