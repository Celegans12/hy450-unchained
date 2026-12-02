# Backup and recovery

Before you change anything on an HY450, copy the whole eMMC somewhere safe. It holds the HDCP keys,
the serial number and the panel calibration, and nobody can give those back to you. This page explains
what is irreplaceable, how we made and verified our backup without root or a cable, what we can do
when things go wrong, and the handful of actions that turn this projector into a paperweight, with
the reason behind each one.

## Contents

- [What you can lose](#what-you-can-lose)
- [How we made our backup](#how-we-made-our-backup)
- [How we verified it](#how-we-verified-it)
- [What is in it](#what-is-in-it)
- [State backups after changes](#state-backups-after-changes)
- [Recovery options](#recovery-options)
- [The dangerous list](#the-dangerous-list)
- [A short checklist](#a-short-checklist)
- [Raw notes and sources](#raw-notes-and-sources)

## What you can lose

Most of the eMMC can be recreated from a factory image: the bootloader, the kernel, Android itself.
A small part cannot. On the HY450 the irreplaceable data lives in three places:

| Where | What | Why it can't be replaced |
|---|---|---|
| Secure storage, raw eMMC `0x600000`–`0x60E000` | HDCP 1.4 key, HDCP 2.2 key, their hashes, the serial number (`snum`), Wi-Fi/BLE data | Unique per unit, written at the factory. HDCP keys are what lets the HDMI input accept protected sources. No firmware image contains *your* keys. |
| `Reserve0_a` (and `_b` once filled) | `panel_config.ini`, projector mode, colour temperature, mirror and CEC settings | Panel data and user state. Without it the panel may not be driven correctly. |
| `media_data` (`/oem`) | Vendor config, keylayouts, picture database overrides, audio settings, accelerometer calibration (`gsensor_data`) | Some of this is per-unit calibration written after the factory flash. |

A few more device-unique bytes sit elsewhere (the DRAM scan results inside boot0, the eMMC tuning
data at `0xBF7000`, the GPT GUIDs), but those are regenerated or harmless if lost, as far as we can
tell.

The trap is that a "full factory flash" with PhoenixSuit or a USB stick rewrites far more than people
expect. It may well wipe secure storage. We have not tested whether the Allwinner burn tools preserve
it on this unit, and we'd rather find out from someone else's projector. Until then, assume a full
flash costs you your HDCP keys unless you have them backed up.

## How we made our backup

The method is embarrassing for the vendor, not for us: on stock firmware `/dev/block/mmcblk0` (the
whole eMMC) is mode `0666`. Any app, and the ADB shell, can read it. No root needed, no cable needed.
We did it over ADB on Wi-Fi in about eight minutes.

What we did:

1. Enabled developer options (Settings → About → click "Device model" five times → ADB toggle) and
   connected with `adb connect <projector-ip>:5555`.
2. Hashed every partition **on the device**, straight from the whole-disk node, so the hashes come from
   the source and not from a copy. That's [`../device-audit/hash-parts.sh`](../device-audit/hash-parts.sh):
   for each name in `/dev/block/by-name`, it reads the start and size from
   `/sys/block/mmcblk0/<part>/start|size` and pipes that range of `mmcblk0` into `sha256sum`.
3. Streamed the first 2713 MiB of `mmcblk0` to the PC. That covers the GPT, the boot0 copies, secure
   storage, both bootloader packages and every partition up to `userdata`, which starts at 2712.5 MiB.
4. Copied the last 34 sectors of the disk separately: the backup GPT.
5. Split the head image into one file per partition on the PC
   (`split-backup.ps1`, using the offsets from the partition table) and hashed each one.

We did **not** back up `userdata`. It's personal data and apps, it's 26.7 GiB, and the factory reset
that would destroy it also recreates it.

If you are doing this yourself, the badbox-h713-projector project adds two good habits: compress the
`dd` stream in resumable chunks (they use 256 MB gzip pieces), and compare on-device hashes against the
image. probonopd's deshittify project suggests checking the secure-storage identity region before any
write, which is the same idea from the other side.

Once we had root, we also locked `mmcblk0` down to `0660`. The backup method above stops working after
that. That is the point.

## How we verified it

Two independent checks, both passed:

1. **Device vs PC.** The SHA-256 of each of the 25 partition images on the PC matched the hash computed
   on the device (`SHA256SUMS-device.txt` and `SHA256SUMS-pc.txt` are identical).
2. **Vendor vs us.** The vendor's incremental OTA (20250523) lists the hash it expects for each source
   partition before patching. Our `boot`, `vendor_boot`, `dtbo`, `vbmeta*`, `system`, `vendor` and
   `product` images matched those expected hashes. So the backup is byte-exact stock, confirmed by
   the vendor's own numbers.

The second check is the stronger one. Hashing on the device only proves the copy matches what was on
the disk. Matching the vendor's source hashes proves the disk itself was untouched factory firmware
when we read it.

We don't publish the hashes. A few of the partitions contain unit-specific data, and a hash of a small
partition is close enough to an identifier that we'd rather not.

## What is in it

| File | Content |
|---|---|
| `emmc-head-2713MiB.img` | The first 2713 MiB of the eMMC: GPT, boot0 ×2, secure storage, eMMC tuning data, sunxi-package ×2, GPT copy, and every partition except `userdata` |
| `gpt-backup-tail.bin` | The last 34 sectors (backup GPT) |
| `partitions/*.img` | 25 per-partition images cut from the head image |
| `SHA256SUMS-device.txt`, `SHA256SUMS-pc.txt` | The two hash lists, identical |

The parts of the head that must survive any recovery, in order of how upset you'd be:

1. Secure storage at `0x600000`–`0x60E000`
2. The GPT (plus the tail copy)
3. boot0 at `0x2000` and `0x20000`
4. The sunxi-package at `0xC00000` and `0x1004000`
5. The GPT copy at `0x1400000`
6. `sdmmc_arg` (eMMC tuning data; probably regenerated, but we'd keep it)
7. `0x12A6000` left as zeros

Plus `Reserve0_a` and `media_data` among the partitions. The layout of all of these is explained in
[firmware-internals.md](firmware-internals.md).

Store the backup in at least two places. We nagged ourselves about this in the wiki for a reason: a
backup on the same laptop you're flashing from is half a backup.

## State backups after changes

The 30 November backup is the master copy and never gets modified. After each major change we take a
smaller "state" backup of the partitions that actually changed, with
[`../device-audit/state-backup.sh`](../device-audit/state-backup.sh). It runs on the device as root,
reads (only reads) these with `dd` into `/data/local/tmp/bk`:

`boot_a/b`, `vendor_boot_a/b`, `dtbo_a/b`, `vbmeta_a/b`, `env_a/b`, `Reserve0_a/b`,
`bootloader_a/b`, `misc`, `media_data`

It also tars our module's config (`/data/adb/hy450` and the module itself) and our audio and picture
overrides (`/data/vendor/hy450`, `tvconfig`), saves `getprop`, `/proc/cmdline` and `uname -a`, and
writes a `SHA256SUMS`. We pull the folder, check it with `sha256sum -c`, and delete it from the device.
The one from 2 December (after our OTA v3, running from slot B) is 21 files and 582 MB.

Our private OTA signing key is backed up separately, offline. Lose it and the device will refuse every
future OTA we build, because it now trusts only that key. That's a reason to back the key up, not a
reason to keep trusting the test key.

## Recovery options

From most to least convenient. Most of these need a **USB A-to-A cable**. An A-to-C cable to a PC's
USB-C port will not work: the projector's port and the PC are both hosts. We ordered a USB 2.0 A-to-A
cable; until it arrived, our only safety net was the A/B fallback.

### 1. The A/B fallback (no cable)

Covered in detail in [firmware-internals.md](firmware-internals.md#ab-slots). After an OTA switches
slots, the new slot gets 7 tries. A boot that never reaches "boot successful" uses one, and at zero
U-Boot goes back to the old slot. Each try needs the device to reboot, or you to cut the power. The
FloForge HY350 Max write-up reports 4–6 power cuts about 30 s apart bring the old slot back with
data intact.

What it doesn't cover: a build that boots but breaks Wi-Fi or ADB (it counts as successful), the
bootloader (not A/B), and anything after the Virtual A/B snapshot merge.

### 2. Fastboot (cable)

`adb reboot bootloader` gets you into sunxi fastboot. Flashing works even though the device reports
"locked" (see [firmware-internals.md](firmware-internals.md#verified-boot-what-locked-means-here)).
Restoring a partition from our backup would be:

```
fastboot flash boot_a partitions/boot_a.img
```

Two community lessons from probonopd's deshittify project: restore `boot` with `fastboot flash boot_a`
(a raw FEL or `dd` write of boot "lands on disk but never runs", in their experience), and never put a
timeout on `fastboot flash`. We have not run this path on our unit yet.

### 3. Writing from a running system

On stock firmware `mmcblk0` is writable by anyone, so in principle you can `dd` a partition image back
at its sector offset. We list it because it exists, not because we recommend it. A wrong offset
corrupts the GPT or something worse, and there is no undo. We never used it.

### 4. USB burn mode (cable)

`adb reboot efex` puts the device into Allwinner's USB burn mode for PhoenixSuit or PhoenixUSBPro.
The community recommends PhoenixUSBPro v4 over PhoenixSuit (better error messages; PhoenixSuit 1.19
failed for one user), USB 2.0 cables, and patience: it sits at 33–40 % for a while, which is normal.
This writes a full IMAGEWTY image, bootloader included, and wipes data. It may wipe secure storage.

### 5. FEL (cable, works with a broken eMMC)

FEL is the boot ROM's USB mode, so it works even when boot0 is gone. On the HY310 / L018 the community
method is:

1. Hold the reset pinhole near the HDMI port.
2. Connect the USB A-to-A cable.
3. Plug in power.
4. Release after about 3 s.

The device appears as `1f3a:efe8`. Unplug the 5 V USB power first, or the board stays half-powered.
Stock sunxi-tools doesn't know this SoC (ID 0x1860); use xfel or the patched sunxi-tools from
shift/sun50iw12p1-research. From FEL you can load U-Boot into RAM, expose the eMMC as a USB disk
(`ums`) and read or write it from the PC. well0nez's read-only `u-boot-h713-probe.bin` does exactly
that and is the safest full-backup route if your `mmcblk0` is locked. Kill `udisks`/`devmon` first, or
they auto-mount ext4 partitions read-write in the middle of your dump.

Don't use FEL helpers built for other boards as-is: YuujiLab's fes1 carries 1 GB DRAM parameters,
ours has 2 GB. Build fes1 from your own boot0.

On our unit, the pinhole or `reboot efex` are the only ways in. The "press Vol+ on the remote for FEL"
tip that circulates for other H713 units does something very different here (see below).

### 6. USB stick (no cable)

U-Boot runs `update/auto_update.txt` from a FAT32 USB stick on a normal boot. The documented recipe:
put `sunxi_flash write update/update.img firmware` in `update/auto_update.txt`, the IMAGEWTY image at
`update/update.img` (all lowercase), insert the stick, plug in power without pressing the power button,
watch the green progress bar, and remove the stick afterwards or it flashes again on the next boot.

This is a full reflash, with the same unknown about secure storage as PhoenixSuit. Anti-rollback is a
plain equality check: only the *same* version is refused, older ones pass. Untested on ours.

### 7. Serial console

UART0 is on PH0 (TX) and PH1 (RX) at 115200 baud. From there you can stop U-Boot (hold `s` at
power-on; with `bootdelay=0` three of them must already be buffered) and get a shell with fastboot and
`sunxi_flash`, or press `2` during boot0 for FEL. This is the strongest rescue path and costs nothing
in firmware risk. We have not found the pads on our board yet; the YuujiLab photos show a GND/RX/TX row
below the USB-A port on their (different) board, which is a hint, not a promise.

## The dangerous list

Each of these has a reason. Read the reason; it tells you which variations are also dangerous.

### Switching to slot B by hand

**Don't:** `fastboot set_active b`, editing `misc`, or anything else that makes U-Boot pick slot B when
slot B hasn't been filled by an update.

**Why:** out of the factory, every `_b` partition is zeros. That includes `env_b` (no environment,
no CRC), `Reserve0_b` (no panel configuration) and `bootloader_b` (no logo, no picture database, no
panel init). U-Boot would try to boot an empty kernel with default settings for a panel it has no data
for. The A/B fallback might save you, after it has burnt through the tries, or it might not if the
empty slot confuses something earlier.

**The safe way:** only a complete, validated OTA may switch slots, one that fills every slotted
partition including `env` and `Reserve0`. That's what we do. The device now runs from slot B, and it
got there that way.

### `fastboot oem lock`

**Don't**, ever.

**Why:** it wipes data and puts the bootloader into a locked state. Today "locked" is cosmetic because
secure boot is off. Nobody has documented what Allwinner's lock does to fastboot flashing afterwards on
this U-Boot, and unlocking is gated by the FRP partition and secure-storage flags
(`fastboot_status_flag`, `device_unlock`). You'd be trading a working recovery path for a gamble.
Nothing you want requires it.

### Hand-editing env_a / env_b

**Don't** write to the env partitions on the device, not with `dd`, not with `fw_setenv`, not with the
vendor's `tvserver` `setEnv` call.

**Why:** the environment has a CRC32 over 128 KiB, and it is not redundant. There is no second copy to
fall back on. A bad CRC means U-Boot uses built-in defaults, which may not have the right
`slot_suffix`, `ab_partition_list`, `bootcmd` or panel settings for this board. We know the format
well enough to rebuild the factory env byte for byte with `envtool.py`, and we *still* only change
the env as `env.fex` inside a full OTA, where it lands on the inactive slot and the A/B fallback covers
a mistake.

### HOME or VOL+ three times at power-on

**Don't** press HOME or VOL+ on the remote repeatedly while the projector is starting.

**Why:** U-Boot's own device tree enables `ir_boot_recovery` with `ir_work_mode=3`,
`ir_press_times=3` and `ir_detect_time=3000`. Three presses of HOME or VOL+ within 3 seconds at power-on
make U-Boot write "boot factory and wipe data" to `misc`. The unit factory-resets and **wipes
`/data`**: Magisk, our module's settings, our Guard app, your apps, everything. The keys are HOME and
VOL+ on the `fd02` and `ff00` remotes, plus codes on a few other remote addresses.

Two pieces of community advice trigger exactly this on our unit: "spam Vol+ at power-on to get FEL"
(true on some H713 builds, on ours there is no IR-to-FEL path at all) and the 4PDA tip "spam Home to
fix a misbehaving launcher". If your launcher misbehaves, reboot from the power menu and keep your
hands off the remote until it's up.

Related: the stock firmware also has a factory remote layout (`customer_ir_3412.kl`) that maps
`PRJ_FACTORY_RESET` and `PRJ_CLR_DATA`, so any IR blaster sending NEC address `0x3412` can wipe the
device. Our hardening module comments those keys out of the keylayouts.

### Reading /sys/class/prj/bl_duty

**Don't** `cat` or write `/sys/class/prj/bl_duty` on stock firmware.

**Why:** the vendor's projector-control driver looks up a backlight list that is empty on the HY450
(the stock device tree defines no backlights). Reading or writing `bl_duty` dereferences a NULL
pointer, and the kernel runs with `panic_on_oops=1`, so the projector reboots. Merely *reading* a file
reboots the device. The node is mode `0777`, so any app can do it. Tips that say "echo a value to
`bl_duty` to dim the LED" come from the HY350 Max (H726), where it apparently works; on the HY310 and
on ours it reboots.

Our kernel module `hy450fix.ko` replaces the handlers: with no valid backlight it returns `ENODEV`, and
the device keeps running. We verified that on the unit. Without the module, stay away. Its neighbours
`blid` and `fanid` accept any index and lead to an out-of-bounds kernel write via `speedlevel` (root
only), which `hy450fix` also range-checks.

### More things we never do

| Action | Why |
|---|---|
| Write secure-boot fuses, `burn_secure_mode`, toc0/sboot images | Secure boot is one-way. A fused SoC refuses an unsigned bootloader forever. |
| `pst` erase, secure-storage writes, tvserver key setters, `factorySet{DDR,Panel}` | That's where the HDCP keys and serial live. |
| Hand-edit boot0 DRAM parameters | Wrong DRAM timings mean nothing runs, not even U-Boot. FEL is the only way back. |
| Burn boot0 or U-Boot without FEL or UART ready | They're not A/B. A bad burn has no fallback. |
| Write to `0x12A6000` | The bootloader's boot-param area; `burnboot` zeroes it and we leave it at that. |
| Edit `BCAB` in `misc` without its CRC | U-Boot rejects or misreads the A/B state. |
| Write `dtbo_a` by hand | A malformed overlay ("merge fdt fail") can leave the slot unbootable. Ship it in a validated OTA, where the fallback covers it. |
| Flash images for other boards | See [firmware-internals.md](firmware-internals.md#finding-the-right-firmware-for-your-board). Check for `h716m-tuna_p3`. |
| Cut the fan (`com.htc.set_fan_power` broadcast, motor no-limit commands, `CameraGpio`) | There is no temperature sensor in the fan loop; the fan-stall watchdog is the only protection, and the focus motor can be driven past its end stop. |
| Swap the fan and IR sensor connectors while cleaning | A 4PDA user killed IR power-on and USB that way. Label the plugs. |

`fan2power=0` used to be on our "never" list. It turned out to be the vendor's own screen-off path: the
screensaver uses it to switch lamp and fan off, and the driver pauses the fan-stall watchdog while it
is off. We moved it off the list, but we still leave it to the framework rather than writing it
ourselves.

## A short checklist

1. Full eMMC backup, hashed on the device and on the PC. Two copies, two places.
2. Note your build (`getprop ro.build.display.id`) and board (`h716m-tuna_p3`).
3. Get a USB A-to-A cable before anything that touches the bootloader.
4. Hands off the remote during power-on.
5. Leave `env`, `misc`, `bl_duty` and the slot selection alone.
6. Change partitions only through a complete OTA you validated on the PC first
   ([custom-ota.md](custom-ota.md)).
7. Take a state backup after each change.

## Raw notes and sources

- Wiki: [`../docs/backup.md`](../docs/backup.md), [`../docs/root.md`](../docs/root.md),
  [`../docs/device.md`](../docs/device.md), [`../docs/firmware-deep-dive.md`](../docs/firmware-deep-dive.md)
  (the "Never" list), [`../docs/community-4pda.md`](../docs/community-4pda.md) (IR factory wipe, FEL
  tips, recovery lessons), [`../docs/vendor-driver-source.md`](../docs/vendor-driver-source.md)
  (`bl_duty`, fan watchdog), [`../docs/log.md`](../docs/log.md)
- eMMC head map and "must preserve" list: [`../re/emmc/REPORT.md`](../re/emmc/REPORT.md)
- Bootloader corrections (USB-stick update, IR factory wipe, anti-rollback):
  [`../re/bootloader/REPORT.md`](../re/bootloader/REPORT.md)
- Scripts: [`../device-audit/hash-parts.sh`](../device-audit/hash-parts.sh),
  [`../device-audit/parts.sh`](../device-audit/parts.sh),
  [`../device-audit/state-backup.sh`](../device-audit/state-backup.sh),
  [`../device-audit/prj-fix-test.sh`](../device-audit/prj-fix-test.sh); the hot-fix module in
  [`../mods/kernel/hy450fix/`](../mods/kernel/hy450fix/)
- Community: 4PDA topic 1102310 (FEL pinhole, PhoenixUSBPro, connector mix-up), XDA thread 4744020
  (FEL tools, `bl_duty` on HY310 vs HY350 Max, fused boards), well0nez/magcubic-root (FEL steps,
  USB-stick flash), probonopd/china-android-tv-deshittify (fastboot restore lessons, udisks),
  florentineprinzessinzusachsen/badbox-h713-projector (chunked `dd`, on-device hashing),
  YuujiLab/HY300-H713-Research (UART, fes1), FloForge HY350 Max CleanRom (A/B fallback by power cuts)
