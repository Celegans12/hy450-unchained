# Rooting the HY450

We rooted our HY450 with official Magisk (v31.1) on 2026-11-30, without a USB cable and without
fastboot: we built our own full OTA update containing a Magisk-patched boot image and let the device's
own updater install it. That only works because the device trusted the public AOSP test key for
updates. This page explains why root is easy on this device (too easy), the options we considered,
exactly what we did, and what to watch out for.

Before anything else: the stock firmware already ships three ways to be root (see
[security-findings.md](security-findings.md#1-root-backdoors)). What we wanted was root we control,
through a known tool, with the vendor's backdoors removed afterwards.

## Contents

- [Before you start](#before-you-start)
- [Why root is possible at all](#why-root-is-possible-at-all)
- [The options](#the-options)
- [What we did: Magisk through our own OTA](#what-we-did-magisk-through-our-own-ota)
- [Magisk on this TV build: quirks](#magisk-on-this-tv-build-quirks)
- [After root: closing the doors behind us](#after-root-closing-the-doors-behind-us)
- [Recovery paths](#recovery-paths)
- [Undoing root](#undoing-root)
- [Raw notes and sources](#raw-notes-and-sources)

## Before you start

- **Full eMMC backup first.** Ours took about 8 minutes over Wi-Fi by reading `/dev/block/mmcblk0`,
  which is world-readable on stock firmware: the first 2713 MiB (everything before `userdata`), the
  backup GPT, and all 25 partitions, each verified with SHA-256 against a hash computed on the device.
  The area at `0x600000` holds the HDCP keys and serial number and cannot be recreated. See
  [`../docs/backup.md`](../docs/backup.md).
- **Never switch the A/B slot by hand.** Only a complete OTA that fills every partition of the target
  slot, `env` and `Reserve0` included, may switch slots.
- **Never run `fastboot oem lock`.**
- **Never hand-edit `env_a`/`env_b`.**
- **Only flash images for board `h716m-tuna_p3`.** Check the image's own build properties, not the file
  name or the download page's label. (The androidpctv image labelled "HY450 H726" is in fact our board
  and our exact July build. Several images labelled "H713" are really H726.)
- **Don't press HOME or VOL+ on the remote during power-on.** Three presses within 3 seconds make U-Boot
  factory-reset the unit and wipe `/data`, which removes Magisk and everything you installed. The
  community tip "spam Vol+ at power-on for FEL mode" does exactly this on our unit.

## Why root is possible at all

Four facts about this device, all confirmed in code or on the device:

| Fact | Consequence |
|---|---|
| Secure boot is off (placeholder `toc0`/`toc1`, SID secure bit 0) | A modified boot0 or U-Boot would boot, given correct checksums |
| AVB is not enforced: U-Boot checks that `vbmeta` exists, reports `locked`, and checks nothing else | A modified boot image boots. "Locked" is cosmetic |
| Fastboot allows flashing while the secure bit is 0, despite reporting "locked" | Flashing a patched boot over USB works without unlocking |
| `update_engine` verifies OTAs against the **public AOSP test key** | Anyone can build an OTA this device installs |

The last one is the one we used. The first two are why it's safe to change only the boot image: the
system, vendor and product images stay vendor-signed and verified.

## The options

| # | Route | Needs | Risk | Notes |
|---|---|---|---|---|
| A | **Magisk-patched boot via our own signed OTA** (what we did) | ADB, a system-uid helper app, a PC to build the OTA | Low to medium | No cable. Bootloader gets re-burned by the vendor's OTA step (see below) |
| B | Magisk-patched boot via `fastboot flash boot_a` | USB A-to-A cable | Low | The community route on sibling H713 units (HY310, L018, HY300 Pro+). No bricks reported. `fastboot boot` (test without flashing) is unconfirmed on Allwinner |
| C | Full flash of a pre-rooted image (USB stick or PhoenixSuit) | Cable or USB stick | High | Rewrites the bootloader, wipes data. Whether it keeps the HDCP keys and serial is unknown. Not recommended |
| D | Root ADB by planting properties in `/oem/customer.prop` | Write access to `/oem` (any app, on stock) | Medium | Community trick. Gives root ADB, not a root manager. It's also an attack path, which we close afterwards |
| E | The vendor's `wifi` su | Nothing | n/a | `wifi 0 id` gives uid 0, but without `CAP_DAC_OVERRIDE`, so it can't open partitions or app data. Unmanaged root that any app can use. We removed it |

We had planned route B and were waiting for a USB A-to-A cable (an A-to-C cable doesn't work for this).
Route A turned up while we were building our own OTAs for other reasons, and it needed no cable.

A note on route B from the community: sources disagree about Magisk's "patch vbmeta" option; one turns
it on, the others use defaults. We used defaults (no vbmeta patch, no recovery mode) and it worked.

## What we did: Magisk through our own OTA

The groundwork took most of a day; the root itself was one OTA. In order:

### 1. A helper app that can talk to `update_engine`

There is no `update_engine_client` binary on the device, but the `UpdateEngine` binder service is there,
and a system-uid app may call it. HY450 Guard (signed with the public platform test key, so it runs as the
system user without root) got an OTA installer: a receiver that hands a zip to `update_engine`. The
receiver requires the `DUMP` permission, so only the ADB shell can trigger it. See
[defanging-stock-firmware.md](defanging-stock-firmware.md#level-1-hy450-guard-no-root).

### 2. A payload generator and a validator

[`gen_payload.py`](../mods/firmware/gen_payload.py) builds a full A/B payload (replace operations only),
with the dynamic partition group and virtual A/B snapshot settings the vendor's payloads use, signed with
whatever key we give it. We validate every build two ways before it goes near the device:

- AOSP's `paycheck.py` must pass with the right key and fail with a wrong one;
- a PC-side apply must reproduce every partition byte-identical to its source.

Both caught real bugs in our generator early on.

### 3. Learning the vendor's OTA rules the hard way

Our first OTAs were rejected, each time safely, with the device left on its old slot:

- An OTA without Allwinner's `custom` partition fails after `update_engine` has written and verified
  everything: the vendor's custom install step is mandatory.
- A custom zip padded with zeros after its end record is "Invalid file". The vendor pads inside the zip
  comment instead ([`make-custom-zip.py`](../mods/firmware/make-custom-zip.py) checks this).
- A custom zip with only the environment fails: the step insists on `u-boot.fex` and `boot0_sdcard.fex`
  and **burns them on every OTA**. Boot0 and U-Boot are not A/B.

So every OTA re-burns the bootloader. We chose to ship the vendor's own July 2025 bootloader, the one
the vendor's OTA would have installed anyway
([`make-custom-zip-july.py`](../mods/firmware/make-custom-zip-july.py)). That was the riskiest decision
in the whole project, because a bad burn would need FEL or a serial console to recover.

### 4. A first real OTA: stock July firmware (v1c)

Before adding Magisk we installed a pure stock OTA: the vendor's July 2025 system, plus our own
`env`/`Reserve0` (they hold user settings), plus the July bootloader. It went to slot B, booted in 89
seconds, and the snapshot merge completed. This proved the whole chain without changing anything we
didn't understand.

### 5. Patch the boot image on the device, with official Magisk

We needed the exact stock July boot image. The androidpctv full image for our board ships a
Magisk-patched boot; we reconstructed the original from it
([`unmagisk_boot.py`](../mods/firmware/unmagisk_boot.py)) and proved it byte-exact: its salted AVB digest
equals the one in the vendor-signed `vbmeta`.

Then we patched it with official Magisk v31.1 (APK from topjohnwu's GitHub releases, signer and hash
checked), **on the projector itself**, using Magisk's own `boot_patch.sh` with `KEEPVERITY=true`,
`KEEPFORCEENCRYPT=true`, no vbmeta flag and no recovery mode
([`magisk-patch-on-device.sh`](../mods/firmware/magisk-patch-on-device.sh)). The script only writes a new
image file in `/data/local/tmp`; it touches no partition. Magisk detected `metadata` as its pre-init
partition. The kernel is unchanged; only Magisk's ramdisk entries were added.

### 6. OTA v2: July + Magisk

Same as v1c with the Magisk boot image, built by [`build-v2.sh`](../mods/firmware/build-v2.sh), signed
with the test key (the device still trusted only that), validated, and applied through Guard. It went to
slot A (each OTA goes to the inactive slot, so they ping-pong). The device booted in 52 seconds with
`magiskd` running.

### 7. Finish the Magisk setup

The Magisk app showed "Requires additional setup". We pressed OK, it rebooted, and `su` appeared.

That's root. The rest of this page is about the quirks and about closing the door we came in through.

## Magisk on this TV build: quirks

- **ADB `su` was refused instantly** ("request rejected (2000)") with no prompt on screen. The TV build
  of the Magisk app showed no ADB or auto-response options at first. We later granted root to the shell
  in Magisk's Superuser list, after which `su -c` from ADB works.
- **Installing modules before that**: through the Magisk app (Modules, install from storage). The
  Android file picker on this TV build ignores `adb shell input tap` for file selection; D-pad key
  events (`KEYCODE_DPAD_DOWN` a few times, then `KEYCODE_DPAD_CENTER`) select the file, or you use the
  remote.
- **A factory reset removes it.** Magisk lives in the boot image, but its app, the modules and their
  settings live in `/data`. See the IR wipe warning above.

## After root: closing the doors behind us

Root via a test-key OTA means anyone else could do the same. So the first module we installed, the
hardening module ([`../mods/hardening-module`](../mods/hardening-module)), does three things that matter
here:

- **Replaces `otacerts.zip` with our own certificate.** From then on, `update_engine` only accepts OTAs
  signed with our private RSA-4096 key. The test key, and therefore everyone else, is out. Every OTA we
  build since (our rollback package, OTA v3) is signed with our key.
- **Stubs the vendor's root backdoors**: the `wifi` su, `qw`, `systemmixservice`, the root copy scripts
  and `dbgserver`.
- **Makes `/oem` read-only** (option `oem_ro`), which closes route D for everyone, including apps.

We also removed the `/data/app` copy StoreOS had installed of itself while we were busy.

What root doesn't fix: SELinux is still permissive (enforcing would break vendor services; work in
progress), and the platform is still signed with the test key, so anyone can still build a system-user
app. See [security-findings.md](security-findings.md#what-is-still-open).

## Recovery paths

What exists if a future change goes wrong, from gentlest to most drastic:

| Path | How | State |
|---|---|---|
| A/B fallback | U-Boot decrements a try counter (7 tries) for a new slot until it boots successfully, then falls back to the old slot | Confirmed in U-Boot code; not yet exercised by a real failure |
| Magisk module removal | Remove the module or a flag file, reboot | Used regularly |
| Another OTA | A full OTA signed with our key, through Guard | Used three times (v1c, v2, v3) |
| Fastboot | `adb reboot bootloader`, then USB A-to-A cable | Needs the cable (we don't have one yet) |
| FEL | `adb reboot efex`, or the reset pinhole near HDMI while connecting power; USB ID `1f3a:efe8` | Needs the cable; there is no IR route to FEL on our unit |
| USB-stick reflash | U-Boot runs `update/auto_update.txt` from a stick at power-on | Present; whether it keeps the HDCP keys is unknown |
| Serial console | UART0 on PH0/PH1 at 115200; hold `s` at power-on to stop U-Boot | Pads not located yet |

Limits of the A/B fallback: a system that hangs without rebooting needs a manual power cycle per try,
and a build that boots but breaks Wi-Fi or ADB counts as successful, so there's no automatic way back
from that. After a successful boot the virtual A/B snapshot merges and the old slot's system partitions
are reclaimed. Keep ADB over Wi-Fi and Guard in every build you install.

## Undoing root

- **Keep root, drop our changes**: remove the hardening module in the Magisk app and reboot. The vendor
  backdoors and the test-key OTA trust come back with it.
- **Remove Magisk**: build and install a full OTA with the stock boot image (we keep the reconstructed
  original), signed with our key while the module is active, or with the test key after removing it.
  Install it through Guard like any other. We haven't needed to do this yet.
- **Going back to the vendor's own firmware** without our env and settings means a full image flash
  (route C above), which rewrites the bootloader and may or may not preserve the keys. Don't, unless you
  have the backup and a cable.

## Raw notes and sources

- [`../docs/root.md`](../docs/root.md): the original root plan and the comparable-unit research. Note that
  it predates what we actually did; this page and the next two reflect what happened.
- [`../docs/custom-firmware.md`](../docs/custom-firmware.md): the OTA approach, every install attempt,
  OTA v1c and v2, the Magisk setup.
- [`../docs/backup.md`](../docs/backup.md) and [`../re/emmc/REPORT.md`](../re/emmc/REPORT.md): the backup and what must be preserved.
- [`../re/bootloader/REPORT.md`](../re/bootloader/REPORT.md): secure boot, AVB, fastboot, A/B counters, the IR wipe and the USB-stick path.
- [`../docs/vendor-firmware.md`](../docs/vendor-firmware.md): identifying the androidpctv image as our board.
- [`../docs/community-4pda.md`](../docs/community-4pda.md): community root and recovery reports (HY310, HY300 Pro+, XDA, 4PDA).
- [`../docs/log.md`](../docs/log.md): dated entries for 2026-11-30.
- Scripts: [`../mods/firmware`](../mods/firmware), [`../mods/guard`](../mods/guard).
