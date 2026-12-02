# Root

## Status (2026-12-02)
**Done 2026-11-30, cable-free:** root came via our own OTA v2 (Magisk-patched boot), installed by Guard through update_engine; the eMMC node is now 0660 (hardening module). The plan below is kept as history.

## Original plan (superseded)
1. **Backup.** Done, see backup.md.
2. **Get a USB-A↔A cable, then prove recovery:**
   - `adb reboot bootloader` → `fastboot devices` / `getvar all` → `fastboot reboot`.
   - FEL: the pinhole/button above HDMI. The PC should see USB `1f3a:efe8`. **Do NOT press HOME or VOL+ on the remote at power-on: 3 presses within 3 s factory-reset the unit and wipe /data (re/bootloader/REPORT.md correction 2, 2026-12-01).**
3. Install Magisk (v31.1, official GitHub) and patch `boot_a` with **default options**. Leave "Recovery mode" off, and don't patch vbmeta.
4. Test with `fastboot boot magisk_patched.img`. Allwinner support for this is unconfirmed.
5. Flash with `fastboot flash boot_a`, then verify `su -c id`.
6. Write a Magisk module that stubs out `/system/bin/wifi` and `qw` (`setprop ctl.stop qw`), chmods `mmcblk0` to 0600, and removes the malware.

**Never do any of these:**
- `fastboot oem lock` (wipes data and locks the bootloader)
- switch to slot B by hand while it is empty. Only an OTA that fills *all* slot-B partitions, including env and Reserve0, may switch slots (see custom-firmware.md).
- edit env_a/env_b
- flash a full factory image without understanding it. (Correction 2026-11-30: the androidpctv "HY450 H726" image IS for our h716m-tuna_p3; see vendor-firmware.md. It rewrites the bootloader and wipes data.)

## Evidence from comparable units [S] (2026-11-30)
- **HY310** `Projector.20250214`, sun50iw12p1, Android 11: rooted (Magisk boot patch). Source: well0nez/magcubic-root.
- **L018** `Projector.20250514`: rooted. Same repo.
- **HY300 Pro+** `projector.20250507`, kernel **5.4.99**, Android 11: `boot_a` patched and flashed via fastboot, root survives reboot. Source: probonopd gist, comment 2026-02-28.
- No bootloop or brick reports found. No public report for the HY450 itself; the 4PDA HY450 thread blocks automated reading.
- The sources disagree on Magisk's "Patch vbmeta flag": well0nez turns it on, the others use defaults. We plan to use defaults.

## Risk without the cable
The chance that the patched boot fails looks low [I]. But if it does, the projector is unusable until a cable arrives, and is then restored from the backup.

## Shortcut found 2026-11-30
The platform signing key is the **public AOSP test key**. A system-privileged helper app could be built and signed without root. See custom-firmware.md.
