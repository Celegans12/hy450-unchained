# Backup

Taken 2026-11-30 over Wi-Fi in about 8 minutes, by reading the world-readable `/dev/block/mmcblk0`.

- `backup/emmc-head-2713MiB.img`: the first 2713 MiB of the eMMC. That is everything before `userdata`: GPT, boot0/U-Boot area, all partitions except userdata.
- `backup/gpt-backup-tail.bin`: the last 34 sectors (backup GPT).
- `backup/partitions/*.img`: 25 per-partition images.
- **Verification [C]:**
  - SHA-256 of each partition matched a hash computed on the device (`SHA256SUMS-device.txt` = `SHA256SUMS-pc.txt`).
  - The vendor OTA's expected "source" hashes also matched boot, vendor_boot, dtbo, vbmeta*, system, vendor and product, so the backup is byte-exact stock.
- Not included: `userdata` (personal data/apps).
- **To do:** copy `backup/` to a second drive or cloud.

## Restoring (plan, untested)
- With fastboot (needs the cable): `fastboot flash boot_a backup/partitions/boot_a.img`, and so on.
- From a running system: write to `mmcblk0` at the sector offset in `device-audit/partition-table.txt`. This is risky, because a wrong offset can corrupt the GPT.
- Full eMMC over FEL: visorcraft `fel_mmc.py` (tested only on the HY450 Max), or Allwinner PhoenixUSBPro.

## eMMC head map (2026-12-01, `re/emmc/`)
- The partitions are contiguous from LBA 73728; there are no gaps [C].
- The head before LBA 73728:

| offset | content |
|---|---|
| 0x0–0x1200 | GPT |
| 0x2000 and 0x20000 | boot0 ×2 |
| 0x600000–0x60E000 | secure storage |
| 0xBF7000–0xBF9400 | `sdmmc_arg` + eMMC tuning patterns |
| 0xC00000 and 0x1004000 | sunxi-package ×2 (Feb) |
| 0x1400000 | GPT copy |

- Everything else is zero [C].
- **Must preserve for recovery:** GPT, both boot0 copies, both packages, and secure storage.

## State backup 2026-12-02 (after module v1.3 + OTA v3, running slot B) [C]
- Folder `backup-20261202/` (582 MB, 21 files, `SHA256SUMS` verified on the PC with `sha256sum -c`): boot_a/b, vendor_boot_a/b, dtbo_a/b, vbmeta_a/b, env_a/b, Reserve0_a/b, bootloader_a/b, misc, media_data (= /oem, FAT image), `data_adb.tgz` (/data/adb/hy450 + the module), `data_vendor_hy450.tgz` (/data/vendor/hy450 audio_config + tvconfig), getprop/cmdline/uname.
- Script: `device-audit/state-backup.sh` (read-only dd to /data/local/tmp/bk, pulled, then deleted on the device).
- The original 30 Nov `backup/` (full eMMC head incl. secure storage) is unchanged and remains the master copy.
- **OTA key:** `KEY-BACKUP-copy-me-offsite/` holds hy450-ota.pk8 + .x509.pem + SHA256SUMS + README, for the user to copy to a USB stick / password manager (cert SHA-256 8A:4F:62:25:…:1F:00). mods/keys/platform.* is the public AOSP test platform key (fetch-keys.sh), not a secret.

## Full backup of today's stock before route B (2026-12-11)
- `images/emmc-backup-20261211-1109/`: head.bin = LBA 0..5555199 (2712.5 MiB: GPT, boot0 copies, sunxi packages, secure storage, tuning, every stock partition incl. super, up to UDISK) + tail.bin = last 34 sectors (backup GPT). Verified against the device's own sha256 (BACKUP.SUMS). July firmware + OTA v3 state, slot b. Restore: `222_emmc_install_b.sh restore` over the FEL RAM test with `223 -Action serve` (writes head + tail back; UDISK not included: stock needs a data reset afterwards). Copy it off the PC.
