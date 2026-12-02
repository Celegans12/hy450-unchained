# HY450 bootloader chain: offline RE (2026-12-01)

[C] = confirmed in bytes or code. [I] = inferred.

Files in this folder:
- Scripts: boot0.py, pkg.py, envcrc.py, envtool.py, annot.py, xref.py, cmds.py, kref.py, pic_annot.py, *.sh.
- Outputs: out_*.txt.
- Disassemblies: uboot_{july,feb}.dis (base 0x4a000000), boot0_july.dis, ue_july.dis.
- Command tables: uboot_*_cmds.txt.
- Extracted items: work/.

## 1. Boot chain layout

**boot0 (eGON.BT0)**
- Header: length 32768, run_addr 0x104000. There is no TOC0 [C].
- **Checksum:** sum32 over all words, with the field at +0x0C first set to the stamp 0x5F0A6C39 [C].
- **DRAM parameters** at 0x38: DDR3 at 792 MHz.
- **UART0** is PH0/PH1. **Storage:** SDC0 (PF0–5) and eMMC (PC0–16).
- The boot0 code is identical in Feb and July. The device copy differs from the file in 9 bytes only: the DRAM auto-scan results (dram_para1, para2 = 2048 MB, tpr13) and the checksum.
- **Behaviour [C]:**
  - One UART key after DRAM init: '2' goes to FEL, 'd' enables debug.
  - RTC 0x5aa5a55a triggers FEL.
  - The package is checked for magic and sum32, with up to 4 tries.
  - Primary copy at 0x1004000, backup at 0xC00000 [I order].

**sunxi-package (1245184 B):** magic 0x89119800, add_sum is the stamped sum32 over 0x130000, 5 items [C].

| item | offset | size | what |
|---|---|---|---|
| u-boot | 0x800 | 0x9c000 | Thumb-2 at 0x4a000000; "uboot" header with sum32 at +0x0C |
| monitor | 0x9c800 | 0x1020c | ATF BL31 v1.0, 2024-05-22 |
| scp | 0xacc00 | 0x2b004 | AR100 firmware projector-tv303-android11-v1.3-3 |
| optee | 0xd8000 | 0x43380 | OP-TEE, Nov 2023 |
| dtb | 0x11b400 | 0x12000 | = pkg_dtb1 |

The logo comes from boot-resource, not from this package.

## 2. Secure boot: NOT secure
- toc0 and toc1 are 8-byte placeholders [C].
- U-Boot reads the SID secure bit at 0x030060a0 bit0. The DT has no burn_secure_mode [C].
- **AVB is not enforced** (function 0x4a006c34) [C]. In non-secure mode it:
  - only checks that vbmeta exists;
  - emits the digest and device_state=locked, then returns 0;
  - does no hash or signature check of boot or vendor_boot.
- The green/yellow/red/orange states only exist in secure mode.
- "locked" shows because fastboot_status_flag is absent from secure storage.
- **Where cmdline flags come from:**
  - androidboot.selinux=permissive comes from the vendor_boot header cmdline.
  - trustchain=false is set when the env variable android_trust_chain is absent.
- **A modified boot0 or U-Boot will boot.** It needs three stamped sum32 values: boot0 +0x0C, the U-Boot sub-header +0x0C (length at +0x18), and the package add_sum +0x14.

## 3. U-Boot
**Environment [C]**
- Not redundant. ENV_SIZE is 0x20000, inside a 256 KiB partition.
- **CRC = zlib CRC32, stored little-endian at [0:4], computed over [4:0x20000].**
  - Byte 4 (0x00) is included; the strings start at 5.
  - The earlier attempt used a different range.
- envtool.py dump/set reproduces env.fex and env_a byte for byte.
- bootdelay=0 (default 2).
- bootcmd is rewritten to setargs_mmc at runtime.

**Slot selection [C]**
- android_ab_select reads misc and overrides slot_suffix in the env.
- BCAB in misc:
  - priority picks the slot;
  - while successful=0, tries is decremented and written back with a CRC (bytes 28–31);
  - tries=0 marks the slot unbootable and boots the other slot.
- **Try counters ARE used.**

**Boot modes [C]**
- There are no DT key combos (no recovery/fastboot/fel key nodes).
- Kernel reboot reason → RTC code (table at vmlinux 0xc0ebd5a4):

| reboot reason | RTC code |
|---|---|
| debug | 0x59 |
| efex | 0x5a |
| boot-resignature | 0x5b |
| recovery | 0x5c |
| sysrecovery | 0x5d |
| usb-recovery | 0x5e |
| bootloader | 0x5f |
| uboot | 0x60 |

- How U-Boot handles them:

| RTC code | U-Boot action |
|---|---|
| 0x5a | efex |
| 0x5c | recovery |
| 0x5d | sysrecovery |
| 0x5f | boot_fastboot |
| 0x60 | stop at the prompt |

- The misc command field also accepts efex, sysrecovery, recovery, bootloader and uboot.
- So `reboot efex`, `reboot bootloader` and `reboot uboot` should work [I end-to-end].
- `reboot uboot` without UART looks like a hang; power-cycle to recover [I].

**Fastboot [C]**
- Commands: download, flash (incl. boot0/uboot/sunxi-package/toc0/mbr), erase, boot, getvar, oem/flashing.
- The permission check (0x4a043f7c) allows everything when secure=0. **Flashing is not blocked by "locked".**
- `flashing unlock` is gated by the FRP unlock byte.

**Serial console [C]**
- PH0 TX, PH1 RX, 115200 baud. The board pads still have to be found.
- With bootdelay=0, three 's'/'S' characters must already be buffered when the "Hit any key" prompt appears (0x4a0107a6), so hold 's' at power-on.

**Commands [C]**
- Includes sunxi_flash, mmc, fat*, md/mw, env, fastboot, efex, sunxi_fel, uburn, pst (reads or erases secure storage), pbread, factory_test, key_test, auto_update_check.
- Auto-update from TF/USB (update/auto_update.txt) only runs in boot0 work mode 0x14. There is no USB-stick update on a normal boot.
- No backdoor code.

## 4. U-Boot 00020 (Feb) vs 00024 (July)
- The 92-entry command table, monitor, OP-TEE and boot0 code are identical.
- July loads the MIPS TSE database from media_data (/oem) first, then falls back to the old path (0x4a023302).
- The SCP was rebuilt: v1.3-2 → v1.3-3.
- The DTB adds an lsm6dsv accelerometer node (alternate part).

## 5. burnboot (update_engine custom step) [C]
- boot_type comes from /proc/cmdline.
- **boot0:**
  - must be ≤32 KiB and 512-aligned;
  - its checksum is recomputed;
  - written to 0x20000 (backup) first, then 0x2000;
  - mmcblk0boot0 is wiped (absent on this device).
- **Package:**
  - identified by magic at +0x10;
  - add_sum is recomputed;
  - written to 0xC00000 first, then 0x1004000.
- Then 1 MiB at 0x12A6000 is zeroed ("clear boot param").
- DRAM parameters are not merged, so the scanned values are overwritten. That boot0 re-scans on the next boot is [I]. The July package sum (a83d9861) verifies.
- The first GPT partition starts at LBA 73728.

## Opportunities (value/risk)
1. **env edits with envtool.py**, shipped as env.fex in custom.zip: bootargs (loglevel, console), bootdelay=3, android_trust_chain. Low risk.
2. **UART on PH0/PH1:** hold 's' at power-on, or use `reboot uboot`, to reach the U-Boot shell, fastboot and sunxi_flash. This is the strongest recovery path. No firmware risk.
3. **`reboot bootloader` (fastboot) and `reboot efex` (PhoenixSuit)** over the A-A cable for unbricking. No unlock needed.
4. **Own boot/vendor_boot** (custom kernel/ramdisk, SELinux enforcing via the vendor_boot cmdline). No re-signing needed; leave vbmeta alone.
5. **Patched U-Boot.** Feasible, but high risk: there is only one non-A/B copy, so recovery needs FEL or UART.

## Do not touch
- **Secure boot fuses:** eFuse/SID, burn_secure_mode, any toc0/sboot image ("burn sboot ok, set secure bit"). These permanently enable secure boot.
- **Secure storage:** pst erase, sunxi_so, the secure-storage keys, the private/frp partitions.
- **boot0 DRAM parameters:** never hand-edit.
- **Bootloader burns:** never burn boot0 or the package without FEL/UART recovery ready, or with a bad sum.
- **0x12A6000.**
- **BCAB:** never edit without recomputing its CRC.
- **bl_duty** and **CameraGpio**.

## Correction (2026-12-01): USB-stick auto-update DOES run on a normal boot [C code + DT; untested on device]
- The function at 0x4a058f8c is called from board init (0x4a010c12). It reads U-Boot's own DT node `/soc/udisk_update`. In pkg_dtb0 that node has `auto_update = <1>` and `auto_next_work = <3>`.
- When the boot work mode is 0 (normal boot) and `auto_update` is non-zero, it calls 0x4a058c00. That routine runs `fatload <usb> update/auto_update.txt`, falling back to `scripts/auto_update.txt`, and executes the script.
- This matches the community method from well0nez/magcubic-root (HY310/L018, same H713 platform):
  1. On a FAT32 stick, create `update/auto_update.txt` containing `sunxi_flash write update/update.img firmware`, and put the IMAGEWTY image at `update/update.img`. All names must be lowercase.
  2. Insert the stick and plug in power without pressing the power button.
  3. A green progress bar shows the flash.
  4. Remove the stick afterwards, or it flashes again on the next boot.
- The earlier statement "work mode 0x14 only, nothing runs from a USB stick on a normal boot" was wrong. Mode 0x14 is a second path, `run auto update` → `auto_update_check 1`.
- **What this means:**
  - We have a no-cable full-reflash recovery path, as long as U-Boot still runs.
  - It is also a **physical attack path**: anyone with a USB stick can reflash the whole device at power-on.
  - Whether a full `firmware` write preserves secure storage (the HDCP keys and serial at 0x600000) is **unknown**. Don't use it until that is checked.

## Correction 2 (2026-12-01): an IR factory-wipe trigger exists [C DT + code]
- **The trigger.** U-Boot's own DT (pkg_dtb0) has `ir_boot_recovery { status="okay"; ir_work_mode=3; ir_press_times=3; ir_detect_time=3000 ms }`.
  - U-Boot maps mode 3 to 0x84 (0x4a007552).
  - That prints "[boot factory] set misc : boot factory and wipe data" (tag `ir-factory`, 0x4a003070).
- **Keys:**
  - fd02:0x0d **HOME**, fd02:0x15 **VOLUME_UP**
  - ff00:0x48 **HOME**, ff00:0x0b **VOLUME_UP**
  - 1608:0x4f/0x89, 3412:0x48
- **Effect: 3 presses of HOME or VOL+ within 3 s while powering on FACTORY-RESETS the unit and wipes /data.** That is Magisk, the modules' data, Guard and all apps.
  - The community tip "spam Vol+ at power-on for FEL" does this on ours.
  - Other modes (0x81 efex, 0x82 sysrecovery, 0x83 recovery) are not selected, so there is **no IR-to-FEL path on ours**.
- **Other DT nodes:** LRADC `fastboot_key` (0x26–0x2a), `recovery_key` (0x1c–0x1f), `key_boot_recovery` (long press), `platform eraseflag=1`.
- This replaces the earlier "no DT key combos" statement.

## Correction 3 (2026-12-01): USB-burn anti-rollback is equality-only [C code]
- **The check.** U-Boot reads the image's `VERSION` item and the secure-storage key `firmware_version` (0x4a058430–0x4a0584a0), then `strcmp`s them (0x4a050cde).
  - **Only an identical version is refused.** Older images pass.
  - After "USB Burn OK" it writes the new version to secure storage (0x4a058b84).
- **Our Feb secure storage has no `firmware_version` item**, so it is not blocking.
- YuujiLab's "must be strictly newer" claim does not apply to our U-Boot.
- **Still open:** whether a burn keeps the HDCP keys and serial. DT `eraseflag=1` normally means "wipe data, keep keys", but that is **unverified**. Check the image's sys_config eraseflag before any stick flash.
