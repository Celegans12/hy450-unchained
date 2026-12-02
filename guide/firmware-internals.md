# Firmware internals

How the stock HY450 firmware is put together, from the first instruction the chip runs to the
Android system partitions. This page covers the eMMC layout, the A/B slots, the boot chain, verified
boot (or the lack of it), the Allwinner `IMAGEWTY` image format, the firmware versions we have seen,
and how to tell whether a firmware file you found online is actually for this board.

Everything here was measured on our own unit or read out of verified vendor images. Statements we
could not confirm are marked as guesses. The research notes behind it live in
[`../docs/firmware-deep-dive.md`](../docs/firmware-deep-dive.md) and
[`../re/bootloader/REPORT.md`](../re/bootloader/REPORT.md).

## Contents

- [The hardware in one paragraph](#the-hardware-in-one-paragraph)
- [The eMMC, front to back](#the-emmc-front-to-back)
- [The partition table](#the-partition-table)
- [A/B slots](#ab-slots)
- [The boot chain](#the-boot-chain)
- [U-Boot environment, misc and Reserve0](#u-boot-environment-misc-and-reserve0)
- [boot, vendor_boot, dtbo and super](#boot-vendor_boot-dtbo-and-super)
- [Verified boot: what "locked" means here](#verified-boot-what-locked-means-here)
- [Ways into the bootloader](#ways-into-the-bootloader)
- [The Allwinner IMAGEWTY format](#the-allwinner-imagewty-format)
- [Firmware versions we have seen](#firmware-versions-we-have-seen)
- [Finding the right firmware for your board](#finding-the-right-firmware-for-your-board)
- [Signing keys](#signing-keys)
- [Raw notes and sources](#raw-notes-and-sources)

## The hardware in one paragraph

The HY450 runs an Allwinner chip that the firmware calls `sun50iw12p1` and the box calls "H716M". It
is the H713 family (the chip itself is marked H716). Four Cortex-A53 cores, a Mali-G31 GPU, 2 GB of
DDR3 and a 29 GB eMMC. The CPU is 64-bit, but the stock kernel (5.4.99, a vendor fork with no
published source) and the whole Android 11 userspace run in 32-bit mode. Picture processing is done
by a separate MIPS coprocessor running its own firmware (`display.bin`, a FreeRTOS "TV303" picture
engine), and standby is handled by an AR100 microcontroller. The board name in the firmware is
`h716m-tuna_p3`. Remember that name; it comes back at the end of this page.

## The eMMC, front to back

The eMMC has no separate hardware boot partitions (`mmcblk0boot0/1` don't exist on this unit).
Everything, including the bootloader, sits in the normal user area. The first GPT partition starts at
LBA 73728 (36 MiB). The 36 MiB before it is not empty space; it holds the parts of the firmware that
the partition table doesn't describe:

| Offset | Size | Content |
|---|---|---|
| `0x0` – `0x1200` | 4.5 KiB | Protective MBR + GPT (26 entries) |
| `0x2000` – `0xA000` | 32 KiB | boot0, copy 1 |
| `0x20000` – `0x28000` | 32 KiB | boot0, copy 2 (identical) |
| `0x600000` – `0x60E000` | 56 KiB | **Secure storage**: HDCP 1.4 and 2.2 keys, their hashes, Wi-Fi/BLE data, the serial number |
| `0xBF7000` – `0xBF9400` | 9 KiB | `sdmmc_arg`: eMMC tuning results and test patterns |
| `0xC00000` – `0xD30000` | 1.2 MiB | sunxi-package (U-Boot and friends), backup copy |
| `0x1004000` – `0x1134000` | 1.2 MiB | sunxi-package, primary copy (identical) |
| `0x12A6000` | 1 MiB | "boot param" area, all zeros |
| `0x1400000` – `0x1401200` | 4.5 KiB | A copy of the MBR + GPT (we think it is the flasher's MBR slot) |
| everything else | | zeros |

There are no gaps between the GPT partitions and nothing stale was found in the head: no old
bootloader copies, no logs. The device-unique bytes outside secure storage are the DRAM scan results
inside boot0, the eMMC tuning data and the random GPT GUIDs.

The secure storage area is the most valuable 56 KiB on the device. It is **not** the partition called
`private` (which is empty); it is raw eMMC at `0x600000`, unencrypted. It holds six items, each stored
twice: `hdcpkey`, `hdcpkeyV14_hash`, `hdcpkeyV22`, `hdcpkeyV22_hash`, `wifiBleDatas` and `snum`. There
is no Widevine keybox and there are no attestation keys, which is why Widevine L1 is impossible on this
unit regardless of software. See [backup-and-recovery.md](backup-and-recovery.md) for why this matters.

## The partition table

Read from the device with `ls -l /dev/block/by-name` and `/sys/block/mmcblk0/*/start|size`. Sector size
is 512 bytes. "Start" is the offset from the beginning of the eMMC.

| # | Name | Start LBA | Start | Size | What it holds |
|---|---|---|---|---|---|
| p1 | `bootloader_a` | 73728 | 36 MiB | 32 MiB | FAT "boot-resource": boot logo, MIPS picture database (`database.TSE`), panel init data |
| p2 | `bootloader_b` | 139264 | 68 MiB | 32 MiB | Same, slot B |
| p3 | `env_a` | 204800 | 100 MiB | 256 KiB | U-Boot environment, slot A (only the first 128 KiB are used) |
| p4 | `env_b` | 205312 | 100.25 MiB | 256 KiB | U-Boot environment, slot B |
| p5 | `boot_a` | 205824 | 100.5 MiB | 64 MiB | Kernel + generic ramdisk (boot header v3) |
| p6 | `boot_b` | 336896 | 164.5 MiB | 64 MiB | Same, slot B |
| p7 | `vendor_boot_a` | 467968 | 228.5 MiB | 32 MiB | Vendor ramdisk, kernel command line, DTB |
| p8 | `vendor_boot_b` | 533504 | 260.5 MiB | 32 MiB | Same, slot B |
| p9 | `super` | 599040 | 292.5 MiB | 2 GiB | Dynamic partitions: `system`, `vendor`, `product` |
| p10 | `misc` | 4793344 | 2340.5 MiB | 16 MiB | Boot commands and the A/B control block (`BCAB`) |
| p11 | `vbmeta_a` | 4826112 | 2356.5 MiB | 128 KiB | AVB top-level metadata, slot A |
| p12 | `vbmeta_b` | 4826368 | 2356.6 MiB | 128 KiB | Same, slot B |
| p13 | `vbmeta_system_a` | 4826624 | | 64 KiB | AVB chain for `system` |
| p14 | `vbmeta_system_b` | 4826752 | | 64 KiB | |
| p15 | `vbmeta_vendor_a` | 4826880 | | 64 KiB | AVB chain for `vendor` |
| p16 | `vbmeta_vendor_b` | 4827008 | | 64 KiB | |
| p17 | `frp` | 4827136 | 2357 MiB | 512 KiB | Factory reset protection; its last byte also gates `fastboot flashing unlock` |
| p18 | `empty` | 4828160 | 2357.5 MiB | 15 MiB | Unknown. The name suggests a spacer (guess) |
| p19 | `metadata` | 4858880 | 2372.5 MiB | 16 MiB | Android metadata (encryption, Virtual A/B snapshot state) |
| p20 | `private` | 4891648 | 2388.5 MiB | 16 MiB | Empty on our unit, despite the name |
| p21 | `dtbo_a` | 4924416 | 2404.5 MiB | 2 MiB | Device tree overlays |
| p22 | `dtbo_b` | 4928512 | 2406.5 MiB | 2 MiB | Same, slot B |
| p23 | `media_data` | 4932608 | 2408.5 MiB | 272 MiB | FAT, mounted as `/oem`: vendor config, keylayouts, audio and picture settings |
| p24 | `Reserve0_a` | 5489664 | 2680.5 MiB | 16 MiB | FAT: `panel_config.ini`, projector mode and other user state |
| p25 | `Reserve0_b` | 5522432 | 2696.5 MiB | 16 MiB | Same, slot B |
| p26 | `userdata` (also `UDISK`) | 5555200 | 2712.5 MiB | 26.7 GiB | `/data` |

A few things jump out:

- Everything before `userdata` adds up to 2712.5 MiB. That is why our full backup is a single
  2713 MiB image plus the backup GPT at the end of the disk.
- `userdata` and `UDISK` are two names for the same partition, p26.
- The bootloader itself (boot0 and U-Boot) is **not** in any partition and **not** A/B. Only its
  resources (`bootloader_a/b`), its environment (`env_a/b`) and the panel data (`Reserve0_a/b`) are.
- `media_data` (`/oem`) is a single, unslotted FAT partition that init reads at boot. On stock firmware
  it is world-writable, which is a root hole in its own right (see [`../docs/security.md`](../docs/security.md)).

## A/B slots

The HY450 is an A/B device with Virtual A/B on top. The U-Boot environment lists the slotted
partitions explicitly:

```
ab_partition_list = bootloader,env,boot,vendor_boot,dtbo,vbmeta,vbmeta_system,vbmeta_vendor,Reserve0
```

`system`, `vendor` and `product` live inside `super` and are slotted logically (`system_a`, `system_b`
and so on in the LP metadata).

Out of the factory, slot A is active and **every `_b` partition is zero**. Not "an older copy", not
"the same as A": zeros. No bootable kernel, no environment, no panel configuration. This is the
reason behind our first safety rule. Switching to slot B by hand on a factory unit means asking
U-Boot to boot nothing with no settings, and the panel has no idea how to drive itself without its
`Reserve0` data.

Slot selection uses the standard Android `bootloader_control` struct (magic `BCAB`) in `misc`, at
offset 2052, protected by a CRC. On our unit, before we touched anything, it read:

| Slot | Priority | Tries remaining | Successful |
|---|---|---|---|
| a | 15 | 1 | 1 |
| b | 15 | 7 | 0 |

We confirmed in the U-Boot code that `android_ab_select` really uses these counters: while a slot
is not marked successful, every boot attempt decrements `tries` and writes it back; at zero the slot
is marked unbootable and U-Boot boots the other one. (An earlier public write-up said this U-Boot has
no try counters. For our U-Boot that is wrong.) The FloForge HY350 Max write-up reports the same thing
from the outside: after a failed update, 4 to 6 power cuts about 30 seconds apart bring the old slot
back with data intact.

The fallback has limits, and we will keep repeating them:

- A build that hangs without rebooting needs a manual power cycle per try.
- A build that boots far enough to be marked successful, but breaks Wi-Fi or ADB, gets no fallback.
- After a Virtual A/B update is marked successful, the snapshots merge and the old slot's dynamic
  partitions are reclaimed. From then on, "the old slot" is no longer a complete system.
- boot0 and U-Boot sit outside the A/B scheme entirely.

Our unit has since been moved between slots several times, always by a complete, validated OTA that
filled every slot partition, including `env` and `Reserve0`. At the time of writing it runs from
slot B. See [custom-ota.md](custom-ota.md).

## The boot chain

```
BROM (mask ROM in the SoC)
  └─ boot0  (eGON.BT0, eMMC 0x2000 / 0x20000, runs from SRAM at 0x104000)
       ├─ DRAM init (DDR3, 792 MHz, auto-scans size: 2048 MB on ours)
       └─ sunxi-package  (eMMC 0x1004000, backup 0xC00000)
            ├─ ATF BL31        (secure monitor, v1.0 debug build, 2024-05-22)
            ├─ SCP / AR100     (standby controller firmware, projector-tv303-android11-v1.3-x)
            ├─ OP-TEE          (trusted OS, Nov 2023)
            ├─ DTB             (U-Boot's own device tree)
            └─ U-Boot 2018.05  (Thumb-2, loaded at 0x4a000000)
                 ├─ reads env_<slot>, misc (BCAB) → picks slot
                 ├─ loads display.bin into the MIPS picture coprocessor
                 ├─ shows the logo from bootloader_<slot>
                 ├─ applies dtbo overlays
                 └─ boots boot_<slot> + vendor_boot_<slot>
                      └─ Linux 5.4.99 (32-bit) → Android 11 init → super (system/vendor/product)
```

**BROM.** The boot ROM inside the chip. We have not studied it (there is nothing to read without
special tools). What matters to us: it loads boot0 from the eMMC, and when told to (or when it finds
nothing bootable) it enters **FEL**, Allwinner's USB recovery mode, which shows up on a PC as USB
`1f3a:efe8`. The community reports the chip ID in FEL as 0x1860 (one H713 project reports 0x1855;
read your own with `sunxi-fel version`).

**boot0** is a 32 KiB `eGON.BT0` image with no TOC0 wrapper. Its job is to initialise DRAM and load
the next stage. Details we confirmed in the bytes:

- The checksum is a plain sum32 over all words, computed with the checksum field (+0x0C) set to the
  stamp `0x5F0A6C39` first.
- DRAM parameters sit at offset 0x38. The copy on the eMMC differs from the factory file in exactly
  nine bytes: the DRAM auto-scan results (including the 2048 MB size) and the checksum. boot0
  writes its findings back into itself.
- After DRAM init it accepts one key on the serial console: `2` enters FEL, `d` enables debug output.
  An RTC magic value (`0x5aa5a55a`) also sends it to FEL.
- It checks the sunxi-package (magic and sum32) with up to four tries, falling back to the second
  copy.
- The boot0 code is identical between the Feb and July firmware.

**The sunxi-package** is a 1,245,184-byte container (magic `0x89119800`, stamped sum32 over
0x130000 bytes) with five items:

| Item | Offset | Size | What |
|---|---|---|---|
| u-boot | 0x800 | 0x9c000 | U-Boot 2018.05, own "uboot" header with sum32 at +0x0C |
| monitor | 0x9c800 | 0x1020c | ARM Trusted Firmware BL31 v1.0, a debug build, 2024-05-22 |
| scp | 0xacc00 | 0x2b004 | AR100 firmware, `projector-tv303-android11-v1.3-3` (July) |
| optee | 0xd8000 | 0x43380 | OP-TEE 3.7, Nov 2023 |
| dtb | 0x11b400 | 0x12000 | U-Boot's device tree |

The AR100 is why "off" isn't really off. When you power down, the main cores stop but the AR100 keeps
watching for an IR power code, CEC and the power key. The IR wake table comes from the device tree
(19 address/code pairs on ours).

**U-Boot** picks the slot, loads the picture engine firmware, draws the logo, assembles the kernel
command line and boots. It knows sunxi fastboot, the Allwinner USB burn protocol (`efex`), a USB-stick
auto-update routine and a factory reset triggered from the IR remote. We cover those in
[Ways into the bootloader](#ways-into-the-bootloader), because some of them are traps.

The Feb and July U-Boots (2018.05-00020 and -00024) share the same 92-entry command table, monitor,
OP-TEE and boot0 code. The July one loads the MIPS picture database from `/oem` first, ships a rebuilt
SCP (v1.3-2 to v1.3-3) and adds a device tree node for an alternative accelerometer (lsm6dsv).

## U-Boot environment, misc and Reserve0

**env_a / env_b.** The U-Boot environment is not redundant. `ENV_SIZE` is 0x20000 (128 KiB) inside a
256 KiB partition; the rest is ignored. The layout:

```
[0:4]      CRC32 (zlib/IEEE), little-endian, over bytes [4:0x20000]
[4]        0x00 (a flag byte, included in the CRC)
[5:...]    key=value strings, NUL-separated, ending in a double NUL, zero padded
```

Our [`envtool.py`](../re/bootloader/envtool.py) reproduces the factory `env.fex` and the device's
`env_a` byte for byte, so we know the format is right. The interesting variables: `bootdelay=0`,
`slot_suffix`, the `ab_partition_list` shown above, and `android_trust_chain` (when it's absent, the
kernel gets `trustchain=false`). The env also carries a bit of user state.

Knowing the format is not permission to edit it on the device. A bad CRC or a missing variable leaves
U-Boot with defaults that may not match this board, and there is no second copy to fall back on. We
only ever change the env as `env.fex` inside a complete OTA. More in
[backup-and-recovery.md](backup-and-recovery.md).

**misc** holds the Android bootloader message (the command field accepts `efex`, `sysrecovery`,
`recovery`, `bootloader` and `uboot`) and the `BCAB` A/B control block. Never edit `BCAB` without
recomputing its CRC.

**Reserve0_a / Reserve0_b** is a small FAT image. It holds `panel_config.ini` (panel timing, ProjectID
0x0030, 1920×1080 dual-LVDS at 143 MHz, 60 Hz) and user state such as the projector mode
(`prj_mode`, the brightness level), colour temperature, mirror mode and CEC settings. The FloForge
write-up adds that the `bootloader` FAT holds panel init data too (`gamma.tbl`, `LogoRegData`); lose
it and you get a black screen. When we build an OTA we always put **our current** `env` and
`Reserve0` in it, so user settings survive the slot switch.

**bootloader_a / bootloader_b** is the "boot-resource" FAT: boot logo, `mips/database.TSE` (the
picture engine's tuning database) and the panel init files. Curiously, the July build ships an older
`database.TSE` (2024-09-12) than the Feb build (2024-10-25).

## boot, vendor_boot, dtbo and super

**boot** uses boot image header v3. It carries the kernel (an uncompressed ARM Image) and the generic
ramdisk (13.7 MB). There is no `init_boot` partition on this Android 11 device, so Magisk patches
`boot`. The kernel has its config built in (5,318 lines) and `CONFIG_IKHEADERS`, which is how we build
our own kernel modules without vendor source. Module signing is off; MODVERSIONS is on.

The vendor ships a full debug build of the July kernel (`vmlinux.fex`, a bzip2 tar inside the
factory image) with 233,008 symbols and DWARF debug info. That one file made most of our kernel
work possible.

**vendor_boot** carries the vendor ramdisk (with the kernel modules that load early, such as
the Cedar video engine driver), the DTB and, importantly, the kernel command line in its 2048-byte
header field. Two lines in there matter:

- `androidboot.selinux=permissive`. Yes, the vendor ships SELinux permissive from the bootloader
  command line. We measured it: the device really runs permissive, and several vendor services
  (sound, picture, the composer) depend on that. Our own OTA keeps it for now.
- `androidboot.dtbo_idx=0,1,2` selects the overlays.

**dtbo** holds three overlays. All three are Allwinner demo templates that add dummy properties
(`soc_type1="dtbo_test1"` and friends) and change no real hardware. U-Boot applies overlays after
checking only the magic, the entry count and the index. No hash, no signature. That makes the dtbo a
cheap place for device tree fixes, as long as it ships in a validated OTA.

**super** is 2 GiB of dynamic partitions with one group, `sb` (2,139,095,040 bytes), holding
`system`, `vendor` and `product`. Each is ext4 with dm-verity (SHA-1 hash tree). One detail that cost
us an afternoon: dm-verity SHA-1 digests are padded to 32 bytes when the root is computed. The device
has `ro.virtual_ab.enabled=true`, so updates write copy-on-write snapshots into `/data` and merge them
after a successful boot (about 1.1 GB of COW for a full system update on ours). The vendor's payloads
use no postinstall step.

## Verified boot: what "locked" means here

Short version: the device says it is locked, and nothing checks.

- **Secure boot is off.** `toc0` and `toc1` are 8-byte placeholders, and U-Boot reads the SID secure
  bit as 0. The device tree has no `burn_secure_mode`.
- **AVB is not enforced.** In non-secure mode, U-Boot's verify function only checks that a vbmeta
  partition exists, passes `vbmeta.digest` and `device_state=locked` to the kernel, and returns
  success. It does not hash or verify `boot` or `vendor_boot`. The green/yellow/orange/red boot
  states only exist in secure mode.
- "locked" is shown because a secure-storage flag (`fastboot_status_flag`) is absent. It is cosmetic.
- Fastboot's permission check allows everything while the secure bit is 0. **Flashing is not blocked
  by "locked".** Only `fastboot flashing unlock` is gated, by the last byte of `frp`.
- A modified boot0 or U-Boot also boots, as long as its three sum32 values are stamped correctly
  (boot0 at +0x0C, the U-Boot sub-header at +0x0C, the package `add_sum`). Allwinner's own `burnboot`
  recomputes them.

Two outside observations agree. The androidpctv image ships a Magisk-patched `boot` whose hash no
longer matches the vbmeta descriptor, and people boot it. Our own Magisk boot images boot too.

What *is* checked: Android itself verifies `system`, `vendor` and `product` through dm-verity against
`vbmeta_system` and `vbmeta_vendor`, which the vendor signed with its own RSA-2048 key. So you can't
change files on those partitions without re-signing the chain. That is why everything we change lives
in `boot` (Magisk) or `/data`.

A warning for owners of other H713 projectors: the XDA H713 thread reports that some later board
revisions have secure boot fused (`secure_type=1`). On those, an unsigned boot0 is rejected and the
community can't reflash or recover them. Ours is not fused. Never try to find out what happens when
you fuse one. Secure boot fuses are one-way.

## Ways into the bootloader

| Path | How | What you get | Notes |
|---|---|---|---|
| Fastboot | `adb reboot bootloader` | sunxi fastboot over USB | Needs a USB A-to-A cable. Flashing works despite "locked". |
| USB burn (efex) | `adb reboot efex` | PhoenixSuit / PhoenixUSBPro mode | Full image flashing. May wipe secure storage. |
| FEL | Hold the reset pinhole near the HDMI port while connecting USB, then power | BROM USB mode, `1f3a:efe8` | Works even with a broken eMMC. Needs FEL tools that know this SoC (xfel, or patched sunxi-tools). |
| U-Boot prompt | `adb reboot uboot`, or hold `s` on the serial console at power-on | U-Boot shell | Without a serial adapter this just looks like a hang. Power-cycle to leave. |
| Serial console | UART0 on PH0 (TX) / PH1 (RX), 115200 | Logs, U-Boot shell, `2` in boot0 for FEL | We haven't located the pads on our board yet. |
| USB-stick auto-update | FAT32 stick with `update/auto_update.txt` and `update/update.img`, plug in power | Full reflash from the stick | Runs on a **normal boot**. Untested on ours. See below. |
| IR factory reset | 3× HOME or VOL+ on the remote within 3 s of power-on | **Wipes /data** | A trap, not a feature. See [backup-and-recovery.md](backup-and-recovery.md). |

The reboot reasons map to RTC codes that U-Boot reads on the next start:

| `reboot` argument | RTC code | U-Boot action |
|---|---|---|
| `efex` | 0x5a | USB burn mode |
| `recovery` | 0x5c | recovery |
| `sysrecovery` | 0x5d | sysrecovery |
| `bootloader` | 0x5f | fastboot |
| `uboot` | 0x60 | stop at the prompt |
| `debug`, `boot-resignature`, `usb-recovery` | 0x59, 0x5b, 0x5e | defined in the kernel, not acted on by U-Boot as far as we can see |

About the USB stick: U-Boot's own device tree has `/soc/udisk_update` with `auto_update = <1>`, and on
a normal boot U-Boot looks for `update/auto_update.txt` (then `scripts/auto_update.txt`) on a USB
stick and runs it. The vendor's own update instructions use exactly this: an `update/` folder with
`auto_update.txt` containing `sunxi_flash write update/update.img firmware`. That is good news (a
no-cable recovery path as long as U-Boot runs) and bad news (anyone with a USB stick and physical
access can reflash the device). Whether a full `firmware` write preserves secure storage is
**unknown**. The device tree has `eraseflag=1`, which on Allwinner usually means "wipe data, keep
keys", but we have not verified it.

There is an anti-rollback check on that path, and it's weaker than people say: U-Boot compares the
image's `VERSION` item with a `firmware_version` key in secure storage using `strcmp`. Only an
**identical** version is refused; older images pass. Our secure storage didn't even have a
`firmware_version` item.

The fastboot command set includes `flash` for `boot0`, `uboot`, `sunxi-package`, `toc0` and `mbr`.
U-Boot also has commands named `pst` (read or erase secure storage), `sunxi_flash`, `efex`,
`factory_test` and `key_test`. We found no backdoor code in U-Boot itself, which on this device
counts as a pleasant surprise.

## The Allwinner IMAGEWTY format

Full factory images for Allwinner devices come as one big file starting with the magic `IMAGEWTY`.
It's a simple container: a 1 KiB header, then a 1 KiB descriptor per entry, then the data. The
androidpctv HY450 image is header version 0x415 with 53 entries. Each entry has a main type, a
subtype, a file name, stored and original sizes and an offset. Our `awimg_list.py` lists and
extracts them, and `lp_extract.py` then pulls `system`, `vendor` and `product` out of the super image
(see [tools.md](tools.md)).

Entries you will meet in an HY450 image:

| Entry | What it is |
|---|---|
| `boot0_nand.fex`, `boot0_sdcard.fex` | boot0 (the eMMC uses the `sdcard` variant) |
| `boot_package.fex` / `u-boot.fex` | The sunxi-package |
| `toc0.fex`, `toc1.fex` | 8-byte placeholders (no secure boot) |
| `env.fex` | Factory U-Boot environment (a good template for slot B) |
| `Reserve0.fex` | Factory panel data |
| `boot-resource.fex` | Contents of the `bootloader` FAT |
| `boot.fex`, `vendor_boot.fex`, `dtbo.fex`, `vbmeta*.fex` | The A/B partitions |
| `super.fex` | Sparse super image with system, vendor, product |
| `sys_partition.fex` | The partition layout used by the flasher |
| `sys_config.fex`, `sunxi.fex` | Board config and the kernel DTB |
| `vmlinux.fex` | bzip2 tar with the debug kernel (a gift for reverse engineers) |
| `V<name>.fex` | Per-partition checksums (sum32 of little-endian words) |

The `V*.fex` files bite people who repack images. The FloForge write-up notes that the name is case
sensitive (`Vmediadata.fex` vs `vmediadata.fex`) and that PhoenixUSBPro fails with error 0x164 on a
wrong checksum. well0nez's `awimg.py` (from magcubic-root) can extract, replace and repack while
fixing those checksums; uictorius/imagewty-tool is the suggestion when imgRePacker chokes on 0x403
headers.

OTA files are a different format: standard Android A/B update zips (`payload.bin` plus metadata), with
one Allwinner twist, a `custom` partition that carries bootloader files. That's covered in
[custom-ota.md](custom-ota.md).

## Firmware versions we have seen

Build names follow the pattern `Projector.YYYYMMDD.HHMMSS`. All H713 builds we have found keep the
same Android security patch level, **2022-02-05**, and that level is genuine: fixes from May 2022
onwards are missing.

| Build | Where we saw it | Kernel | U-Boot | Launcher | Notes |
|---|---|---|---|---|---|
| SpectraOS build of 2024-11-16 | 4PDA, posted as a USB-burn IMG | ? | ? | SpectraOS | Older than any build we ran. Not downloaded. |
| `Projector.20250227.112138` | Our unit, factory | 5.4.99-00038 | 2018.05-00020 (Feb 27 2025) | SpectraOS | Our verified full backup is of this build. |
| 20250523 incremental OTA | Vendor update server, offered on our unit | 5.4.99-00046 | 2018.05-00024 | | 24 MB incremental, includes a bootloader update. Rebuilt and analysed on the PC, never installed. See [custom-ota.md](custom-ota.md). |
| `Projector.20250731.195040` | androidpctv full image ("HY450 H726"), also an XDA MediaFire re-upload | 5.4.99-00047 (#539) | 2018.05-00024 (Jul 31 2025) | MagcubicOS | Newest HY450 build we know of. The base of everything we run now. |

Notes on these:

- We verified the July image's `system`, `vendor` and `product` against the vendor-signed vbmeta
  chain. They are genuine vendor builds. The `boot.fex` in the androidpctv image is Magisk-patched
  (that is their "added root access"); we rebuilt the original boot from Magisk's backup copy and its
  digest matches the vendor's signed descriptor exactly.
- The May OTA and the July build report the same U-Boot version number, 00024. We have only
  examined the July U-Boot closely, so whether the May one is byte-identical is open.
- Feb to July changes we checked include a newer kernel, MagcubicOS replacing SpectraOS, a slightly
  wider `/oem` copy script, an older picture database and a CloseDialog app that gained microphone
  and internet access plus a hard-coded DeepSeek key. The backdoors are byte-identical in both. The
  full diff is in [`../re/febjuly/`](../re/febjuly/).
- A 4PDA user mentions a "June 2025 OTA" after which projection settings stopped opening. We never
  saw a June build; it may be the May OTA under another name (guess).
- Sibling H713 builds exist up to **projector.20250922** (HY300 Pro+, a different board, see below).
  Magcubic's 2025–2026 work is all on the H726 / Android 14 platform. We found no H713 / Android 11
  build for the HY450 newer than 20250731.

## Finding the right firmware for your board

Two rules:

1. **Same chip is not enough.** You need the same board.
2. **Ignore the label on the download.** Read the build properties inside the image.

The labels online are a mess. The androidpctv file "Magcubic HY450 Allwinner H726" is, despite its
name, an H713 image for exactly our board. Their "HY350 MAX H713" is the opposite: an H726 image with
an H713 label. The "HY450 Max" images on the XDA MediaFire folder are H726 / Android 14. So we stopped
reading labels and started reading props.

What to check in an image (the `build.prop` files in `system`/`vendor`, the DTB, or `getprop` on a
running unit):

| Property | Our HY450 | Wrong family (H726) | Wrong board, same chip |
|---|---|---|---|
| Device / board | `h716m-tuna_p3` | `adt3` device, platform `hermes` | e.g. `h713_tuna_p3` (HY300 Pro+), `h713m_tuna_p3` (other OEM) |
| `ro.hardware` | `sun50iw12p1` | `sun50iw15` | `sun50iw12p1` |
| Platform name | `ares` | `hermes` | `ares` |
| Android | 11, SDK 30, kernel 32-bit 5.4.99 | 14, Magisk patches `init_boot` | 11 |
| Panel (DT / `panel_config.ini`) | ProjectID 0x0030, 1920×1080 | | e.g. ProjectID 0x34, 1280×720 (HY300 Pro+) |
| DRAM (boot0) | 2 GiB, DDR3 792 MHz | | 1 GiB, 624 MHz on several siblings |

Careful with "adt3": our firmware also *pretends* to be a Google ADT-3 in its fingerprint for Play
certification, so the fingerprint alone proves nothing. Look at the board name.

Why the board matters even on the same chip: we diffed the HY300 Pro+ build projector.20250922 against
ours. It has a 720p panel, a different panel power pin, a different fan tach pin, a DC focus motor and
different DRAM timing. Its boot0, U-Boot (with the DT inside) and `Reserve0` would mis-drive our
1080p panel, and its kernel (00049, another SDK branch) fails our module vermagic. Flash that onto an
HY450 and the best case is a black screen.

The other direction is reassuring. The mainline Linux project for the H713 found that the HY450 is,
electrically, an HY310: identical `display.bin`, TSE files, panel timing, fan, motor, IR and Wi-Fi
pins. The differences are 2 GiB of DRAM instead of 1 GiB and a different accelerometer. That does
**not** make HY310 Android images safe for us (DRAM parameters differ), but it explains why research on
the HY310 transfers so well.

## Signing keys

| What | Key | Consequence |
|---|---|---|
| Boot chain (boot0, U-Boot) | None. Secure boot is off; only sum32 checksums | Anyone with write access can replace the bootloader |
| `boot`, `vendor_boot` | Hash in vbmeta, **not checked** by U-Boot | Patched boot images (Magisk) boot fine |
| `vbmeta`, `vbmeta_system`, `vbmeta_vendor` | Vendor's own RSA-2048 key (public key SHA-1 starts `4728165b`) | `system`/`vendor`/`product` can't be modified without re-signing the chain |
| Platform (system apps) | **Public AOSP test key** (`platform.x509.pem`, SHA-256 `C8:A2:E9:BC…2A:B8`) | Anyone can sign an app that runs as the system user |
| OTA updates | **Public AOSP testkey** in `otacerts.zip` (SHA-256 `A4:0D:A8:0A…F5:DC`) | Anyone can sign a firmware update the device accepts. And the updater fetched it over plain HTTP. |
| OP-TEE trusted apps | Vendor's own RSA-2048 key, not the OP-TEE default | No trusted-app loading hole |

The two AOSP test keys are the private keys that ship in every AOSP source tree as
`build/target/product/security/`. They are meant for development builds. On a retail device they mean
the signature check is a formality. We used that ourselves (our Guard app is "system" thanks to it),
and then closed it: our unit now trusts only our own OTA key. How and why is in
[custom-ota.md](custom-ota.md).

The firmware and kernel were built by a user called `hotack` on a host called
`dell-PowerEdge-R750`, per the kernel version string. Make of the name what you will; the security
page does.

## Raw notes and sources

- Wiki pages: [`../docs/firmware-deep-dive.md`](../docs/firmware-deep-dive.md),
  [`../docs/device.md`](../docs/device.md), [`../docs/vendor-firmware.md`](../docs/vendor-firmware.md),
  [`../docs/backup.md`](../docs/backup.md), [`../docs/custom-firmware.md`](../docs/custom-firmware.md),
  [`../docs/community-4pda.md`](../docs/community-4pda.md), [`../docs/log.md`](../docs/log.md)
- Bootloader study (boot0, package, env, A/B, boot modes, burnboot, the three corrections):
  [`../re/bootloader/REPORT.md`](../re/bootloader/REPORT.md), scripts `boot0.py`, `pkg.py`,
  `envtool.py`, `envcrc.py` in the same folder
- eMMC head map and dtbo analysis: [`../re/emmc/REPORT.md`](../re/emmc/REPORT.md)
- Secure world (BL31, OP-TEE, AR100): [`../re/secure/REPORT.md`](../re/secure/REPORT.md)
- Feb vs July diff: [`../re/febjuly/`](../re/febjuly/); HY300 Pro+ 20250922 diff:
  [`../re/h713sep/`](../re/h713sep/); H726 builds: [`../re/newfw/REPORT.md`](../re/newfw/REPORT.md)
- Partition hashing on the device: [`../device-audit/hash-parts.sh`](../device-audit/hash-parts.sh),
  [`../device-audit/parts.sh`](../device-audit/parts.sh)
- Outside sources: FloForge "HY350 Max CleanRom" (A/B fallback in practice, `V*.fex` checksums),
  well0nez/magcubic-root (`awimg.py`, USB-stick flashing), well0nez/allwinner-h713-linux (HY310
  comparison), XDA thread 4744020 (fused boards, FEL), YuujiLab/HY300-H713-Research (anti-rollback,
  fastboot unlock)
