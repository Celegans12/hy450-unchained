<div align="center">

# HY450 Unchained

**A cheap projector, a teardown of its firmware, and a long list of things nobody should ship.**

Research, fixes and a from-scratch Linux 6.18 / Android 17 port for the Magcubic HY450
(Allwinner H713, sold as "H716M").

![status](https://img.shields.io/badge/stock%20firmware-defanged-brightgreen)
![kernel](https://img.shields.io/badge/kernel-5.4.99%20%E2%86%92%206.18.38-blue)
![android](https://img.shields.io/badge/android-11%20%E2%86%92%2017%20(building)-orange)
![gpu](https://img.shields.io/badge/Mali--G31-r20p0%20%E2%86%92%20r47p0%2Fg29p1%20%2B%20Panfrost-purple)
![license](https://img.shields.io/badge/license-MIT%20%2F%20GPL--2.0%20%2F%20CC%20BY--SA-lightgrey)

</div>

> [!WARNING]
> **Own one of these? Turn the LED down before anything else.**
> These projectors die of brown burn spots in the picture: the polariser film in front of the LCD slowly cooks
> from heat *and* light. Lowering the LED current is what saves it, and the menu's brightness setting **does not
> do that** (we measured: it drives a backlight control that isn't wired to the LED). The only way is a small
> hole in the bottom of the case and a trimmer on the LED driver board, about 20 turns down.
> Where to make the hole and how: **[guide/brightness-and-screen-burn.md](guide/brightness-and-screen-burn.md)**.

---

## Table of contents

- [What this is](#what-this-is)
- [The guide](#the-guide)
- [Where we are](#where-we-are)
- [The hall of shame](#the-hall-of-shame)
- [About those residential proxies](#about-those-residential-proxies)
- [What we fixed on the stock firmware](#what-we-fixed-on-the-stock-firmware)
- [Going further: our own kernel and Android 17](#going-further-our-own-kernel-and-android-17)
- [Hardware notes](#hardware-notes)
- [Repository layout](#repository-layout)
- [Using any of this](#using-any-of-this)
- [Credits](#credits)
- [License and disclaimer](#license-and-disclaimer)

---

## What this is

The HY450 is one of those cheap "smart" LED projectors that turn up on every marketplace under a dozen
brand names. It runs Android 11 on an Allwinner H713, comes with a 2022 security patch level, and does a
surprisingly decent job of putting a picture on a wall.

It also comes with three different ways to become root, a world-writable copy of its own flash chip,
an app store that can silently install anything the server tells it to, and a firmware signed with the
key Google publishes as a *test* key.

We bought one, took it apart in software, wrote everything down, and fixed what we could. This repo is
that notebook: findings, scripts, patches, builds and the plan for where it goes next.

None of the software work needs you to open the case. Some of it doesn't even need root.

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
| follow the Android 17 build | [Android 17](guide/android-17.md) and [Roadmap and dead ends](guide/roadmap-and-dead-ends.md) |

Everything is indexed in [guide/README.md](guide/README.md). The raw, dated lab notes behind it are in
[`docs/`](docs/), with the day-by-day log in [`docs/log.md`](docs/log.md).

## Where we are

| Track | State |
|---|---|
| Stock firmware audit (apps, framework, kernel, bootloader, drivers) | ✅ done, see [`docs/`](docs/) |
| Malware, adware and telemetry disabled and blocked | ✅ running on our unit |
| Root backdoors stubbed, world-writable device nodes locked | ✅ running on our unit |
| Own OTA signing key (the vendor's test key no longer accepted) | ✅ running on our unit |
| Patched Mali GPU kernel driver (r38p2 + CVE backports) on stock Android | ✅ running on our unit |
| Reverse-engineered vendor kernel drivers back to source | ✅ done (publishing after review) |
| Mainline Linux 6.18.38 kernel + U-Boot + device tree for the HY450 | ✅ boots over USB FEL (RAM only, eMMC untouched) |
| Android 17 (AOSP, Android TV) on the HY450 | ✅ **boots and runs from a USB stick** with the closed Mali-G31 driver: launcher, Wi-Fi, Bluetooth, remote, sound, Google login, YouTube, HDMI input |
| Video | ✅ hardware decoding through Linux's V4L2 request API: H.264, HEVC, VP8, VP9 on the VE, **AV1 on the AV1 core**; YouTube with Widevine L3 (software decrypt) |
| Freezes at stock clocks | ✅ likely solved: the CPU rail's ramp delay was 100x too short in the mainline device tree (stock: 25 µV/µs); being verified |
| Performance vs stock | 🔨 UI faster to start, video still behind (frames are copied once per frame; one display plane): see [`docs/own-os-performance.md`](docs/own-os-performance.md) |
| Projector features (keystone, picture modes, audio modes) | 🔨 written, device tests pending |
| Installing on the internal eMMC (boot like stock, FEL kept reachable) | 🔨 designed and planned ([`docs/own-os-emmc-install.md`](docs/own-os-emmc-install.md)), not done |
| Panfrost (Mesa 26.3.1) | 🔨 builds and boots, the closed driver is ahead for now |

As far as we know this is the first H713 projector running Android 17. It runs from a USB stick for now; the
internal flash still holds the (cleaned-up) stock firmware.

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

All of this runs on Android 11 as shipped. No flashing needed for the first two; the rest need root
(Magisk) or our own OTA.

| Piece | What it does |
|---|---|
| **HY450 Guard** ([`mods/guard`](mods/guard)) | A system app signed with the vendor's own leaked test key, so it gets system rights without root. Keeps the malware disabled, locks the eMMC node, power menu, keystone and sleep timer screens. |
| **Hardening module** ([`mods/hardening-module`](mods/hardening-module)) | Magisk module: stubs every root backdoor (`wifi`, `qw`, `systemmixservice`, `hotel_server`, `dbgserver`...), locks the physical-memory nodes, makes `/oem` read-only (with a fix for the audio HAL that secretly writes there), firewalls stray ports, blocks the vendor hosts, swaps the OTA trust to our key, fixes an accelerometer IRQ storm (759 → 31 interrupts/s). |
| **hy450fix.ko** ([`mods/kernel/hy450fix`](mods/kernel/hy450fix)) | A kernel module built against the stock kernel's own symbol table, for holes userspace can't reach: puts guards on the physical-memory device nodes, limits the video decoder's memory mapping to what the codecs actually use, and stops a projector-control file that reboots the device when you merely *read* it. |
| **Mali r38p2 + patches** ([`mods/kernel/mali`](mods/kernel/mali)) | A newer GPU kernel driver with security fixes backported, built for the vendor's 5.4 kernel. The stock 2019 GPU userspace runs on it unchanged. |
| **WebView 158** ([`mods/webview-repack`](mods/webview-repack)) | The vendor's test-key signing also lets you update the ancient WebView 83 to a current one as a normal app update. |
| **OTA v3** ([`mods/firmware`](mods/firmware)) | Our own full OTA, built from the vendor images and signed with our key, with `init_on_free` turned on. |

## Going further: our own kernel and Android 17

The stock kernel is a 32-bit 5.4.99 vendor fork whose source was never published. You can't update a
kernel you don't have, so we went around it:

1. **Reverse-engineered the vendor's built-in drivers.** The firmware still carries debug info for about
   2,100 vendor functions; we used it with Ghidra to rebuild the projector-specific drivers (display
   pipeline, keystone accelerometer, focus motor, fan, IR, audio codec, clocks, ...) back into C that
   compiles against the original kernel. Findings feed straight into the mainline port.
2. **Mainline Linux 6.18 LTS.** Built on the excellent
   [allwinner-h713-linux](https://github.com/well0nez/allwinner-h713-linux) project (376 patches), plus our
   own HY450 board profile: device tree, U-Boot config, DRAM settings for the 2 GB variant. 64-bit.
3. **Graphics, two ways.**
   - Open: **Mesa 26.3.1 Panfrost** built for Android 17.
   - Closed: we went looking for every public 64-bit Mali-G31 Android driver on the internet (spoiler:
     there are very few) and settled on Rockchip's **g15p0**. Its kernel half, **Arm kbase g29p1**, is
     ported to 6.18 here, with a fix for a clock quirk that would have pushed the GPU's bus clock up to
     GPU speed.
   - The memory manager is Arm's own reference gralloc for Mali-G31 (Apache-2.0), speaking the new
     **mapper 5**. A tiny adapter of ours lets the 2024 closed driver still find its old mapper 4, which
     Android 17 no longer serves; both mappers live in one library so they agree on every buffer.
     The closed binary itself is not in this repo: you bring your own copy and a script prepares it.
4. **Android 17 (AOSP, Android TV).** Based on [raspberry-vanilla](https://github.com/raspberry-vanilla)'s
   TV template, whose unmodified build already succeeds here. Our product `aosp_hy450_tv` is 64-bit only
   and low-RAM, runs the mainline 6.18 kernel with an Android config fragment, draws with Mesa Panfrost
   (regenerated as Soong modules next to the Pi drivers) and boots from a USB stick so the eMMC is never
   touched. Device tree and build order: [`mods/android-hy450/`](mods/android-hy450/README.md). Its first
   full build succeeded on 2026-12-02 (after three small fixes); the USB-stick image is ready for the first
   boot on the projector.

Plan, status and dead ends: [`docs/own-os.md`](docs/own-os.md) and [`ROADMAP.md`](ROADMAP.md).

## Hardware notes

- SoC: Allwinner H713 (marked H716), 4× Cortex-A53 up to 1.512 GHz, Mali-G31 MP1 at 700 MHz, 2 GB DDR3.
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
re/              Reverse-engineering scripts and reports, one folder per topic
device-audit/    Read-only scripts we ran on the device (adb)
mods/            Everything that changes the device: apps, Magisk module, kernel modules,
                 GPU driver ports, mainline board profile, OTA tooling,
                 Android 17 device tree (mods/android-hy450)
ROADMAP.md       What's next
SECURITY.md      How to report issues responsibly
```

Not in this repo, on purpose: vendor firmware images, decompiled vendor code, closed GPU binaries,
private signing keys, and anything that identifies our unit.

## Using any of this

Read [`guide/`](guide/) first, starting with the [FAQ](guide/faq.md) and [backup and recovery](guide/backup-and-recovery.md). Seriously. A few rules we follow and you should too:

- **Make a full eMMC backup before changing anything.** It holds your HDCP keys and serial number, and
  nobody can give them back.
- Never switch the A/B slot by hand, never run `fastboot oem lock`, never hand-edit the U-Boot
  environment partitions.
- Only flash images made for this board (`h716m-tuna_p3`). Plenty of "HY450" firmware online is for a
  different chip (H726).
- Test new kernels over FEL into RAM first. The eMMC stays untouched until you decide otherwise.

This is a research project, not a product. There's no installer and no support. If it breaks, you get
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
