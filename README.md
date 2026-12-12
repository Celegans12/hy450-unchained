<div align="center">

<img src="assets/banner.jpg" alt="Illustration: a projector breaking free of its chains" width="100%">

# HY450 Unchained

**A cheap projector, a teardown of its firmware, and our own Android 17 running on it.**

The Magcubic HY450 (Allwinner H713, sold as "H716M") shipped with a 2022 Android 11 full of backdoors and adware.
Ours now boots its own bootloader, Linux 6.18 and Android TV 17 from its own flash.

![os](https://img.shields.io/badge/Android-11%20%E2%86%92%2017-3ddc84?style=for-the-badge&logo=android&logoColor=white)
![kernel](https://img.shields.io/badge/Linux-5.4.99%20%E2%86%92%206.18.38-fcc624?style=for-the-badge&logo=linux&logoColor=black)
![bits](https://img.shields.io/badge/userspace-32%20%E2%86%92%2064%20bit-2b6cb0?style=for-the-badge)
<br>
![patch](https://img.shields.io/badge/security%20patch-2022--02%20%E2%86%92%202026--06-brightgreen?style=flat-square)
![boot](https://img.shields.io/badge/bootloader-U--Boot%202018%20%E2%86%92%202026.07-blue?style=flat-square)
![install](https://img.shields.io/badge/installed-internal%20eMMC-blueviolet?style=flat-square)
![license](https://img.shields.io/badge/license-MIT%20%2F%20GPL--2.0%20%2F%20CC%20BY--SA-lightgrey?style=flat-square)

</div>

> [!WARNING]
> **Own one of these? Turn the LED down before anything else.**
> These projectors die of brown burn spots in the picture: the polariser film in front of the LCD slowly cooks
> from heat *and* light. The menu's brightness setting **does not lower the LED current** (we measured: it drives a
> backlight control that isn't wired to the LED). The fix is a small hole in the bottom of the case and the trimmer
> on the LED driver board, about 20 turns down. Where and how, with photos of the exact spot:
> **[guide/brightness-and-screen-burn.md](guide/brightness-and-screen-burn.md)**.

---

## Contents

- [At a glance: stock vs ours](#at-a-glance-stock-vs-ours)
- [Benchmarks](#benchmarks)
- [Versions](#versions)
- [What works](#what-works)
- [Where we are](#where-we-are)
- [The guide](#the-guide)
- [The hall of shame](#the-hall-of-shame)
- [About those residential proxies](#about-those-residential-proxies)
- [What we fixed on the stock firmware](#what-we-fixed-on-the-stock-firmware)
- [How we got here: our own kernel and Android 17](#how-we-got-here-our-own-kernel-and-android-17)
- [Hardware notes](#hardware-notes)
- [Repository layout](#repository-layout)
- [Using any of this](#using-any-of-this)
- [Credits](#credits)
- [License and disclaimer](#license-and-disclaimer)

---

## At a glance: stock vs ours

| | Stock firmware (July 2025) | Ours (December 2026) |
|---|---|---|
| Android | 11 (2020), security patch **2022-02-05** | **17** (2026, AOSP, Android TV), patch level **2026-06-05** |
| Kernel | 5.4.99 (2021; the 5.4 series is from 2019) vendor fork, 32-bit userspace, source never published | **6.18.38 LTS** (2026) mainline + H713 patches, **64-bit** |
| Bootloader | Allwinner boot0 + 32-bit U-Boot 2018.05 (May 2018); system and OTA signed with public test keys | Our **U-Boot 2026.07** (July 2026) + TF-A 2.15 (2026), built from source (the Android build itself is still test-key signed, see roadmap) |
| Root backdoors | three (`wifi` setuid su, `qw`, `systemmixservice`) | none |
| Adware, silent app store, telemetry | yes | none |
| Whole flash writable by any app | yes (`0666`) | no |
| SELinux | permissive | still permissive (enforcing is next); debug build, root over adb for us |
| GPU driver | Mali r20p0 (2019, known exploited bugs) | Mali g15p0 userspace (Rockchip Android 14 SDK, 2023-24) + Arm kbase g29p1 (2026) on 6.18, or Panfrost in Mesa 26.3 (2026) |
| Video decoding | Allwinner OMX, hardware | V4L2 request on the same hardware through FFmpeg 9.0 (2026), zero-copy to the display (compressed AFBC frames for HEVC), **faster than stock on every codec** (build 3, installed) |
| HDMI input latency (projector only) | ~150-160 ms | **~15-20 ms** (about one frame) |
| Power key / remote | standby on mains-on, key or remote starts it | the same, in our own bootloader |
| Idle CPU on the home screen | 12.7 % | **3-4 %** |
| Boot to the home screen | 21.6 s | **22 s** (level since build 3: boot read prefetch, trimmed preload list) |

## Benchmarks

Measured on the same unit, with the same tools on both systems: stock in December 2026 before we removed it, ours
on 2026-12-12 (build 3, installed on the eMMC). Raw numbers and method:
[`docs/own-os-performance.md`](docs/own-os-performance.md).

<p align="center">
<img src="assets/bench-video-decode.svg" alt="Bar chart: hardware video decoding in frames per second, stock vs ours (build 3, installed). H.264 1080p same clip 126 vs 165.1; H.264 1080p30 114.5 vs 145.9; VP9 1080p60 173.8 vs 201; HEVC 1080p30 256 vs 284.3; HEVC 4K 66.9 vs 70.2; AV1 1080p30 124.2 vs 207.4; VP8 111.1 vs 140.4; MPEG-4 112.6 vs 153.7." width="760">
</p>

<p align="center">
<img src="assets/bench-app-start.svg" alt="Bar chart: time until an app is on screen in milliseconds, stock vs ours. YouTube cold 1405 vs 991; Play Store cold 1192 vs 846; Play Store warm 239 vs 177; back to the home screen, ours 184." width="760">
</p>

| Test | Stock | Ours | Better |
|---|---|---|---|
| CPU, one core (sha256 of 256 MB) | 1.23-1.25 s | 0.90-0.94 s | ours, +31-39 % (64-bit) |
| Idle CPU, home screen | 12.7 % | 3.9-4.0 % (2 min after boot) | ours |
| Idle temperature | 74.5 °C | 79-81 °C | stock |
| YouTube cold start | 1405 ms | 983-999 ms | ours |
| Play Store cold / warm start | 1192 / 239 ms | 812-879 / 176-186 ms | ours |
| Back to the home screen | - | 156-235 ms | |
| YouTube 1080p: decoder CPU | 12 % of a core | 9.3 % | ours |
| HDMI input to picture (projector only, camera delay subtracted) | ~150-160 ms | ~15-20 ms | ours |
| eMMC read | ~146 MB/s | 119-141 MB/s | about equal |
| Boot (screen enabled) | 21.6 s | 21.9-22.4 s | equal |
| Free memory after boot | 1357 MB (2 min) | 862-866 MB (53 s), 930 MB later | stock (we reserve 256 MB for the display, and run Google services) |
| Decoding H.264 / HEVC / HEVC 4K / VP8 / VP9 / AV1 / MPEG-4 | 126 / 256 / 66.9 / 111 / 174 / 124 / 113 fps | 165 / 284 / 70.2 / 140 / 201 / 207 / 154 fps | ours, every codec |

**HDMI latency, how it is measured:** a PC flashes a window black/white on the projector's HDMI input and a camera
watches the wall. The camera and the PC add their own delay, so we measured that chain alone too (same camera, same
settings, filming the PC monitor: 263 ms) and subtracted it: stock 415-423 ms measured -> ~150-160 ms, ours 276-281 ms
-> ~15-20 ms. The baseline still contains the PC monitor's own few milliseconds, so ours may be a little higher.

**Video decoding:** measured on build 3 as installed (clock 600 MHz instead of 432 except while AV1 plays,
tiled/AFBC reference frames, hardware MPEG-4 Part 2/H.263, AFBC frames straight to the display for HEVC). Each clip
ran twice, each run started at 80 °C or cooler; the chart shows the mean (back to back at 88-95 °C they come out 5-10 %
lower). HEVC output checked bit-exact and on the panel. MPEG-4 differs from the software decoder only by IDCT rounding
(61-72 dB, as the MPEG-4 Part 2 standard allows).

Where stock is still ahead, it's on our list. Where we're ahead, it's mostly 64-bit code, a modern kernel, and a lot
less running in the background.

## Versions

| Component | Version |
|---|---|
| Android | 17 (`CP2A.260605.016`), product `aosp_hy450_tv_mali`, userdebug |
| Kernel | Linux 6.18.38, clang 20, [allwinner-h713-linux](https://github.com/well0nez/allwinner-h713-linux) patches + ours |
| Bootloader | U-Boot 2026.07 (SPL at the boot0 position, U-Boot proper at 1 MiB), power gate like stock |
| Secure firmware | TF-A 2.15 with CPU idle states (our patch 0033) |
| GPU | Mali-G31: Rockchip g15p0 userspace (OpenGL ES 3.2), Arm kbase g29p1 ported to 6.18; Mesa 26.3.1 Panfrost as the second product |
| Video | ffmpeg Codec2 HAL on V4L2 request (cedrus + hantro for AV1) |
| Google apps | MindTheGapps 17 ATV (Play Store, Play Services, YouTube via Play), without Assistant |
| Projector apps (ours) | HY450 Keystone, Picture, Focus keys, HDMI input (keystone and picture partly tested) |

## What works

| | |
|---|---|
| ✅ Picture and panel, colours right | ✅ Wi-Fi and Bluetooth (AIC8800) |
| ✅ IR remote, incl. power on from standby | ✅ Sound through the speaker |
| ✅ HDMI input with low latency | ✅ YouTube (Widevine L3), Play Store, Google login |
| ✅ Hardware video: H.264, HEVC 8/10-bit, VP8, VP9, AV1 | ✅ Standby, restart and power-off like stock |
| ✅ Boots from the internal eMMC, quiet | ✅ USB recovery (FEL) always reachable |
| 🔨 SELinux enforcing | 🔨 Deep standby with remote wake |
| 🔨 Power-off entry in Settings | 🔨 Bluetooth remote pairing |
| 🔨 Keystone and picture modes (in the build, only partly tested) | 🔨 Chromecast built-in (in the build, untested) |
| ❌ Netflix and other L1 DRM apps | ❌ Google TV (certified makers only) |

## Where we are

| Track | State |
|---|---|
| Stock firmware audit (apps, framework, kernel, bootloader, drivers) | ✅ done, see [`docs/`](docs/) |
| Stock firmware defanged (malware, root backdoors, own OTA key, patched GPU driver) | ✅ done; superseded by our own OS on our unit |
| Vendor kernel drivers reverse-engineered back to source | ✅ done (publishing after review) |
| Mainline Linux 6.18 + U-Boot + device tree for the HY450 | ✅ done |
| Android 17 with the closed Mali driver | ✅ **installed on the internal eMMC**, stock removed after a verified full backup |
| Video at or above stock | ✅ every codec faster than stock (build 3, 2026-12-12) |
| Projector features | ✅ HDMI input and focus keys; 🔨 keystone and picture modes in the build, only partly tested |
| Daily-use tuning (quiet boot, power key, debloat, UI speed) | ✅ done 2026-12-11 ([`docs/performance.md`](docs/performance.md)) |
| Boot time | ✅ level with stock: 22 s (build 3) |
| SELinux enforcing, deep standby | 🔨 next |

As far as we know this is the first H713 projector running Android 17, and the first one running it from its own
flash with its own bootloader.

## The guide

The full story, written for people rather than for us, lives in [`guide/`](guide/). Some highlights:

| If you want to... | Read |
|---|---|
| keep your picture from burning | [Brightness and screen burn](guide/brightness-and-screen-burn.md) |
| get the quick answers | [FAQ](guide/faq.md) |
| see every hole we found | [Security findings](guide/security-findings.md) |
| check whether your unit is renting out your internet | [Malware and residential proxies](guide/malware-and-residential-proxies.md) |
| clean up the stock firmware | [Defanging the stock firmware](guide/defanging-stock-firmware.md) |
| not brick it | [Backup and recovery](guide/backup-and-recovery.md) |
| understand the boot chain and partitions | [Firmware internals](guide/firmware-internals.md) |
| make it cooler or quieter | [Cooling and fan](guide/cooling-and-fan.md) and [Hardware](guide/hardware.md) |
| follow the kernel and GPU work | [Reverse engineering](guide/reverse-engineering.md), [GPU drivers](guide/gpu-drivers.md), [Mainline Linux](guide/mainline-linux.md) |
| follow the Android 17 build and install | [Android 17](guide/android-17.md) and [Roadmap and dead ends](guide/roadmap-and-dead-ends.md) |

Everything is indexed in [guide/README.md](guide/README.md). The raw, dated lab notes behind it are in
[`docs/`](docs/), with the day-by-day log in [`docs/log.md`](docs/log.md).

## The hall of shame

Everything below was found on a retail unit with the vendor's own firmware. Details, evidence and
fixes are in [`docs/security.md`](docs/security.md) and [`docs/firmware-deep-dive.md`](docs/firmware-deep-dive.md).

**Root, three ways**
- `/system/bin/wifi` is a setuid-root `su` wearing a fake moustache. `wifi 0 id` → `uid=0`.
- `qw`, a Superuser-style root daemon, starts at every boot.
- `systemmixservice` runs as root and lets *any app* read, write, create or delete any file, mount any
  filesystem and set any system property. It checks exactly one thing: that you spelled the interface
  name right. Nothing on the device even uses it.

**Doors left open**
- The whole eMMC (`/dev/block/mmcblk0`) is readable and writable by every app (`0666`).
- Several device nodes that map physical memory are `0777`. Any app can read and write RAM.
- SELinux is permissive, so Android's own permission walls are decorative.
- `/oem` is a world-writable FAT partition that init reads at boot, properties and services included.
  Drop a file there and you get a root service on the next boot. Thoughtfully, the vendor's own config
  has the read-only mount line... commented out.
- The platform and the OTA updates are signed with the **public AOSP test keys**. Anyone can sign
  "system" apps or firmware updates this device accepts, and the updater fetches them over plain HTTP.
- The screen-casting app listens on the LAN for remote-control commands (key presses, touches, text,
  launch any app) with no PIN, no session, no check. Its own self-updater installs whatever APK the
  server names, verified by an MD5 the same server supplies.
- An IR remote mapping lets any NEC transmitter with the right address send "factory reset".

**Freeloaders**
- An app store (`StoreOS`) with a server-controlled silent install / uninstall / auto-launch channel.
- An ad SDK that pops ads on the Home key and the screensaver.
- Telemetry that ships app usage, boot times, serial number and MAC address home.
- A second updater, named `android.rockchip.update.service`, on an Allwinner device. It looks like a leftover Rockchip USB/SD update template rather than a network updater, but nobody bothered to remove it.

**Housekeeping**
- Security patch level 2022-02-05. The May 2022 fixes never arrived, nor did anything since.
- The GPU kernel driver is Mali r20p0 from 2019, with several in-the-wild exploited bugs and none of
  their fixes.
- Thermal throttling starts at 105 °C. The fan has no idea how hot anything is.

## About those residential proxies

Cheap Android boxes and projectors have become the favourite delivery vehicle for **residential proxy**
networks. The idea is simple: your device quietly joins a pool, and strangers rent your home internet
connection by the hour. To the websites they hit, the traffic looks like it comes from you. That is
handy for ad fraud, scraping, credential stuffing and anything else that wants a "clean" home IP address.
Security researchers call the best-known operation **BADBOX 2.0** ([HUMAN Security](https://www.humansecurity.com/)),
and it has been found pre-installed on millions of devices from the same parts bins as this one.

What we found on **our** HY450, and what we didn't:

- **No proxy module was installed.** We looked for the known families (`com.hotack.*`, `com.ad.proxy`,
  `com.szns.sdk`, Kookeey/KKOIP, the BADBOX droppers and their C2 domains). None present on our firmware
  versions (Feb and Jul 2025).
- **But the delivery truck was parked in the driveway.** StoreOS can silently install and launch any
  package its server sends. A sibling model (HY300 Pro+) ships `com.hotack.silentsdk`, which carries
  exactly such a proxy. Our firmware's build user is called `hotack`. Make of that what you will.
- Sibling H713 / H726 firmwares studied by
  [badbox-h713-projector](https://github.com/florentineprinzessinzusachsen/badbox-h713-projector) and
  [hy350max-badbox-removal](https://github.com/maximilian-sh/hy350max-badbox-removal) do carry the full
  BADBOX 2.0 chain.

How we shut that door:

- StoreOS, both OTA updaters, the ad SDK and the telemetry service are disabled, and our watchdog app
  re-disables them within about two seconds if anything turns them back on.
- **Anything named `com.hotack.*` is disabled the moment it is installed.**
- The vendor's store, ad, telemetry and OTA hosts are null-routed on the device.
- The device only accepts OTA updates signed with **our** key now, not the public test key.
- The root backdoors that a dropped payload would use are stubs.

Your unit may differ: these devices change firmware between batches. If yours runs any `com.hotack.*`
package, the instructions in [`docs/security.md`](docs/security.md) show how to check and what to do.

## What we fixed on the stock firmware

This is the first half of the project: making the vendor's own firmware safe. All of it runs on Android 11 as shipped. No flashing needed for the first two; the rest need root
(Magisk) or our own OTA.

| Piece | What it does |
|---|---|
| **HY450 Guard** ([`mods/guard`](mods/guard)) | A system app signed with the vendor's own leaked test key, so it gets system rights without root. Keeps the malware disabled, locks the eMMC node, power menu, keystone and sleep timer screens. |
| **Hardening module** ([`mods/hardening-module`](mods/hardening-module)) | Magisk module: stubs every root backdoor (`wifi`, `qw`, `systemmixservice`, `hotel_server`, `dbgserver`...), locks the physical-memory nodes, makes `/oem` read-only (with a fix for the audio HAL that secretly writes there), firewalls stray ports, blocks the vendor hosts, swaps the OTA trust to our key, fixes an accelerometer IRQ storm (759 → 31 interrupts/s). |
| **hy450fix.ko** ([`mods/kernel/hy450fix`](mods/kernel/hy450fix)) | A kernel module built against the stock kernel's own symbol table, for holes userspace can't reach: puts guards on the physical-memory device nodes, limits the video decoder's memory mapping to what the codecs actually use, and stops a projector-control file that reboots the device when you merely *read* it. |
| **Mali r38p2 + patches** ([`mods/kernel/mali`](mods/kernel/mali)) | A newer GPU kernel driver with security fixes backported, built for the vendor's 5.4 kernel. The stock 2019 GPU userspace runs on it unchanged. |
| **WebView 158** ([`mods/webview-repack`](mods/webview-repack)) | The vendor's test-key signing also lets you update the ancient WebView 83 to a current one as a normal app update. |
| **OTA v3** ([`mods/firmware`](mods/firmware)) | Our own full OTA, built from the vendor images and signed with our key, with `init_on_free` turned on. |

## How we got here: our own kernel and Android 17

The stock kernel is a 32-bit 5.4.99 vendor fork whose source was never published. You can't update a
kernel you don't have, so we went around it:

1. **Reverse-engineered the vendor's built-in drivers.** The firmware still carries debug info for about
   2,100 vendor functions; we used it with Ghidra to rebuild the projector-specific drivers (display
   pipeline, keystone accelerometer, focus motor, fan, IR, audio codec, clocks, ...) back into C.
   Findings fed straight into the mainline port.
2. **Mainline Linux 6.18 LTS.** Built on the excellent
   [allwinner-h713-linux](https://github.com/well0nez/allwinner-h713-linux) project, plus our own HY450 board
   profile: device tree, U-Boot config, DRAM settings for the 2 GB variant, the CPU voltage ramp that stops the
   freezes at stock clocks, CPU idle states in TF-A. 64-bit.
3. **Graphics, two ways.** Open: **Mesa 26.3.1 Panfrost**. Closed: Rockchip's 64-bit **g15p0** Mali-G31 driver
   with Arm's **kbase g29p1** ported to 6.18, Arm's reference gralloc speaking mapper 5, and a small adapter of
   ours that still offers the closed driver its old mapper 4. The closed binary is not in this repo: you bring
   your own copy and a script prepares it.
4. **Video.** The same decoding hardware stock uses, through Linux's V4L2 request API and an ffmpeg Codec2 HAL,
   decoding straight into display buffers (zero copy) and shown on a hardware video plane.
5. **Android 17 (AOSP, Android TV).** Based on [raspberry-vanilla](https://github.com/raspberry-vanilla)'s TV
   template: 64-bit only, low-RAM, our projector apps and HALs. First boot from a USB stick on 2026-12-06.
6. **On the eMMC (2026-12-11).** Full read-only backup of stock first, then our SPL and U-Boot in place of stock's
   first stage, a new partition table over the whole disk, and the system, each write read back. The areas with
   the unit's unique data are never touched. Details: [`docs/own-os-emmc-install.md`](docs/own-os-emmc-install.md).

Plan, status and dead ends: [`docs/own-os.md`](docs/own-os.md) and [`ROADMAP.md`](ROADMAP.md).

## Hardware notes

- SoC: Allwinner H713 (marked H716), 4× Cortex-A53 up to 1.512 GHz, Mali-G31 MP1 at 700 MHz, 2 GB DDR3, 29 GiB eMMC.
- Panel: 4.5" LCD, LED light source, single 97×94×33 mm 12 V blower (EASTRUI DB10033L12L-P).
- **LCD burn spots** are the known killer of these units. The cause is the polariser film on the heat
  glass, cooked by heat *and* light. The menu brightness doesn't touch the LED current; the only fix is a
  small hole in the bottom and the LED driver's trimmer turned down about 20 turns (≈ −30 % light, ~72 W
  at the wall). Exact position and procedure: [`guide/brightness-and-screen-burn.md`](guide/brightness-and-screen-burn.md).
- The fan is a fixed-speed 12 V blower switched together with the LED. Its stall guard only powers the unit
  off during boot; once Android is up, a dead fan gets logged and ignored. No software fan control, and no quieter-but-stronger drop-in exists in this size:
  [`guide/cooling-and-fan.md`](guide/cooling-and-fan.md).
- Overclocking: don't bother. The chip family barely tolerates its own top speed: [`guide/hardware.md`](guide/hardware.md).

## Repository layout

```
guide/           Readable guides, one page per topic (start at guide/README.md)
docs/            The raw research notebook and dated log (start at docs/wiki-index.md)
re/              Reverse-engineering scripts and reports, plus the install and build scripts (re/newos/)
device-audit/    Read-only scripts we ran on the device (adb), benchmarks
mods/            Everything that changes the device: Android 17 device tree (mods/android-hy450),
                 mainline board profile and U-Boot roles, kernel modules, GPU driver ports,
                 the stock-firmware apps, Magisk module and OTA tooling
assets/          Images and charts used on these pages
ROADMAP.md       What's next
SECURITY.md      How to report issues responsibly
```

Not in this repo, on purpose: vendor firmware images, decompiled vendor code, closed GPU binaries,
private signing keys, Google's apps, and anything that identifies our unit.

## Using any of this

Read [`guide/`](guide/) first, starting with the [FAQ](guide/faq.md) and [backup and recovery](guide/backup-and-recovery.md). Seriously. A few rules we follow and you should too:

- **Make a full eMMC backup before changing anything.** It holds your HDCP keys and serial number, and
  nobody can give them back.
- Never switch the A/B slot by hand, never run `fastboot oem lock`, never hand-edit the U-Boot
  environment partitions.
- Only flash images made for this board (`h716m-tuna_p3`). Plenty of "HY450" firmware online is for a
  different chip (H726).
- Test new kernels over FEL into RAM first, and make the full backup before an eMMC install: it is the only way back to stock.

This is a research project, not a product. The installer scripts are ours and tested on one unit; there's no support. If it breaks, you get
to keep both pieces.

## Credits

Standing on the shoulders of:

- [well0nez / allwinner-h713-linux](https://github.com/well0nez/allwinner-h713-linux) and cstenger's H713
  mainline work: the reason Linux 6.18 is possible at all.
- [raspberry-vanilla](https://github.com/raspberry-vanilla) and KonstaKANG: the Android 17 TV base.
- The 4PDA HY450 thread, for the trimmer trick and years of collective suffering.
- [badbox-h713-projector](https://github.com/florentineprinzessinzusachsen/badbox-h713-projector),
  [hy350max-badbox-removal](https://github.com/maximilian-sh/hy350max-badbox-removal) and
  HUMAN Security's BADBOX 2.0 research.
- Mesa / Panfrost developers, and the LineageOS volunteers keeping Rockchip and Amlogic trees alive.

## License and disclaimer

- Our scripts, tools and apps: **MIT** ([`LICENSE`](LICENSE)).
- Kernel code and patches: **GPL-2.0**, like the code they modify.
- Documentation: **CC BY-SA 4.0** ([`LICENSE-docs`](LICENSE-docs)).

Not affiliated with Magcubic, Allwinner, Arm, Google or anyone else named here. Trademarks belong to
their owners. Everything was done on hardware we own, for interoperability and security research.
Use at your own risk.
