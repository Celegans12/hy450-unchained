# HY450

A MagCubic HY450 projector (Android 11, board string `h716m-tuna_p3`, sold by some shops as "H726"; the SoC is
an Allwinner H713). One unit, its owner's. **Profile only: nothing of the mainline firmware has run on it.**
Written offline on 2026-12-02.

| | |
|---|---|
| Status | **profile-only** |
| Verified by | nobody |
| Closest verified board | **HY310** - same display firmware (byte for byte), same panel raster, same DRAM PHY words |
| Kernel DTB | `sun50i-h713-hy450` = the HY310's tree + the HY320's accelerometer description |
| U-Boot base | `hy450_defconfig` = `hy310_defconfig` with para1/para2 (2 GiB) and tpr0..tpr2 (unused on DDR3) |
| DRAM | DDR3 (type 3), **792 MHz, 2 GiB**, single rank; para1 `0x1104`, para2 `0x08000000`, tpr11/12 `0x44340000`/`0x6666`, tpr13 `0xb4016103` |
| Panel | project id `0x30`, 1920x1080 dual port, HTotal 2128, VTotal 1120, 143.0016 MHz, Hsync 44, Vsync 5, HBP 88, VBP 20, InvDCLK 1, SSC on |
| Display firmware | `display.bin` 1 256 216 B (`0x132b18`), sha256 `16c74a28187f342de657828fab65145b140ac9411c40cccc02eed25047472ee9` = the "HY310 (QZ713 V3.1)" row |
| Lamp / fan rail | PB5 (stock tvtop `panel_bl_en`); stock dimmer PWM2/PB4 at 25 kHz (on the HY310 it dims nothing) |
| Fan | PWM0 pad PH17 = tacho (stock `fg-gpio`), warn below 1000 rpm for 8 s; no NTC (`ntc_num` 0) |
| Focus motor | stock `motor_ctr` **enabled**: PH4..PH7, limiter PH14 active high, half-step tables cw `01 09 08 0a 02 06 04 05` |
| Accelerometer | 0x18 on twi1, ID register 0x87 (vendor chipinfo "stk8ba53"; the HY320's "STK8BA58" reads the same), irq PB0 unused |
| Wi-Fi / BT | AIC8800D80 on SDIO, wlan_regon PM1, hostwake PM0 |
| Keys / IR | power key PL4; IR receiver PL9 (`cir_param`: 19 address/power-key pairs) |
| CPU speed bin | SID chipid `0x0040`, bin `0xa` -> stock OPP column `0x000a0040` (1416 @1.06 V, 1512 @1.10 V) |
| Thermal calibration | vendor packed 12-bit layout at SID+0x2c: ft 31.2 C, sensor0 `0x8cb`, sensor1 `0x8d5`; SID+0x14 reads 0 on this chip |
| eMMC | ~29 GB; GPT and stock layout in the owner's backup |

## Where the facts come from

- **Stock device trees**: the kernel's (vendor_boot of Projector.20250731) and the dtbo; nodes `tvtop`, `motor_ctr`,
  `fan` (pwm-fan), `stk8ba58@18`, `rfkill/wlan`.
- **boot0**: both copies (LBA 16 and 256) of `backup/emmc-head-2713MiB.img`, parsed with the project's own
  `installer/h713/fex.py`; identical, already patched (tpr13 `0xb4016103`).
- **Vendor files**: `vendor:/etc/display/mips/display.bin` (size and SHA-256 checked against U-Boot's
  `h713_mips_fw_revs[]`), `vendor:/etc/tvconfig/panel_config/panel_config.ini` and the Reserve0 copy.
- **Read-only queries on the running stock system (2026-12-02)**: SID words via
  `/sys/bus/nvmem/devices/sunxi-sid0/nvmem`, `scaling_available_frequencies`, the accelerometer's
  `chipinfo`, bound I2C drivers on i2c-1 (stk83xx at 0x18 is the only real chip; kxtj3/lsm6dsr bind without one).
- **Reconstructed vendor drivers** (`re/vendor-drivers/src-reconstructed/`): pwm_fan, motor-control, stk83xx,
  sunxi_thermal, sun50i-cpufreq-nvmem.

## Checked offline

- `dtc` builds `sun50i-h713-hy450.dtb` (35 257 B) with the same single warning as the HY310's tree; the decompiled
  tree differs from the HY310's only in model, compatible and the accelerometer's compatible.
- DRAM: `dram_sun50iw12.c` computes 2048 MiB from para1 0x1104 (rows nibble 0x10, column field idx 3); para2's
  differing bits are not read; the SID clamp for chip id 0x0040 on DDR3 is 3072 MiB.

## Open until the first boot

1. DRAM training at 2 GiB under our SPL (the first board with 2 GiB).
2. The HDMI socket's receiver port (the HY310's 0 or the HY320's 1).
3. The AFBD handoff words (expected: the HY310's, same firmware).
4. Accelerometer axes and sign (three-pose measurement); `FEATURES` stays unset until then.
5. Whether the THS driver reads valid calibration on this chip (SID+0x14 is 0 here).
6. Boot path: FEL over the USB A-A cable, or the stock U-Boot USB-stick script with SMC `0x8000ff04`
   (wiki/own-os.md); nothing is written to the eMMC in either case.
