# Newer firmware: drivers and firmware we could port (offline, 2026-12-01)

**Scope:** drivers and firmware in newer firmware builds, checked offline for anything we could port to our unit. [C] = confirmed, [I] = inferred.

**Files:** scripts 00–21, outputs in `*.out` plus the `gpu/`, `wifi/` and `media/` folders.

| Item | Ours (Jul 2025) | HY300 Pro H713 (May 2025) | H726 (Jan 2026, HY350 Max) | H726 (Apr 2026, HY450 Max) |
|---|---|---|---|---|
| Kernel | 5.4.99-00047, ARMv7 | 5.4.99-00042 | 5.15.167, ARMv7, clang 17 | 5.15.167 |
| kbase | r20p0 UK 11.17 | same | r20p0 UK 11.18 | same as Jan 2026 |
| libGLES_mali | r20p0 (2024-03-19) | identical hash | r20p0 (2024-01-11, older) | same as Jan 2026 |
| gralloc | ares (ION) | identical | hermes (dma-heap + ION) | same as Jan 2026 |
| aic8800 fdrv / bsp / btlpm | 20250225-004 / -001 / 20220429-010 | same | 20250410-009 / -002 / 20220429-008 | same as Jan 2026 |
| D80 BT patch | Dec 2024 (6db5c01) | same | May 2025 (ac9438e) | same as Jan 2026 |
| 8800DC firmware | baseline | identical | identical | identical |
| CedarC | v1.4.0, OMX | v1.4.0 | v2.0.0, Codec2 | same as Jan 2026 |
| Display | TV303 MIPS display.bin | identical | VeriSilicon vs-display, no MIPS | same as Jan 2026 |
| ProjectID_0x0030.TSE | 2024-09-27 | identical | 2025-05-30 (dp engine) | 2026-04-17 |
| U-Boot | 2018.05, Jul 2025 | 2018.05, May 2025 | 2018.07, Nov 2025 | 2018.07, Apr 2026 |

## GPU
- **No newer Mali driver anywhere.** The H726 builds have the same Mali-G31 and still use r20p0 (UK 11.18). Their GLES library is older than ours.
- **Their GLES library cannot run on our Android 11:**
  - It needs `android.hardware.graphics.common-V4-ndk.so`, which our build lacks.
  - Their gralloc needs `libdmabufheap` and DMABUF_HEAPS, which we also lack.
- **Their Allwinner glue is H726/5.15-specific:** it has new clocks, an opp-v1 table and `dvfs_status=1`. It is no help for our own kbase build. The base for that remains upstream r38p2/r47p0 plus our r20p0 glue.

## Kernel
- **Not portable:** no H726 .ko loads on our kernel (5.15 vs 5.4: vermagic, CRCs and internal ABI all differ). The H713 May 2025 modules are 5.4.99-00042, so they fail the vermagic/CRC checks too.

## Wi-Fi/BT (the only realistic candidate)
- **AIC8800 D80 u02 firmware set from April 2026** (`/vendor/etc/firmware/aic8800d80/`): six files are newer.
  - Files: `fmacfw_8800d80_u02.bin`, `fmacfw_8800d80_h_u02.bin` (April-only), `lmacfw_rf_8800d80_u02.bin`, `fw_patch_8800d80_u02.bin`, `fw_patch_8800d80_u02_ext0.bin`, `fw_patch_table_8800d80_u02.bin`.
  - The Bluetooth patch moves from Dec 2024 to May 2025.
- **Our driver can probably load these [I]:** it requests the same file names, uses the same TLV patch-table types, and shows no version gate.
- **First confirm the chip is a D80** (SDIO ID c8a1:0182). If it is an 8800DC, nothing is new.
- **Route:** a Magisk overlay of the whole set, excluding `aic_userconfig`. Low–medium risk; removing the module reverts it.

## Media and audio
- **CedarC v2.0/Codec2:** needs dma-heap, a second VE (`cedar_dev_ve2`) and Android 14 libraries. Not portable.
- **Video hardware:** the H726 has no google-ve/AV1 block.
- **Audio HAL:** not portable.

## Display
- **Different display engine:** the H726 has no TV303 MIPS coprocessor. Its TSE files are for the "dp" engine, and its panel timing differs (2200/1125/148.5 MHz).
- **No libkeystone or libmips** in the H726 builds.
- **H713 May 2025 database.TSE** (2024-10-25) is the newer PQ database. It differs from ours by about 21 bytes, the same as our Feb copy. Restoring it would need a Reserve0 or boot-resource write.

## Not portable
- **Boot package:** BL31 v2.5, OP-TEE (Aug 2025), SCP and U-Boot 2018.07 are all for a different SoC.
