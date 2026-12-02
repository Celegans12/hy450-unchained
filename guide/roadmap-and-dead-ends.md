# Roadmap and dead ends

How this project got from "let's see what this projector phones home to" to "let's build Android 17 for it", the
decisions along the way and why we made them, and an honest list of the things that didn't work. Most of this
happened in a few very full days at the end of November and start of December 2026; the dates are real, the
pace is not something we recommend.

## Contents

- [The short version](#the-short-version)
- [Phase 1: audit and stock fixes (2026-11-30)](#phase-1-audit-and-stock-fixes-2026-11-30)
- [Phase 2: the deep dive and firmware v3 (2026-12-01 to 12-02)](#phase-2-the-deep-dive-and-firmware-v3-2026-12-01-to-12-02)
- [Phase 3: the turn towards our own OS (2026-12-02)](#phase-3-the-turn-towards-our-own-os-2026-12-02)
- [Decisions and why](#decisions-and-why)
- [What's next](#whats-next)
- [Dead ends](#dead-ends)
- [Things we got wrong and corrected](#things-we-got-wrong-and-corrected)
- [Raw notes and sources](#raw-notes-and-sources)

## The short version

| Date | Direction | Why |
|---|---|---|
| 2026-11-30 | Audit the stock firmware, disable the junk, take a full backup | It was talking to servers we didn't choose and had root backdoors |
| 2026-11-30 | **Hardened Android**, not mainline Linux | Mainline H713 was Linux-only and didn't support our board; we wanted to keep the projector features and Android apps |
| 2026-11-30 to 12-02 | Our own OTAs (v1c, v2, v3), a Magisk module, a helper app, a patched GPU driver | Fix what can be fixed without vendor source, all cable-free |
| 2026-12-02 | Research our own kernel and Android | The vendor kernel is 5.4.99 with no source and no future; the stock Android is 11 |
| 2026-12-02 | **Mainline Linux 6.18 + our own 64-bit Android TV 17** | A 64-bit AOSP on the mainline kernel keeps Android apps, which was the original objection to mainline |
| Now | Android 17 baseline build running; waiting for a USB A-to-A cable for the first FEL boot | |

The hardened stock firmware stays on the eMMC and keeps working while all of this happens. The own-OS work is
an addition, not a replacement, until it's good enough to earn the eMMC.

## Phase 1: audit and stock fixes (2026-11-30)

Day one started with ADB over Wi-Fi and a look around. The unit identified as an H716M (`sun50iw12p1`) on Android
11, build 20250227. The audit found the vendor's app store self-updating, an OTA updater on plain HTTP, telemetry
services running as system, a root daemon (`qw`), a setuid `su` named `wifi`, and the whole eMMC readable and
writable by any app. The full story is in the [README](../README.md) and [security.md](../docs/security.md).

The first things we did, in order:

1. **Disabled the worst packages** with `pm disable-user` (reversible with `pm enable`).
2. **Took a full, verified eMMC backup**: 25 partitions, SHA-256 checked on the device. Everything after this
   point leans on that backup. See [backup-and-recovery.md](backup-and-recovery.md).
3. **Waited on root.** The obvious root route needs a USB-A to USB-A cable for recovery. We didn't have one, and
   A-to-C doesn't work. So we decided to wait for the cable before anything that could brick the unit.
4. **Analysed the vendor OTA** offline, rebuilt it on the PC, and found the platform and OTA keys were the
   **public AOSP test keys**. Bad news for the vendor, useful news for us: we could sign our own system apps.

Then the first big decision. We had already found that the vendor's 5.4 kernel source wasn't public anywhere,
and that a mainline Linux 6.18 port for the H713 existed. But that port was Linux-only, didn't list our board, and
would have meant giving up Android apps and every projector feature the vendor built into its framework. We chose
**hardened Android**: keep the stock system, fix it in place.

The rest of the day went into that:

- A system-signed helper app (**HY450 Guard**) using the public test key.
- WebView: the overlay route failed (WebViewUpdateService ignores overlays in /data), so we repackaged a current
  Google WebView as `com.android.webview` and signed it with the test key. 83 to 158 without flashing anything.
- Our own OTA pipeline. Several install attempts were rejected safely by the Allwinner custom update step (it
  burns the bootloader on every OTA and needs `u-boot.fex` + `boot0_sdcard.fex`). OTA **v1c** went in over Wi-Fi
  with the vendor's July 2025 build, then **v2** with Magisk.
- A Magisk hardening module and **our own RSA-4096 OTA key**, so the vendor's test key no longer installs updates.

## Phase 2: the deep dive and firmware v3 (2026-12-01 to 12-02)

With root, we could read everything. The deep dive ([firmware-deep-dive.md](../docs/firmware-deep-dive.md))
found that secure boot is off and AVB isn't enforced, four world-open physical-RAM devices, more root triggers,
and a Mali GPU driver (r20p0) with known in-the-wild CVEs. We also confirmed that the "H726" full image from
androidpctv is in fact built for our board (`h716m-tuna_p3`); an earlier note had claimed the opposite.

We searched for a newer vendor firmware for the H713 and found none newer than our July 2025 build. Newer
"HY450" images exist, but they are for the H726 boards.

The fixes became firmware **v3**:

| Item | What it does |
|---|---|
| Module v1.3 | Locks the physical-memory nodes, makes `/oem` read-only, stubs the unused root gateways, firewall |
| `hy450fix.ko` | Our own kernel module: fixes vendor sysfs crashes, guards the video decoder's memory window |
| Mali r38p2 | A newer GPU kernel driver with CVE backports, running the stock r20p0 userspace |
| OTA v3 | `init_on_free=1`, signed with our key, installed to slot B through the normal A/B update |
| Guard 2.0/2.1 | Fan, picture, keystone, lip-sync and sleep-timer controls |

Every item was installed and verified on the device by 2026-12-02. In parallel, a research round produced
[roadmap.md](../docs/roadmap.md): a ranked list of further stock improvements (more Guard features, SELinux
enforcing, apps, small kernel mitigations).

That roadmap, written the morning of 2026-12-02, still listed mainline Linux under "not worth it". It was
overtaken the same day.

## Phase 3: the turn towards our own OS (2026-12-02)

The question changed from "how do we patch this" to "can we write our own kernel update and our own Android,
14 or newer, that runs well on low specs?". Once the question was framed that way, the earlier objection to
mainline (Linux-only, no Android apps) fell away: the mainline kernel would only be the bottom layer, with our own
Android on top.

The research that day, in the order it happened:

1. **The vendor kernel can't move forward.** No source, 32-bit, and the vendor HALs are tied to it.
2. **The route:** mainline 6.18 from the H713 project, plus a 64-bit AOSP from raspberry-vanilla's Android 17 TV
   template. Estimated at 30-50 full-time weeks.
3. **A cable-free boot path** through the stock bootloader's USB-stick update routine, decompiled with Ghidra.
   Plausible, untested. The cable was ordered anyway, as the safety net.
4. **Vendor driver source recovery:** the stock kernel carries full DWARF debug info, so we reconstructed the
   unpublished vendor drivers as readable source. That told us exactly what the HY450 hardware does.
5. **The HY450 board profile:** our board turned out to be an HY310 electrically, with 2 GiB instead of 1 GiB and a
   different accelerometer. Profile written, then built: U-Boot, TF-A, kernel FIT, device tree.
6. **The GPU:** Mesa 26.3.1 Panfrost built for Android 17; a long search for a 64-bit closed Mali G31 blob that ended
   at Rockchip's g15p0; two Arm kbase kernel drivers (r47p0 and g29p1) ported to 6.18; a gralloc plan that meets
   Android 17's mapper 5 rule. See [gpu-drivers.md](gpu-drivers.md).
7. **Kernel version:** 6.18 LTS, because it's both the H713 project's base and Android 17's kernel line.
8. **The build host:** Colab tried, local WSL chosen, Android 17 source synced (139 GB), baseline build started,
   OOM-killed, swap raised, restarted.
9. **This repository** went public the same evening.

Details: [mainline-linux.md](mainline-linux.md) and [android-17.md](android-17.md).

## Decisions and why

| Decision | Date | Reasoning | Status |
|---|---|---|---|
| Full eMMC backup before anything else | 11-30 | Every recovery path depends on it | Done, verified |
| No root until a recovery cable exists | 11-30 | A bricked unit with no FEL access is a paperweight | Overtaken: cable-free OTAs with A/B fallback turned out safe enough |
| Hardened Android over mainline Linux | 11-30 | Keep apps and projector features; mainline didn't support our board | Still true for the stock system |
| Ship vendor-signed partitions unchanged, changes in boot (systemless) | 11-30 | vbmeta is signed by the vendor; keep system/vendor verifiable | In use |
| Skip the GPL source request | 11-30 | User's choice | Unchanged |
| July 2025 build as base | 11-30 | Newest build for our board | In use |
| Keep SELinux permissive in OTA v3 | 12-02 | Enforcing would break about 116 denial paths; a staged plan exists instead | SELinux plan pending |
| Skip GPU DVFS on stock | 12-02 | GPU is suspended more than 99 % of the time at idle | Decided |
| Don't deploy the April 2026 AIC8800 firmware | 12-02 | Driver/format mismatch risk, and a Wi-Fi failure cuts off ADB | Decided |
| Own OS: mainline 6.18 + own Android 17 | 12-02 | Only route to a patched kernel and 64-bit userspace | In progress |
| raspberry-vanilla TV as the template | 12-02 | Same graphics/media stack we need, 64-bit only, active | In use |
| 6.18 LTS, not 7.x | 12-02 | Android 17's GKI line and the H713 series both sit on 6.18 | Decided |
| Panfrost first, closed Mali driver as an option | 12-02 | Panfrost needs no gralloc/kbase/blob work; closed route only if measurements show a gap | Both built, neither run |
| 64-bit only Android | 12-02 | GPU stack and template are arm64; CDD favours a single ABI on small devices | Decided |
| Stable-C mapper 5 + mapper 4 adapter for the blob | 12-02 | Android 17 FCM 202604 requires mapper 5 | Planned |
| Build locally, not on Colab | 12-02 | Disk, ephemeral sessions, thread count | Done |
| Swap 16 to 48 GB | 12-02 | soong_build peaked at 22.3 GB RSS / 40 GB VM | Done |
| Restore stock OPPs (1512 MHz, GPU 700) with a 45-min soak | 12-02 | The inherited DTB is below stock; 1416 MHz corrupted memory on an HY310 | Planned, needs hardware |
| First boot over FEL into RAM, eMMC untouched | 12-02 | Power cycle always returns to stock | Waiting for the cable |

## What's next

1. **Finish the Android 17 baseline build** (82 % at the last check on 2026-12-02).
2. **Fork the TV product** into `device/magcubic/hy450`: our kernel and DTB, Panfrost, minigbm, drm_hwcomposer.
3. **Cable arrives: first FEL boot.** DRAM training at 2 GiB, then kernel, then a Debian shell from a USB stick.
4. **Hardware bring-up:** panel, HDMI-in port, Wi-Fi, IR, fan, accelerometer axes.
5. **HY450 OPPs and the 45-minute soak.**
6. **First Android boot** from RAM and USB stick.
7. **Projector HALs:** keystone, HDMI input, picture settings, audio, remote, fan and thermal.
8. **Upstream** the HY450 board profile to the H713 project.

On the stock side, the open items from [roadmap.md](../docs/roadmap.md) continue: the second `/oem` writer (the
accelerometer calibration), the SELinux enforcing plan, a fan-error alert in Guard.

## Dead ends

Things we tried or seriously investigated that didn't work out, and why. Some of these cost hours; listing them
saves the next person the trouble.

### Kernel and firmware

| What | Why it's a dead end |
|---|---|
| Vendor 5.4 BSP source | Not public anywhere: no GitHub tree, no leaked SDK, nothing on Allwinner's portal. The mainline projects explicitly use no vendor source |
| "Decompile the kernel to C and rebuild it" | Decompiler output isn't compilable source, and there are millions of lines. We did reconstruct individual vendor drivers as readable source, which is a different and much smaller job |
| A security-patched kernel under the stock Android | The vendor HALs and modules are tied to the 5.4 BSP; without source the best we can do is per-bug hot-patch modules |
| A newer vendor firmware for the H713 | None exists in any source we checked; the newest H713 build is our July 2025 one. Newer "HY450" images are for H726 boards |
| GSI or Android 12-16 on the vendor base | Other H713 units reach only a blank screen (the vendor composer), and the projector framework is lost |
| lineage-on-magcubic | Targets a different SoC family (`sun50iw15p1`), not ours |
| Using the USB-stick update script as a plain U-Boot script runner | It isn't one: it builds commands from a fixed template. Still usable for a RAM boot, but only with care (see [mainline-linux.md](mainline-linux.md)) |
| The stick update as a dev loop in its documented form | The documented use is a full IMAGEWTY flash that rewrites the eMMC and may wipe HDCP keys |
| USB-A to USB-C for FEL | Doesn't work; needs A-to-A |

### GPU

| What | Why it's a dead end |
|---|---|
| Stock r20p0 Mali blob in a 64-bit Android | It's 32-bit only; 64-bit SurfaceFlinger and apps can't load it |
| yukawa (Amlogic) r16p0 64-bit blob | Older than our stock r20p0, built for Amlogic's gralloc1 handle ABI |
| yukawa's newest package | No blob at all any more: BayLibre switched to Mesa Panfrost (which confirmed our plan, so a happy dead end) |
| Allwinner H616/H618 64-bit r20p0 blob | Exists, but needs ION, which was removed from Linux in 5.11. Superseded by Rockchip g15p0 |
| Google TV and Amlogic TV firmware dumps | Every one with a G31 runs a 32-bit userspace |
| Rockchip G31 blobs g24p0 / g29p1 | Linux-only builds (GBM/Wayland/X11), no Android |
| Rockchip g29p1 Android blob | Built for the Mali-G52 (the DDK checks product major 2; ours is 3). Binary-patching the ID is a hack we didn't pursue |
| Rockchip g29p1 kbase, first attempt | Rockchip code woven into the core; we switched to Arm r47p0. Later we built g29p1 after all, with small stand-in headers |
| PanVK (Vulkan) on the G31 | Refuses Bifrost GPUs unless forced with an environment variable, and isn't conformant there. GLES only |
| Overclocking the G31 | The H713 project's "864 MHz" was a mislabelled 432 MHz; there is no real G31 overclock result on this chip |
| GPU DVFS on stock | Not worth it: the GPU is suspended more than 99 % of the time at idle |

### CPU and hardware

| What | Why it's a dead end |
|---|---|
| CPU at 1416 MHz with the HY310's settings | Corrupted kernel memory after tens of minutes of GPU + display load at 78 C on an HY310 (cstenger patch 0055) |
| CPU beyond 1512 MHz | H618 users at 1.63-1.75 GHz report freezes; vdd_cpu tops out at 1.16 V; maybe +6 % at best. Not worth the risk |
| Lamp dimming in software | No visible effect (tested on the device); brightness is set by a trimmer on the LED board |
| MEMC, wake-on-LAN, status LEDs | Not present: no MEMC hardware, no Ethernet, no LED nodes in the device tree |
| A Wi-Fi driver port for speed | Not needed: 286 Mbit/s measured, the SDIO bus caps around 200 Mbit/s raw anyway |
| Quieter and stronger replacement blower in the same size | None found that is both; quieter cooling means less heat, not a different fan ([hardware.md](hardware.md)) |

### Stock Android

| What | Why it's a dead end |
|---|---|
| WebView provider overlay from /data | WebViewUpdateService reads `Resources.getSystem()`, which ignores /data overlays. Solved by repackaging instead |
| OTA v1 and v1b | Rejected by the Allwinner custom update step (needs `custom.zip`, then the bootloader files). Safe failures; v1c worked |
| Google Play system updates | Ended for Android 11 in Q4 2025, and our APEXes are AOSP-signed, so Google's wouldn't apply anyway |
| SELinux enforcing in OTA v3 | Would have broken about 116 denial paths. Replaced by a staged plan |
| AdAway with our hosts file | It rewrites the hosts file; only once our blocklist is in its lists |
| An open Miracast sink, Chromecast built-in | No open Miracast sink exists; Chromecast built-in needs Google certification |

### Build host

| What | Why it's a dead end |
|---|---|
| Google Colab as the Android build host | 226 GB disk is too small for 139 GB source plus output, sessions are ephemeral, 8 threads. Kept as a fallback |
| Colab TPU runtimes | Never allocated (v6e-1 waited over 8 minutes; v5e-1 "Service Unavailable") |
| First baseline build with 16 GB swap | OOM-killed after 7 minutes; soong_build reached 22.3 GB RSS / 40 GB VM |

## Things we got wrong and corrected

A project like this produces confident notes that later turn out wrong. These are the ones we caught.

| Earlier claim | Correction |
|---|---|
| The androidpctv "H726" image is for the wrong chip | It is built for our exact board (`h716m-tuna_p3`) |
| The USB-stick update isn't reachable on a normal power-on (our earlier assumption) | It runs it on a **normal** power-on. That's both a recovery path and a physical attack path |
| The USB-stick routine is a generic script runner | It builds commands from a fixed template |
| The HY450's main blower is a 5 V part (inferred from the HY310) | It's 12 V, 3-wire, per its label |
| `fan2power=0` triggers the fan-watchdog power-off | It doesn't; it's how the vendor screensaver turns lamp and fan off |
| Our r38p2 GPU driver speaks UK 11.35 | It's 11.38 (read from the device log) |
| A Rockchip "g2p0" G31 blob | That was a Mali-G52 build; the G31 one is r21p0 |
| CVE-2026-9040 is fixed in Bifrost r54p2 | r54p2 is still listed as affected; no fix release is named |
| cstenger's 0 uV problem at 1512 MHz applies to us | It doesn't: our unit reads a proper speed bin and runs 1512 at a measured 1.10 V |
| SELinux on stock is enforcing | It's permissive, which is why any app could open the memory devices |
| Mainline Linux is "not worth it" (roadmap, morning of 12-02) | Overtaken the same day: mainline as the base for our own Android keeps the apps |

## Raw notes and sources

Our working notes, unedited:

- [log.md](../docs/log.md): the dated, append-only log every line above comes from
- [roadmap.md](../docs/roadmap.md): the ranked stock-firmware roadmap after v3
- [own-os.md](../docs/own-os.md): the own-OS research page
- [custom-firmware.md](../docs/custom-firmware.md): the hardened-Android plan and OTA history
- [v3-plan.md](../docs/v3-plan.md), [firmware-deep-dive.md](../docs/firmware-deep-dive.md),
  [security.md](../docs/security.md), [kernel.md](../docs/kernel.md), [hardware.md](../docs/hardware.md),
  [community-4pda.md](../docs/community-4pda.md)
- Scripts: [re/newos/](../re/newos/), bootloader analysis in [re/bootloader/](../re/bootloader/)

Sibling guides: [mainline-linux.md](mainline-linux.md), [android-17.md](android-17.md),
[gpu-drivers.md](gpu-drivers.md), [hardware.md](hardware.md), [backup-and-recovery.md](backup-and-recovery.md),
[reverse-engineering.md](reverse-engineering.md).

External:

- https://github.com/well0nez/allwinner-h713-linux
- https://github.com/cstenger/allwinner-h713-mainline
- https://github.com/raspberry-vanilla
- https://source.android.com/docs/compatibility/17/android-17-cdd
- DietPi forum, H618 overclocking (2025-05):
  https://dietpi.com/forum/t/orange-pi-zero-3-2w-overclocking-not-working/23367
