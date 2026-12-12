# HY450 display coprocessor, panel/PQ data, keystone, secure storage, OP-TEE

Offline reverse engineering, 2026-12-01, July build. [C] means confirmed from the bytes or the code; [I] means inferred. The scripts and their outputs are in this folder (01–29).

## 1. MIPS display coprocessor
- **display.bin** is a raw little-endian MIPS32 FreeRTOS "DTV Application" image. It is 1,256,216 B and identical in Feb and July. [C]
  - Reset vector at offset 0: VMA 0xBFC00000, LMA 0x4B100000.
  - C code at 0x4B101000, cfg at 0x4BE01000, TSE data at 0x4BE41000 (1 MB), framebuffer at 0x4BF41000 (26 MB).
- **What it is:** the Trident/V-Silicon "HiDTV Pro / TV303" picture engine. It covers HDMI-RX with HDCP 1.4 and 2.2, the scalers, NR (TNR/SNR/MPEG), sharpness, DCI, black extension, colour management, white balance, gamma, the backlight, the panel CRTC timing, mirror mode and a UART debug console. [C]
- **No keystone or warp code is in it.** [C]
- **Loading:**
  - U-Boot `do_boot_mips` loads `mips/display.bin`, `display_cfg.xml`, `database.TSE`, `ProjectID_0x%04x.TSE` (fallback 0x0012) and `LogoRegData.bin`. It reads `panel_config.ini` and `prj_mode` from Reserve0, then starts the MIPS, so the boot logo already goes through the MIPS. There is also a `load_mips_from_usb` dev path.
  - Kernel `drivers/misc/sunxi-tvutils/mipsloader.c` provides `/dev/mipsloader`:
    - ioctls START, RESET and POWER_DOWN; firmware goes in via mmap
    - sysfs `/sys/class/mips/mipsloader_{info,panelparam}`
    - msgbox at 0x3003000, shared memory at 0x4E300000
  - Userspace `libmips.so` / `loadmips`:
    - override directory `/Reserve0/mips`
    - merges `/Reserve0/panel_config.ini` and writes the result to `/Reserve0/.dispxml.xml`
    - project ID from secure-storage key `mips_projectID`, otherwise from `PanelSetting:ProjectID`
- **TSE format:**
  - 26-byte header: "TSE", type (0 = database, 2 = project, 5 = pq_custom, 6 = projecttable), header length 0x1A, version 0xYYMDDnnn, unix time, project_id, pad, length, crc32.
  - The CRC is CRC32 from 0x1A to the end (database and pq_custom); the scheme for the project files is unresolved.
  - database.TSE has 867 named tables.
- **Our panel is ProjectID 48 = 0x0030.** `ProjectID_0x0030.TSE` is dated 2024-09-27. [C]
- **Feb → July:** everything is identical except:
  - **July's database.TSE is older** (2024-09-12, vs Feb's 2024-10-25). They differ in 21 bytes in the MP_SSR_COLDEP / BlackExtension area and 1 byte in THDMI_ModeList.
  - LogoRegData.bin grew from 312 to 360 registers (dated 2025-04-10).
  - bootlogo.bmp changed.

## 2. Panel and picture data
- **panel_config.ini:**
  - 1920×1080, dual LVDS, VESA 8-bit
  - Htotal 2128, Vtotal 1120, DCLK 143.0016 MHz (60 Hz)
  - SSC 1%, MirrorMode 0
  - primaries R .618/.324, G .300/.607, B .157/.038, D65, gamma 2.2
  - backlight PWM ch2, 25 kHz, active-low
- **pq_colortemp.ini:** every row is offset 0 and gain 512 (flat), so STANDARD, COOL, WARM and USER are identical.
- **prj_mode = 0:** front/table projection. (Correction 2026-12-12: prj_mode is the brightness/fan device mode, reverse-engineering.md; the projection orientation is the panel MirrorMode + the runtime RPC THal_Vp_Wce_SetMirrorMode, wiki/projection.md.)
- **Picture modes:** `/vendor/etc/tvconfig/pq_picturemode.ini`, plus `pq_factory_extern.ini`, `pqcontrol_custom_setting.xml` and `tvpq.db`.
  - Override search order: `/data/vendor/tvconfig/`, then `/oem/etc/tvconfig/`.
  - Factory white balance is written to `/Reserve0/pq_colortemp.ini` via `updateReserve0Crc`.
- **Safe to tune [I]:** USER white balance, gamma 2.4, lower sharpness, DCI and black extension, using `/data/vendor/tvconfig` overrides (undo by deleting them).

## 3. Keystone
- SurfaceFlinger plus `/system/lib/libkeystone.so` (GLES 3.2) does the warp: 4 corners on a 64×64 tessellated quad, blended bilinearly, so it is not a homography.
  - Edge anti-aliasing props: `persist.display.keystone.alias.{enable,scale,edge}`.
  - SurfaceFlinger reads `persist.display.keystone_{lt,rt,lb,rb}{x,y}`; the launcher pushes updates via binder transaction 1050.
- **There is no 8-point or curved mode anywhere.** [C]
- **Manual limit:** the launcher clamps against `manualKeystoneWidth`/`Height` = 1000/1000 from `/oem/shortcuts.config` (falling back to `/system/shortcuts.config`). Ours is already high.
- **Auto keystone:** threshold `persist.sys.keystone_limit` = 10. Field of view `persist.sys.DU_LR_V` = 38.97 and `DU_HP_V` = 24.44 in `/oem/customer.prop`.

## 4. Secure storage and partitions
- **Secure storage is raw eMMC at 0x600000**, not the `private` partition (which is all zeros).
  - 4 KiB items, each stored twice, with magic 48392517; the first item is a name map.
  - Not encrypted at rest.
- **Present:**
  - `hdcpkey` (396 B) and `hdcpkeyV22` (988 B), both wrapped
  - two 6 B hash items
  - `wifiBleDatas` (factory test JSON)
  - `snum` (serial, 16 B)
- **Absent:** widevine, ec_*, rsa_* and mips_projectID. **No Widevine keybox and no attestation keys.**
- **Other partitions:**
  - `frp` is empty (OEM-unlock byte 0).
  - `metadata` is an empty ext4.
  - `empty` and `Reserve0_b` are zeros.
  - `media_data` = `/oem`: customer.prop, shortcuts.config, logo, bootanimation, keylayouts, audio_config.ini, hdcp_flag, and an empty gsensor_data.

## 5. OP-TEE and DRM
- The boot package holds u-boot, monitor, scp, optee and the dtb.
- Only two TAs are present: Gatekeeper `2233b43b-…` and Keymaster `663d017b-…`.
- No Widevine TA and no liboemcrypto, so **L1 is definitively impossible**; only L3.

## Opportunities
1. **Picture tuning** via `/data/vendor/tvconfig` overrides and USER white balance. High value, low risk; back up Reserve0 first.
2. **Calibration backup:** eMMC 0x600000–0x60E000, Reserve0_a and media_data. Already in `backup/`. No risk.
3. **Keystone edge anti-aliasing props.** Low value, low risk. A homography or 8-point warp would need a patched libkeystone on the system image.
4. **Logo** via `/oem` bootlogo or bootanimation. Medium value, medium risk.
5. **Do not patch display.bin or the TSE files.**

## Must preserve / do not touch
- eMMC secure storage at 0x600000 (HDCP keys and serial are unique). A PhoenixSuit full flash may wipe it.
- Reserve0_a and media_data.
- The timing and LVDS fields in panel_config.ini.
- The bootloader FAT's mips/ folder.
- `/dev/mipsloader`.
