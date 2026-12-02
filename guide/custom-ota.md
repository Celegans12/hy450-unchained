# Custom OTA updates

The HY450 trusted any firmware update signed with Google's public AOSP test key. We used that hole to
install our own updates without a cable, and then closed it behind us: the device now accepts only
updates signed with our own key. This page covers how the stock updater verifies an update, what the
vendor's 2025-05-23 update actually changed, how we built and installed OTA v0 to v3 (including the
three times the device politely refused), and what is in the v3 plan.

## Contents

- [Why the test keys were a problem](#why-the-test-keys-were-a-problem)
- [How the updater verifies an update](#how-the-updater-verifies-an-update)
- [The Allwinner twist: custom.zip](#the-allwinner-twist-customzip)
- [The vendor update, 20250227 to 20250523](#the-vendor-update-20250227-to-20250523)
- [Design rules for our OTAs](#design-rules-for-our-otas)
- [Building a payload](#building-a-payload)
- [The road to v3](#the-road-to-v3)
- [OTA v3](#ota-v3)
- [Our own signing key](#our-own-signing-key)
- [The v3 plan, beyond the OTA](#the-v3-plan-beyond-the-ota)
- [Lessons](#lessons)
- [Raw notes and sources](#raw-notes-and-sources)

## Why the test keys were a problem

Every AOSP source tree contains a set of signing keys under `build/target/product/security/`. They
are there so developers can build a working image without generating their own. They are public, in
the most literal sense: anyone can download the private halves. Google's own documentation tells
vendors to replace them before shipping.

The HY450 ships with two of them in active use:

| Key | Used for | What an attacker gets |
|---|---|---|
| `platform` (SHA-256 `C8:A2:E9:BC…2A:B8`) | Signing system apps | Any app signed with it runs as the system user. No root needed. |
| `testkey` (SHA-256 `A4:0D:A8:0A…F5:DC`) | The only certificate in `/system/etc/security/otacerts.zip` | Any firmware update signed with it installs. |

And then it gets worse. The stock updater fetched updates over **plain HTTP** from the vendor's
update server. So anyone who could see the projector's traffic (a compromised router, someone on the
same Wi-Fi, an ISP) could answer an update check with a firmware of their choice, signed with a key
they downloaded from Google, and the device would install it. The vendor's app store adds another path
on top: its server can silently install and launch apps, and its own self-update is signed with the
same public platform key.

We used both keys ourselves before we closed the door. Our Guard app is a system app because we
signed it with the platform test key; it needs no root. Our first OTAs were signed with the testkey.
That's the honest version of this story: the hole is real, and we walked through it.

## How the updater verifies an update

The HY450 is a standard Android 11 A/B device with Virtual A/B, and the core of the update path is
AOSP's `update_engine`:

- An update zip contains `payload.bin` (a manifest plus data blobs), `payload_properties.txt` and
  metadata.
- `update_engine` checks the payload signature against the certificates in `otacerts.zip`. There is no
  separate `update-payload-key.pub.pem` on this device, so `otacerts.zip` is the only trust anchor.
- The payload hash covers the header, the manifest and the data blobs. It **excludes** the metadata
  signature block. (Our first generator got the range wrong. AOSP's `paycheck.py` caught it.)
- For incremental updates, every source partition must match the hash the payload expects before
  anything is patched.
- Each target partition is written to the inactive slot and hash-checked after writing. The dynamic
  partitions go into copy-on-write snapshots in `/data`.
- After the next boot is marked successful, the snapshots merge and the update is permanent.

There is no `update_engine_client` binary on the device, but the `android.os.UpdateEngineService`
binder service is there. Any app running as system can call `UpdateEngine.applyPayload`. So that's
what our Guard app does: its `OtaReceiver` takes the path of a zip and hands the payload to
`update_engine`:

```
am broadcast -n org.hy450.guard/.OtaReceiver -a org.hy450.guard.APPLY_OTA \
   --es zip /data/local/tmp/update.zip
```

The sender needs the `DUMP` permission, which in practice means an ADB shell.

The vendor's own updaters (`com.htc.htcotaupdate`, plus a second one with the charming name
`android.rockchip.update.service` on an Allwinner device, plus `com.softwinner.update`) are all
disabled on our unit. The FloForge HY350 Max write-up lists the quirks of the vendor's "local update"
UI (metadata stored uncompressed and first in the zip, `ota-property-files` must point at the payload,
metadata signature required). Our Guard path doesn't go through that UI and doesn't hit them.

## The Allwinner twist: custom.zip

This is the part that cost us three attempts. Allwinner adds its own step after `update_engine` has
written and verified every partition: `CustomInstallRunnerAction`. The payload contains a partition
called `custom`, which `update_engine` writes out as `/data/ota_package/custom.zip`. Allwinner's code
(`UpdateCustom.cpp` / `BurnCustomPartition.cpp` in their recovery sources) then processes it entry by
entry:

| Entry in custom.zip | Where it goes |
|---|---|
| `boot0_nand.fex`, `boot0_sdcard.fex` | burnboot: eMMC boot area, `0x20000` then `0x2000` |
| `u-boot.fex` (the sunxi-package) | burnboot: `0xC00000` then `0x1004000` |
| `toc0.fex`, `toc1.fex` | 8-byte placeholders |
| `env.fex` | `env_<target slot>` |
| `Reserve0.fex` | `Reserve0_<target slot>` |
| `boot-resource.fex` | `bootloader_<target slot>` |

burnboot recomputes the boot0 and package checksums, writes the backup copy first and the primary
second, then zeroes 1 MiB at `0x12A6000`. It does not keep the DRAM scan values in boot0; boot0 scans
again on the next boot, and in practice that has been fine.

What we learned, one rejection at a time:

1. **Every OTA must contain a `custom` partition.** Without it the action fails ("custom.zip: No such
   file") and the whole update is rejected.
2. **No bytes after the zip's end-of-central-directory record.** We padded the zip to 4 KiB with zeros
   after the EOCD; `libziparchive` called it "Invalid file". The vendor pads *inside the zip comment*
   (4017 zeros in theirs). Our `make-custom-zip.py` does the same and asserts the EOCD ends at EOF.
3. **`u-boot.fex` and `boot0_sdcard.fex` are mandatory.** With an env-only custom.zip the action
   logged "update uboot failed!" and rejected the update. In other words, the vendor's update path
   **re-burns the bootloader on every OTA**, A/B or not.

Each failed attempt cost about four minutes and left the device on the old slot, unharmed. The
rejection happens after `update_engine` wrote the inactive slot but before the slot switch, so it is
a safe failure. That's worth knowing if you build your own.

Point 3 forced a decision, since the bootloader is not A/B and a bad burn needs FEL to recover. We
extracted the exact bootloader running on the device from our backup (`boot0` 32,768 bytes, identical
at both offsets; sunxi-package 1,245,184 bytes, U-Boot 2018.05-00020) and had two options: re-burn
the identical Feb bootloader, or burn the vendor's July bootloader (00024), which is what the vendor's
own update would do and what the July kernel was built against. We went with July.

## The vendor update, 20250227 to 20250523

Before building anything we took apart the update the vendor was offering:
`h716m-HY450-en-public-202502271129-202505231209.zip`, 24 MB, from the vendor's update server. The
changelog says "update settings, Optimize trapezoidal correction". We downloaded it, disabled the
updater again, and never installed it.

**How we analysed it.** It's a Virtual A/B incremental (minor version 6), so the patches only make
sense applied to the exact Feb partitions. We built `bspatch` and `puffin` from AOSP android11 source
and applied it to our backup on the PC with our own `apply_payload.py`. Every source partition matched
the update's expected "before" hash, and every rebuilt partition matched the vendor's signed hashes:
`boot`, `vendor_boot`, `dtbo`, `vbmeta*` and the bootloader bundle by SHA-256, `system`, `vendor` and
`product` by dm-verity root against the signed vbmeta. Then we diffed everything: text files directly,
apps and framework decompiled with jadx and diffed, kernel modules and bootloader by strings.

**Scale:**

| Partition | Added / removed / changed files |
|---|---|
| system | 1 / 3 / 160 (119 are recompiled code) |
| vendor | 0 / 0 / 61 (mostly kernel modules rebuilt for the new kernel) |
| product | 3 / 0 / 44 |
| boot | kernel 5.4.99-00038 → 00046 (8 commits) |
| bootloader | U-Boot 2018.05-00020 → 00024, small device-tree changes |

Security patch level: still 2022-02-05. SELinux policy: unchanged.

**What it brings:**

- The advertised feature: a new G-sensor auto-keystone in the framework (`PhoneWindowManager` reads the
  accelerometer at `/sys/devices/platform/prj343x/xyz_data`), better keystone maths in the vendor
  library, a calibration backup to Settings if secure storage fails, and a separate "init angle"
  screen. Most of it lives in `services.jar`, so installing only the new keystone app on old firmware
  gives you part of it.
- Wi-Fi driver source changes with a new latency mode (the Wi-Fi firmware blobs are unchanged).
- Any remote key now wakes the projector from the screensaver.
- Remote fixes: on the `ff00` IR remote the cast buttons become Focus +/-, the BT remote gets HOME and
  a mouse key.
- File manager and Netflix D-pad helper fixes, minor launcher additions.

**What it costs:**

- The vendor app store, StoreOS, goes from v20 to v30: a licence kill switch that sends the Wi-Fi MAC,
  and per-app silent install, silent uninstall and auto-start decided by the server, even with
  auto-update off. All over plain HTTP.
- "All files" storage access (app-op 92, `MANAGE_EXTERNAL_STORAGE`) becomes allowed by default for
  any app that asks.
- A new keycode 321 factory-resets the device immediately, no confirmation. It is mapped on factory
  remote layouts, so a normal remote probably can't send it.
- Google TV phone-remote support removed (`AtvRemoteService.apk` deleted).
- The software video decoders are removed from the codec list; DTS passthrough is commented out.
- The casting app sends more device data at licence activation and keeps its plain-HTTP self-updater.
- `/dev/video0` becomes world read/write.
- New root init services triggered by properties, some of whose scripts don't exist.
- The bootloader gets reflashed.
- No security patches.

Our verdict at the time: a real keystone improvement, paid for with a more capable dropper, weaker
storage privacy and a bootloader flash. We later found the vendor's July build (20250731), which
contains these changes and more, as a full image. That made the May update moot: we built our own
updates from July instead.

## Design rules for our OTAs

We settled on these before building anything, and they held up:

1. **Ship the vendor-signed images unchanged** wherever possible. `system`, `vendor`, `product` and the
   three vbmeta images are signed with the vendor's private AVB key. Changing them means re-signing
   the chain with a key the bootloader has never seen. Not worth it.
2. **Put changes in `boot`** (Magisk, systemless) **or `/data`** (our module, Guard). U-Boot doesn't
   check the boot hash, so a patched boot is fine.
3. **Fill every slot partition**, including `env` and `Reserve0`. An OTA is the only way the device is
   allowed to switch slots, and it has to leave the new slot complete.
4. **Put our current env and Reserve0 in**, not the factory ones, so user settings (projector mode,
   colour temperature, mirror mode, CEC) survive.
5. **Validate on the PC first**: paycheck with the right key and with a wrong key, then apply the
   payload to copies on the PC and compare every partition with its source.
6. **Keep ADB over Wi-Fi and Guard working** in every build. If a build breaks networking, we are
   locked out until the cable arrives.
7. **Bump the timestamp** so `update_engine` accepts the build as newer.

One more, learned from the FloForge write-up: Android caches its package scan in
`/data/system/package_cache`, keyed on the build fingerprint. An OTA that changes apps in `/system` or
`/product` but keeps the fingerprint reuses a stale cache (missing apps, Settings showing up as an
ordinary app). Our builds so far kept the vendor's July fingerprint, which is fine because they don't
change those partitions. Any future build that does must bump it.

## Building a payload

We don't have AOSP's `delta_generator` built, so we wrote our own full-payload generator,
[`gen_payload.py`](../mods/firmware/gen_payload.py):

- Full payloads only (major version 2): every partition is written with `REPLACE` / `REPLACE_XZ`
  operations in 2 MiB chunks. AOSP's `paycheck.py` rejects `ZERO` operations in a full payload (our
  first version used them), so all-zero chunks are just compressed, which costs a few bytes each.
- Signed with RSASSA-PKCS1-v1_5 / SHA-256, payload and metadata both.
- Supports the dynamic partition group (`--dynamic-group sb:2139095040:system,vendor,product`) and the
  `snapshot_enabled` flag for Virtual A/B.

Usage looks like this (paths shortened):

```
gen_payload.py --key ota.pk8 --out out_dir --timestamp <now> \
    --dynamic-group sb:2139095040:system,vendor,product --snapshot \
    boot=boot.img vendor_boot=vendor_boot.img dtbo=dtbo.img \
    vbmeta=vbmeta.img vbmeta_system=vbmeta_system.img vbmeta_vendor=vbmeta_vendor.img \
    bootloader=boot-resource.img env=env.img Reserve0=Reserve0.img custom=custom.zip \
    system=system.img vendor=vendor.img product=product.img
```

Validation is [`validate-v0.sh`](../mods/firmware/validate-v0.sh): AOSP `paycheck.py` (from the
android13 tree) must pass with the right key and fail with a wrong one, and a PC-side apply must
reproduce every partition byte for byte. paycheck needed a small patch to accept the 512-byte
signatures of an RSA-4096 key.

Supporting scripts in [`../mods/firmware/`](../mods/firmware/):

| Script | Job |
|---|---|
| `make-custom-zip.py` | Minimal custom.zip (env only); padding inside the zip comment |
| `make-custom-zip-july.py` | custom.zip mirroring the vendor's layout: July boot0 ×2, July U-Boot package, toc0/toc1, our env and Reserve0 |
| `extract-current-bootloader.py` | Pulls the running boot0 and sunxi-package out of the eMMC backup |
| `unmagisk_boot.py` | Rebuilds the original boot image from a Magisk-patched one |
| `footer2.py` | Re-places the original 704-byte AVB footer on the rebuilt boot |
| `v3-vendor-boot.py` | Edits the vendor_boot command line (and nothing else) |
| `reserve0-diff.py` | Shows which files differ between two Reserve0 images |
| `build-v0.sh` … `build-v3.sh` | One build script per OTA |

Restoring the original July boot was a small puzzle of its own. The androidpctv image only had a
Magisk-patched boot. Magisk keeps the original `init` and a list of added files, so we rebuilt the
ramdisk the way AOSP's `mkbootfs` does (newc cpio, inode numbers from 300000, mtime 0, the trailer's
inode set to "next" and mode 0755, padded to 256 bytes), compressed it with `lz4 -l -12`, and put the
original vbmeta footer back at offset 35717120. The salted digest of the result equals the hash in the
vendor-signed vbmeta. Byte-exact, in other words, which is the only acceptable kind of exact.

## The road to v3

| Build | Contents | Key | Result |
|---|---|---|---|
| **v0** | Exact copy of the running Feb slot A (12 partitions), no custom | AOSP testkey | Validated on the PC, never installed. Later rebuilt as a rollback package. |
| **v1** | July stock: original July boot, vendor-signed July images, July boot-resource, our env/Reserve0; no custom | AOSP testkey | **Rejected safely**: all 12 partitions written and verified on the device, then "custom.zip: No such file". Still on slot A. |
| **v1b** | v1 + custom.zip with only `env.fex`, zero padding after the EOCD | AOSP testkey | **Rejected safely**: "Invalid file". |
| **v1b** (fixed) | Same, padding inside the zip comment | AOSP testkey | **Rejected safely**: "update uboot failed!", custom step needs boot0 and U-Boot. |
| **v1c** | v1 + vendor-style custom.zip with the July bootloader | AOSP testkey | **Installed** 30 Nov, 16:40–16:47, without a cable. `errorCode=0`, booted slot B in 89 s, July build, U-Boot 00024. Snapshot merge took 54 s. |
| **v2** | v1c with boot patched on the device by official Magisk v31.1 | AOSP testkey | **Installed** to slot A the same day; booted in 52 s with Magisk running. |
| **v0** (re-signed) | Feb rollback, with the July bootloader and our env/Reserve0 | Our key | Built and verified as the way back. Not needed so far. |
| **v3** | v2 + edited vendor_boot (`init_on_free=1`) | **Our key** | **Installed** 2 Dec, slot B. |

The A/B ping-pong is visible here: v1c went to slot B, v2 to slot A, v3 to slot B again. Every switch
was done by `update_engine` with a full set of partitions.

After v1c the things that live in `/data` survived the switch: Guard, the disabled vendor packages,
our updated WebView. After v2, the Magisk app needed its "additional setup" (one tap on the
projector), and from then on our hardening module could do its job, which included swapping
`otacerts.zip` for our own certificate. From that moment the device stopped trusting the AOSP testkey,
and every OTA since has had to be signed with our key.

## OTA v3

`build-v3.sh` produces a 688 MB `update.zip` with 13 partitions:

- **July stock** `system`, `vendor`, `product`, `dtbo`, `vbmeta`, `vbmeta_system`, `vbmeta_vendor`,
  unchanged, vendor-signed, dm-verity verified.
- **boot**: the July boot patched by Magisk v31.1 (KEEPVERITY and KEEPFORCEENCRYPT on; the kernel is
  untouched, only Magisk's ramdisk entries are added).
- **vendor_boot**: the July vendor_boot with a new command line. `v3-vendor-boot.py` edits only the
  2048-byte cmdline field in the header (100 bytes change) and **adds `init_on_free=1`**, which makes
  the kernel zero memory pages when they are freed. That limits what leaks through the GPU, video
  decoder and physical-memory bugs this firmware is full of. The stock kernel has the
  `early_init_on_free` handler, so it's a pure command-line change.
- **bootloader**: the July boot-resource, padded to 32 MiB.
- **env**, **Reserve0**: our current copies.
- **custom**: the vendor-style custom.zip, re-burning the identical July boot0 and U-Boot.

The first draft of v3 also dropped `androidboot.selinux=permissive` from the command line. We put it
back before installing: we measured that the device really runs permissive and that sound, picture,
the composer and boot itself produce denials an enforcing policy would turn into failures. Moving to
enforcing needs a policy fix first; that work is staged separately.

Things we deliberately left out of v3: a CPU cap and lower thermal trip (our module does these at
runtime), the GPU driver swap (also done from the module), a custom dtbo (would need re-signing or
verity changes for no gain the module can't provide), and `bootdelay` in the env (only useful with a
serial console we don't have yet).

**Install.** We installed it last, after the module and the kernel hot-fix were proven, so a boot
problem would have one cause. Before installing we measured a baseline and re-checked every input
against the live device (all identical; `Reserve0` differed only in FAT directory timestamps). Then:
Guard → `update_engine`, 100 %, filesystem verify OK, two "burnPartition succeed", `COMPLETE
errorCode=0`, about 3.5 minutes. An early log line, "Opening block device
/data/ota_package/custom.zip: No such file", is harmless; the file is created right after.

Booted slot B in 68 s with `init_on_free=1` on the command line and U-Boot 2018.05-00024. Magisk, the
module, Guard, the hot-fix module, the newer GPU driver and the firewall all carried over. A tiny test
module confirmed the kernel's state: `init_on_alloc=0 init_on_free=1`.

**Cost of `init_on_free`**: nothing we could measure.

| Measurement | Before | After |
|---|---|---|
| SHA-256 of 256 MB (CPU control) | 1.23–1.25 s | 1.24–1.32 s |
| Memory churn, 64 MB × 40 | ≈461 MB/s | ≈469 MB/s |
| VLC cold start | 1199 / 589 / 583 ms | 1183 / 575 / 563 ms |
| Play Store cold start | 1791 / 977 / 1021 ms | 1714 / 1024 / 1007 ms |
| YouTube TV cold start | 1282 / 1148 / 1203 ms | 1403 / 1232 / 1172 ms |
| `boot_progress_enable_screen` | 21.6 s | 20.6 s |

The reason: on 5.4, when `init_on_free` is on, the allocator skips zeroing at allocation time for
pages it knows are already zero. The work moves rather than doubles.

One hiccup: on the first boot after the OTA, `/oem` stayed read-write because our module's remount
failed with `EBUSY`. The next boot was fine. We later traced the likely holder to the accelerometer
driver, which keeps a calibration file on `/oem` open from about 8 s after boot. The module now logs to
its own boot log and retries the remount.

Slot A still holds the previous build (identical except for the vendor_boot command line) as the
fallback.

## Our own signing key

We generated an RSA-4096 key pair for OTA signing. The certificate went into `otacerts.zip` through our
Magisk module, replacing the AOSP testkey, so it's the only key `update_engine` accepts. We verified
that a payload signed with the wrong key fails before anything is written.

The private key never leaves our machine and is not in this repository. Neither are its fingerprints.
If you build your own OTAs for your own unit, generate your own key. Using ours wouldn't work anyway,
and using the AOSP testkey would put the hole right back.

Two consequences worth spelling out:

- **Back up the key offline.** Lose it, and the device rejects every future update you build. You
  would have to restore `otacerts.zip` by other means (root, or the cable) first.
- **The key swap lives in the module.** The certificate is overlaid systemlessly by Magisk. If the
  module is removed or Magisk breaks, the stock `otacerts.zip` with the AOSP testkey comes back (this
  follows from how Magisk overlays work; we have not tested it). A future build could put the
  certificate into `system` itself, at the price of re-signing.

The platform test key is a different story. We still rely on it for Guard and the WebView update, and
it's still trusted for system apps. Replacing it means re-signing every system app in the firmware.
Our module and Guard watch for known-bad packages instead.

## The v3 plan, beyond the OTA

"v3" ended up meaning the whole third round of work, most of which needed no OTA at all. The plan
(written 1 December) ranked firmware-level options by value and risk:

| # | Change | Value | Risk | How | Status |
|---|---|---|---|---|---|
| 1 | Close app-reachable root paths (hotel/replace/dbgserver props, no-op scripts, blocked broadcasts, systemmixservice, physical-memory nodes) | High | Low | Module v1.3 + Guard | Done |
| 2 | Thermal: trip 105 → 90 °C, optional CPU cap | High | Low | Module | Done (trip); cap opt-in |
| 3 | Keystone, lip-sync, picture modes, HDMI auto-switch, sleep timer | High | Low–med | Guard | Done in Guard 2.1 (auto-switch untested) |
| 4 | Remove the sound-trigger stub on TCP 14035 | Med | Low–med | Module | Firewalled |
| 5 | Env edits (`bootdelay`, bootargs) | Med | Low | OTA custom.zip + envtool | Skipped: needs UART to be useful |
| 6 | Hot-fix kernel module (prj bounds checks, `bl_duty`, mmap limits) | Med | Med | Own `.ko` | Done: `hy450fix.ko`, enforcing |
| 7 | vendor_boot cmdline: `init_on_free=1` (and SELinux) | Med | Low–med | OTA | Done: v3 (SELinux kept permissive) |
| 8 | Patched Mali GPU driver | High | Med–high | Own `mali_kbase.ko` | Done: r38p2 + backports, loaded at boot |
| 9 | Find the UART pads | High (safety) | None | Hardware | Open |
| 10 | Patched U-Boot | Low | High | | Avoided |

The candidate list in the plan also covered disabling the leftover vendor updater and factory test app,
a decision on the vendor casting suite (most open ports, about 90 MB of RAM, its own plain-HTTP
updater), unmapping the factory-reset keys, a "network ADB off" toggle, performance checks (animation
scales, read-ahead, zram, the CPU governor, `low_ram`), and a projection control panel. It also had an
"avoid" list that we'd recommend to anyone:

- Android 14 "HY450 Max" / H726 tools and firmware: different board.
- Third-party custom ROMs.
- Tools that rely on loopback ADB or SELinux permissive tricks. Port their logic into a properly signed
  app instead.
- Disabling the keystone service or the launcher without a replacement keystone UI.
- Any env or bootloader edit outside the vendor's custom step.

The details of the module, Guard, the kernel module and the GPU driver are their own story; see
[`../docs/v3-plan.md`](../docs/v3-plan.md) and [`../docs/mods.md`](../docs/mods.md).

## Lessons

- A rejected OTA on this device is a safe failure. Allwinner's custom step runs before the slot
  switch, and every one of our three rejections left the device exactly as it was.
- The custom step burns the bootloader on **every** update. Plan for that; you can't opt out.
- Validate on the PC like you mean it. paycheck caught two generator bugs before the device ever saw
  them.
- After a Virtual A/B merge the old slot is gone. Your rollback is a new OTA, so build it before you
  need it, signed with whatever key the device trusts *now*.
- Close the door you came in through. If your device accepts test-key updates, so does everyone
  else's copy of it.

## Raw notes and sources

- Wiki: [`../docs/custom-firmware.md`](../docs/custom-firmware.md) (OTA v0 to v2, install attempts),
  [`../docs/v3-plan.md`](../docs/v3-plan.md) (plan, v3 build and install, benchmarks),
  [`../docs/ota-20250523.md`](../docs/ota-20250523.md), [`../docs/vendor-firmware.md`](../docs/vendor-firmware.md),
  [`../docs/firmware-deep-dive.md`](../docs/firmware-deep-dive.md) (ranked options),
  [`../docs/security.md`](../docs/security.md) (test keys, plain HTTP), [`../docs/log.md`](../docs/log.md)
- Build tooling: [`../mods/firmware/`](../mods/firmware/) (`gen_payload.py`, `build-v*.sh`,
  `validate-v0.sh`, `verify-v0-ourkey.sh`, `check-rsa4096.sh`, `make-custom-zip*.py`, `v3-vendor-boot.py`)
- Device-side checks: [`../device-audit/check-ota-key.sh`](../device-audit/check-ota-key.sh),
  [`../device-audit/check-platform-key.sh`](../device-audit/check-platform-key.sh),
  [`../device-audit/ota-v3-precheck.sh`](../device-audit/ota-v3-precheck.sh),
  [`../device-audit/ota-v3-verify.sh`](../device-audit/ota-v3-verify.sh),
  [`../device-audit/ota-bench.sh`](../device-audit/ota-bench.sh),
  [`../device-audit/initfree-check.sh`](../device-audit/initfree-check.sh)
- burnboot internals: [`../re/bootloader/REPORT.md`](../re/bootloader/REPORT.md), section 5
- Outside sources: FloForge "HY350 Max CleanRom" (package cache, vendor update UI quirks, A/B fallback),
  AOSP `update_engine` and `paycheck.py`
