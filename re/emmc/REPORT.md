# eMMC head map and DT overlays (offline, 2026-12-01)

Source: the Feb backup, taken before the July install. [C] = confirmed, [I] = inferred.

Raw outputs are in this folder:
- a1_map, a2_regions
- a3_magic (serial masked), a3_binwalk
- b1_dtbo, b2_tail, b3/b4 basedt
- dtbo/*.dts, vendor_boot_a_dtb.dtb

## A. eMMC head (0 → 0x2400000; first partition at LBA 73728)
- The GPT and its entry CRCs are valid. **There are no gaps between partitions** [C].
- `userdata` and `UDISK` are the same partition (p26).

| range | content |
|---|---|
| 0x0–0x1200 | protective MBR + GPT (26 entries) |
| 0x2000–0xA000 | boot0 copy 1 |
| 0x20000–0x28000 | boot0 copy 2 (identical) |
| 0x600000–0x60E000 | secure storage: name map ×2 + 6 items ×2 |
| 0xBF7000–0xBF7200 | `sdmmc_arg`/`acmm`: eMMC tuning results (regenerable [I]) |
| 0xBF8000–0xBF9400 | eMMC tuning test patterns |
| 0xC00000–0xD30000 | sunxi-package, backup copy |
| 0x1004000–0x1134000 | sunxi-package, primary copy (identical) |
| 0x12A6000 (+1 MiB) | boot-param area, all zero |
| 0x1400000–0x1401200 | copy of the MBR+GPT (the flasher's MBR slot [I]) |
| everything else | zero |

- **Secure-storage items [C]:**
  - hdcpkey 396 B and hdcpkeyV14_hash 6 B
  - hdcpkeyV22 988 B and hdcpkeyV22_hash 6 B
  - wifiBleDatas 238 B
  - snum 16 B
- **Nothing stale:**
  - Both packages are Feb U-Boot 00020.
  - The two boot0 copies match feb_boot0 apart from the DRAM-scan bytes.
  - There are no logs or old fragments.
- **Device-unique data outside secure storage:**
  - boot0 DRAM-scan fields (regenerated [I])
  - sdmmc_arg
  - GPT GUIDs (random per flash)

## B. DT overlays
- dtbo_a (Feb) and the July dtbo.fex hold identical blobs. Only the unsigned AVB footer fingerprint differs.
- **dtbo_b is all zeros.**
- The 3 entries are **Allwinner demo templates**: they add the dummy properties `soc_type1="dtbo_test1"`, `device_type2`/`device_type3` and `compatible="board_manufacturer,board_model"`. They change no real hardware.
- **Variant hints in the base DT:**
  - 4 accelerometers on one bus, whichever one responds is used: lsm6dsr@0x6b, lsm6dsv@0x6a, stk8ba58@0x18, kxtj3@0x0e.
  - U-Boot's DT holds IR codes for 7 remote addresses: fd02, ff00, 1608, 3412, fe01, fb04 and 2992.
- **How overlays are selected:**
  - `androidboot.dtbo_idx=0,1,2` comes from the **vendor_boot header cmdline**.
  - U-Boot checks only the magic, the entry count and the index, then merges.
  - **There is no hash or signature check.**
  - The base DT has `__symbols__`, including `soc`.

## Opportunities: our own dtbo inside a full OTA
| fix | change | risk |
|---|---|---|
| GPU dvfs | `&gpu { dvfs_status=<1>; }` | medium |
| Thermal | cooling map on the 80 °C trip; trips for the GPU zone | low–medium |
| stk83xx IRQ | override the irq-gpio flags | low |
| IR wake codes | probably SCP plus U-Boot's DT, which a dtbo can't reach [I] | uncertain |

**Risks:**
- A malformed overlay ("merge fdt fail") may leave the slot unbootable. The BCAB counters then fall back.
- A DT that boots but misbehaves gets marked successful anyway, so there is no fallback.
- Ship it only inside a full validated OTA. **Never write dtbo_a by hand.**

## Must preserve
1. GPT, plus gpt-backup-tail.bin
2. boot0 at 0x2000 and 0x20000
3. sunxi-package at 0xC00000 and 0x1004000
4. **Secure storage at 0x600000–0x60E000**
5. GPT copy at 0x1400000
6. sdmmc_arg
7. 0x12A6000 left as zeros
