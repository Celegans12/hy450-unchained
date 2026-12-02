# Vendor firmware images

## androidpctv "Magcubic HY450 Allwinner H726" full image (added by the user 2026-11-30) [C]
- **Files:**
  - `Magcubic HY450 Allwinner H726_AndroidPC.rar` (780 MB) in the project root, from androidpctv.com.
  - Extracted to `vendor-fw/hy450-androidpctv/Magcubic HY450 Allwinner H726.img` (1.9 GB).
  - Allwinner `IMAGEWTY` v0x415 with 53 entries; list or extract with `device-audit/awimg_list.py`.
- **It IS for our exact device**, despite "H726" in the name: `ro.product.device=h716m-tuna_p3`. (Earlier wiki notes said this image was likely the wrong chip. **That was wrong; corrected here.**)
- **Build:** `Projector.20250731.195040` (31 Jul 2025, newer than the vendor OTA 20250523).
  - Android 11, security patch still 2022-02-05.
  - Kernel `5.4.99-00047` (#539), U-Boot `2018.05-00024` (Jul 31 2025).
- **Authenticity:**
  - system, vendor and product dm-verity roots **match the vendor-signed vbmeta_system/vbmeta_vendor/vbmeta** (vendor key `4728165b…`). They are genuine, unmodified vendor builds.
  - Platform and OTA keys are the same public AOSP test keys.
- **Modified by androidpctv:**
  - `boot.fex` is **Magisk-patched** (`.backup/.magisk`, `overlay.d/sbin/magisk.xz`). That is the "added root access".
  - The boot hash no longer matches the vbmeta descriptor, and presumably boots anyway. That's evidence the bootloader doesn't enforce the boot hash [I].
  - The original ramdisk is recoverable from Magisk's `.backup`.
- **Content differences vs our build:**
  - Launcher is **MagcubicOS** (`/product/app/MagcubicOS`), not SpectraOS.
  - (Corrected 2026-12-01, `re/febjuly/`: Gallery2 is in Feb too and there is no BluetoothSpeaker APK in either build. That feature lives in CloseDialog_QZ.) For the full Feb→July diff, see `re/febjuly/out/`.
  - The same malware set (StoreOs_QZ, HtcOtaUpdate_QZ, UpdateService_L010, ExpandSDK, EventUploadService, CloseDialog_QZ) and the same `wifi` su / `qw` backdoors.
- **`vmlinux.fex`** is a bzip2 tar containing the **full kernel ELF with debug_info, 233,008 symbols** (for kernel 00047). Extracted at WSL `~/ota-work/apctv/vmx/vmlinux`. Very useful for kernel analysis and hot-patching *if we run this kernel*.
- **Other useful parts:**
  - factory `env.fex` and `Reserve0.fex` (slot-B templates)
  - `sys_partition.fex` (partition layout), `sys_config.fex`, `sunxi.fex` (DTB)
  - boot0/U-Boot/boot_package
  - the decompressed super at WSL `~/ota-work/apctv/super.img`, with LP images in `~/ota-work/apctv/lp/`
- **Uses:**
  1. Verified vendor system/vendor/product for **our OTA v2 base** (newer than May).
  2. A full recovery image for PhoenixSuit/USB (cable). It flashes everything, including the bootloader, wipes data, and installs a Magisk boot from a third party.
  3. Kernel symbols for kernel work.
EOF

## H713 projector.20250922 (HY300 Pro+, channel HY200Pro_en_MagcubicOS_public_EMMC) [C]
Offline diff vs our July build: scripts 01–16 and raw outputs in `re/h713sep/` (`out/`).
- **Other board:** h713_tuna_p3, 1280×720 panel (ProjectID 0x34), panel power PF6, fan tach PH13, DC focus motor, DRAM 624 MHz. Its boot0, U-Boot (DT inside) and Reserve0 panel_config would mis-drive our 1080p HY450.
- **Kernel 5.4.99-00049** is from a different SDK branch and drops code our 00047 has (icm4260x, status LED, spi_sensor, fan dozing, backlight timeout). Its modules fail our vermagic. No module source changed except a rebuild.
- **No newer GPU, CedarC or AIC8800 firmware.** Security is unchanged: wifi setuid su, qw, systemmix, dbgserver, hotel_server, replace_file and the hotack.adb.root adbd are identical; ir_boot_recovery is still enabled.
- **Do not use as a v3 base.** Only take ideas from it: drop /dev/video0 0777 and the dangling remove_oem_app/cp_oem_config stanzas, and optionally A/B test database.TSE (2025-06-12).
