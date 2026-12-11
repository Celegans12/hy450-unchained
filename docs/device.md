# Device

## Identity [C] (adb, 2026-11-30)
| Item | Value |
|---|---|
| Model | Magcubic HY450 (original, not Max/C/GT). Serial `HYTY************` |
| SoC | Allwinner **H716M** (`h716m-tuna_p3`, `ro.hardware=sun50iw12p1`, same family as H713). **Not H726.** |
| Android | 11 (SDK 30), build `Projector.20250227.112138`, security patch **2022-02-05** |
| Kernel | 5.4.99-00038, **32-bit** (armv7l), built by `hotack@dell-PowerEdge-R750` |
| U-Boot | 2018.05-00020 (Feb 27 2025) |
| RAM / storage | 2 GB / 29 GB eMMC (`mmcblk0`) |
| Wi-Fi/BT | AIC8800 (SDIO), driver `aic8800_fdrv` |
| Launcher | SpectraOS (`com.htc.spectraos`) |
| Fake identity | Reports itself as Google **ADT-3** (`adt3`) for Play certification |
| SELinux | **permissive** (from bootloader env) |
| Verified boot | vbmeta present, **not enforced** [S: YuujiLab HY300] |
| Signing keys | platform = **public AOSP test key**; OTA = **public AOSP testkey** (see security.md) |

## Partition layout [C]
A/B, active slot `_a`. **All `_b` slots are empty (zero). Never switch to slot B.**
`super` (2 GiB) holds `system_a`, `vendor_a` and `product_a` (dynamic, ext4 with dm-verity, SHA-1). `boot_a` uses boot header v3 and holds the ramdisk (13.7 MB), so Magisk patches `boot_a`. There is no `init_boot`. The `env_a/env_b` U-Boot env has a CRC: zlib CRC32 LE at [0:4] over [4:0x20000], reproduced exactly by `re/bootloader/envtool.py`. Still **never hand-edit it on the device**; change it only through our OTA custom.zip.
Full table with sector offsets: `device-audit/partition-table.txt`.

## Connecting
- ADB over Wi-Fi, already enabled in Developer options. IP **<projector-ip>:5555** since 2026-12-11 (was .29; DHCP, find it via `adb mdns services`). The PC's key is authorised.
- adb.exe: `%LOCALAPPDATA%\Microsoft\WinGet\Packages\Google.PlatformTools_Microsoft.Winget.Source_8wekyb3d8bbwe\platform-tools\adb.exe` (not on PATH in older shells).
- **Root shell today:** `/system/bin/wifi 0 <cmd>`, a vendor setuid su. It gives uid 0 but **without** DAC_OVERRIDE capabilities, so it can't open partition nodes or app data dirs. Raw disk is readable/writable anyway via world-rw `/dev/block/mmcblk0` at sector offsets.
- PowerShell mangles quotes in `adb shell "..."`. Push a `.sh` file and run `sh /data/local/tmp/x.sh` instead.
- For USB recovery (fastboot/FEL) you need a **USB-A↔A data cable**. An A↔C cable to a PC USB-C port won't work (both ends are hosts).
