# Mainline Linux 6.18 on the HY450

The HY450 ships with a 32-bit Android 11 on a vendor kernel, 5.4.99, that stopped getting fixes years ago and
whose source was never published. This page covers the replacement: a current mainline Linux 6.18 LTS kernel,
built from an open H713 project, with a board profile we wrote for the HY450. Everything here is built and checked
offline; **nothing has booted on the projector yet**, and the first boot will happen in RAM over USB, with the
eMMC left alone.

## Contents

- [Why not just fix the vendor kernel](#why-not-just-fix-the-vendor-kernel)
- [The H713 mainline project](#the-h713-mainline-project)
- [What works upstream, and what doesn't](#what-works-upstream-and-what-doesnt)
- [Why 6.18 LTS and not something newer](#why-618-lts-and-not-something-newer)
- [The HY450 board profile](#the-hy450-board-profile)
- [DRAM: the 2 GB question](#dram-the-2-gb-question)
- [CPU and GPU operating points](#cpu-and-gpu-operating-points)
- [What we built](#what-we-built)
- [First boot plan: FEL into RAM](#first-boot-plan-fel-into-ram)
- [The cable-free alternative (USB stick)](#the-cable-free-alternative-usb-stick)
- [Open questions until the first boot](#open-questions-until-the-first-boot)
- [Safety rules](#safety-rules)
- [Raw notes and sources](#raw-notes-and-sources)

## Why not just fix the vendor kernel

The stock kernel is `Linux 5.4.99`, built in 2021 with a 2016 Linaro GCC, 32-bit ARM, with about 78 Allwinner
options compiled in. The 5.4 LTS line went on for roughly another 200 point releases before it reached end of
life. Our kernel has none of them, except whatever the vendor backported, which we can't see.

We looked hard for the source:

| Route | Result |
|---|---|
| Public Allwinner BSP for sun50iw12 / H713 / TV303 | Not found. No GitHub tree, no leaked SDK, nothing on Allwinner's portal |
| GPL request to the vendor | Possible, and the only way to the exact 5.4 tree. We chose to skip it for now |
| Rebuild from the kernel binary | The stock vmlinux carries full DWARF debug info, so we could recover the structure of every vendor driver ([vendor-driver-source](../docs/vendor-driver-source.md)). Useful for understanding, but a rebuilt 5.4 still leaves us on 5.4 |
| Hot-patch modules | Works on stock (we ship some), but only per bug and with real effort each time |

The deciding fact is simpler: the CPU is four Cortex-A53 cores, which are 64-bit. The stock system uses them as
32-bit cores. A new kernel is the only way to get both current security fixes and a 64-bit userspace, and the
Android HALs from the vendor are tied to their 5.4 BSP anyway. So if we leave the vendor kernel, we leave the
vendor Android with it. See [android-17.md](android-17.md) for what replaces it.

## The H713 mainline project

A small group has done the hard part. Two related public trees carry a full H713 port on top of Linux 6.18 LTS,
under GPL-2.0:

- **well0nez/allwinner-h713-linux** (the main project; forks by YuujiLab and minpeter)
- **cstenger/allwinner-h713-mainline** (6.18.38, arm64, cedrus video decoding)

At the time of writing the project is at commit `efc7719` (2026-11-23), tagged v0.97-beta: Linux 6.18.38 plus a
series of **376 patches**, with U-Boot, TF-A and crust built from source.

A few properties shape how we use it:

- **It's Linux, not Android.** The images are Debian 13 with Kodi, labwc and Firefox. Installing replaces Android
  entirely; there is no dual boot.
- **Vendor blobs come from your own dump.** The MIPS display co-processor firmware, the display tables and the
  Wi-Fi firmware are not redistributed; the installer takes them from the owner's device. That suits us: our
  [backup](backup-and-recovery.md) has all of them.
- **Recovery is designed in.** FEL mode, the eMMC exposed as a USB drive, byte-exact restore from the dump.
- **The installer refuses unknown boards.** A new board goes through `h713-install identify`, an issue on the
  project, a read-only `h713-probe`, a test image, and only then "verified".
- **The project's README says the code is AI-generated and not reviewed line by line.** We take that at face value:
  it's a reason to boot it in RAM first and read what we run, not a reason to avoid it.

The verified boards are the HY310, the HY200 (QZ713DF-A1) and the L018 (one of our older notes lists the
HY300PRO-G-EU instead of the HY200; we go with the newer list). **Every one of them has 1 GiB of DDR3.** The HY450
is not on the list, and no board with 2 GiB has ever booted this code.

## What works upstream, and what doesn't

This is the project's own status for its verified boards, as we read it, not something we have measured on our
unit.

| Area | Upstream state on verified boards | Notes for the HY450 |
|---|---|---|
| Display pipeline (ARM-MIPS IPC, panel) | Works | Our `display.bin` is byte-identical to the HY310's, panel raster identical |
| Keystone | Works: GPU homography warp, 1.78 ms per frame at 1080p, tilt sensor input | Our accelerometer is a different part (Sensortek, not the HY310's SC7A20) |
| Focus motor | Works | Same pins as the HY310 (PH4..PH7, end-stop PH14) |
| HDMI input | Works, including HDCP | Which receiver port our socket uses (0 or 1) is still open |
| HDMI audio | Works | |
| Video decode (cedrus) | H.264, HEVC, VP8, VP9, bit-exact, behind the IOMMU | |
| GPU | Panfrost on the Mali-G31, with the project's own clock/DVFS patches | See [gpu-drivers.md](gpu-drivers.md) |
| Wi-Fi | AIC8800 works | Ours is an AIC8800D80 on SDIO, same pins |
| Bluetooth | Works | |
| IR remote | Works | Same receiver pin (PL9) |
| Fan | Driven | The upstream tachometer reads 4860 rpm where our stock kernel reads 2430: a pulse-count factor of 2 to check |
| Thermal sensor calibration | Reads SID+0x14 | That word is 0 on our chip; the vendor stores calibration at SID+0x2c. Worth an upstream report |
| CPU frequency | Capped at 1296 MHz | Below our stock 1512 MHz; see [below](#cpu-and-gpu-operating-points) |
| Lamp dimming in software | Doesn't reach the LED | Same on stock: the brightness is set by a trimmer on the LED board ([hardware.md](hardware.md)) |
| crust (power management firmware) | Experimental | We keep the vendor ARISC firmware, which is the project default |
| 2 GiB DRAM | Never tested | Our board would be the first |

Two GPU caveats come from outside the project: Panfrost on the H616/H618/H700 family had GPU power-domain hangs
reported in March 2025, and the project's old "864 MHz GPU" figure turned out to be a mislabelled 432 MHz (the
PLL's divide-by-two wasn't modelled; fixed in patches 0268-0270). There is no real G31 overclock result on this
chip.

## Why 6.18 LTS and not something newer

We checked what was current on 2026-12-02:

| Line | Version | Relevance |
|---|---|---|
| kernel.org mainline | 7.4-rc5 | Development |
| kernel.org stable | 7.3.7 | Newest release |
| kernel.org longterm | **6.18.66**, 6.12.120, 6.6, 6.1 | 5.15 and 5.10 are end of life |
| Android common kernel for Android 17 | **android17-6.18** (6.18.39 at the branch head) | The only GKI line for Android 17; deprecated 2027-10-01 |
| Android common kernel, next | android18-7.3 | Exists already, for the next Android |
| H713 mainline project | 6.18.38 + 376 patches | No 7.x work seen |

So 6.18 is where three things line up: it is a long-term kernel, it is the kernel line Android 17 is built
against, and it is what the H713 patch series targets. The newest kernel that is technically reachable is 7.3,
which is Android 18's line. Getting there means rebasing 376 patches across five releases plus our GPU driver
port. That is worth doing when we move to Android 18 and not before. Features that only exist in the Android
common kernel (incremental FS and the like) are optional for an uncertified build like ours.

## The HY450 board profile

The pleasant surprise of this project: **the HY450 is electrically an HY310**, which is the project's
best-verified board. We compared the stock device trees, the boot0 DRAM parameters in our eMMC backup and a few
read-only queries on the running system:

| Item | HY450 | Same as HY310? |
|---|---|---|
| Display firmware `display.bin` | 1,256,216 B, sha256 `16c74a28...2ee9` | Yes, byte for byte (the "HY310 (QZ713 V3.1)" row) |
| Panel | project id `0x30`, 1920x1080 dual port, HTotal 2128, VTotal 1120, 143.0016 MHz | Yes |
| DRAM PHY words | tpr11/12 `0x44340000` / `0x6666`, tpr13 `0xb4016103` | Yes |
| DRAM size | **2 GiB** DDR3, para1 `0x1104`, para2 `0x08000000` | **No** (HY310 has 1 GiB) |
| Lamp/fan rail | PB5 | Yes |
| Fan tachometer | PH17 | Yes |
| Focus motor | PH4..PH7, limiter PH14 | Yes |
| IR receiver | PL9 | Yes |
| Wi-Fi | AIC8800D80, regon PM1, hostwake PM0 | Yes |
| Accelerometer | 0x18 on twi1, ID register 0x87, vendor name "stk8ba53" | **No**: it's the part the HY320 calls STK8BA58, so we use `sensortek,stk8ba58` |
| CPU speed bin | chipid `0x0040`, bin `0xa` | Our unit's own value |
| Thermal calibration | at SID+0x2c (ft 31.2 C) | SID+0x14 reads 0 here |

The profile is laid out exactly like the project's own board directories, so it can go upstream once it's
verified:

```
mods/mainline-hy450/
  boards/hy450/README.md, board.env, uboot.config, kernel.config
  u-boot/configs/hy450_defconfig
  u-boot/configs/fragments/h713_hy450test.config
  arch/arm64/boot/dts/allwinner/sun50i-h713-hy450.dts
```

- **Device tree:** `sun50i-h713-hy450` is the HY310's tree plus the HY320's accelerometer description. It
  compiles with `dtc` to 35,257 bytes, with the same single warning as the HY310's. Decompiled, it differs from the
  HY310's tree in exactly three places: model, compatible, and the accelerometer's compatible.
- **U-Boot:** `hy450_defconfig` is `hy310_defconfig` with five DRAM words and the board identity changed.
- **board.env:** `STATUS=profile-only`, `VERIFIED_BY=` empty, no installer profile yet, `FEATURES` deliberately
  unset until the accelerometer axes are measured. We kept the vendor ARISC firmware instead of crust.

## DRAM: the 2 GB question

This is the biggest unknown. All boards that ever ran this SPL have 1 GiB, and DRAM training is the first thing
that happens at power-on. Get it wrong and nothing else matters.

What we checked offline:

- boot0 sits in our eMMC backup in two copies (LBA 16 and LBA 256). Both are identical and already carry the
  patched tpr13 value. We parsed them with the project's own `fex.py`.
- The mainline SPL's DRAM code (`dram_sun50iw12.c`) computes **2048 MiB** from para1 `0x1104` (rows nibble 0x10,
  column field index 3), through the same code path every verified board takes.
- The bits in which our para2 differs are not read by that code.
- The SID clamp for chip id `0x0040` on DDR3 is 3072 MiB, so 2 GiB is not cut off.

It reads correctly on paper. Whether the training actually passes at 792 MHz with two Samsung chips on our board
is something only the first FEL boot will tell us. The test U-Boot prints the detected size before doing anything
else, and a failed training costs nothing but a power cycle.

## CPU and GPU operating points

Here our board is a step behind the HY310 profile it inherits, and it matters for an Android TV that is already
short on CPU.

| | Stock HY450 (measured) | HY450 6.18 DTB today |
|---|---|---|
| CPU top | **1512 MHz @ 1.10 V** (1416 @ 1.06 V) | **1296 MHz @ 1.06 V** |
| GPU | **700 MHz** fixed (pll-gpu reads 696) | **600 MHz** |
| GPU bin | `0x000a0040`: usable 174/232/348/700 MHz at 0.96 V | HY310 bin |

The stock vendor table offers 672/792/1008/1104/1200/1320/1416/1512 MHz on our unit, governed by schedutil.
1296 and 1392 have 0 uV in the vendor table and are not offered at all.

Why does upstream stop at 1296? Two reasons from the project's history:

1. **Memory corruption at 1416 MHz on an HY310.** cstenger's patch 0055 records it: 1416 MHz at 1.10 V
   corrupted kernel memory after tens of minutes of GPU plus display load at 78 C (crash within 40-90 s once it
   started, three times out of three). 1296 and 1200 ran 20-45 minutes clean. The HY310's own vendor table tops
   out at 1392 MHz, and 1416 has no voltage there. So the series caps at 1296.
2. **A speed-bin parsing issue.** The vendor's speed cell is 2 bytes, so the bin keys never matched and the upper
   OPPs resolved to 0 uV. On our unit the stock kernel reads a proper bin, and 1512 runs at a measured 1.10 V, so
   that particular problem does not apply to the HY450.

Our plan:

- Add HY450-specific OPPs that restore our unit's stock points: CPU 1416 and 1512 MHz, GPU 700 MHz, with the
  voltages our stock kernel uses.
- Validate them with the project's **45-minute GPU + display soak** (`tools/video/soak-display-only.sh`), not a short
  CPU benchmark. The HY310 failure only showed up after tens of minutes under combined load and heat, and a
  five-minute stress test would have passed it.
- Not go beyond 1512 MHz. vdd_cpu tops out at 1.16 V, which might allow about 1.6 GHz (+6 %), but H618 users
  report 1.63-1.75 GHz at 1.10-1.20 V as "unstable and froze too often". A heatsink is more useful for holding
  stock clocks than for raising them.

Until the soak passes, 1296 MHz is the safe default. That's slow, not dangerous.

## What we built

Everything was built in the project's own build container (Ubuntu 24.04, LLVM/clang 20.1.8, rootless podman in
WSL), against `efc7719` with our board added as the last patch in the series (`0900-arm64-dts-h713-add-the-hy450-board-dts.patch`).
The project's `boards/check.sh` is green with our board in it.

| Output | Size | What it is |
|---|---|---|
| `bl31.bin` | 53 KB | TF-A, project branch `sun50i-h713` (287dca2) |
| `u-boot-sunxi-with-spl-hy450test.bin` | | SPL + U-Boot, project branch `h713-hy310` (65d41a8), `hy450` base + `hy450test` role |
| `h713-kernel.fit` | 7.6 MB | Linux 6.18.38 + 376 patches, gzip Image at 0x48000000, config `conf-sun50i-h713-hy450` |
| `sun50i-h713-hy450.dtb` | 35,257 B | Our device tree |
| `sunxi-fel` | | FEL tool from the project's sunxi-tools branch (269dfa2) |
| modules | 51 | Built alongside the kernel |

The `hy450test` U-Boot role deserves a word. It's the project's `host` role (USB-A as host, no power gate, stops
at the prompt) with one extra guarantee: **no environment on the eMMC**. Every upstream role keeps its environment
at 7 MiB into the eMMC. On a board that still runs stock Android, nothing of ours may write there, not even a
stray `saveenv`. So the fragment sets:

```
CONFIG_ENV_IS_NOWHERE=y
# CONFIG_ENV_IS_IN_MMC is not set
# CONFIG_ENV_IS_IN_FAT is not set
# CONFIG_CMD_SAVEENV is not set
# CONFIG_H713_POWER_GATE is not set
```

We checked the resulting config: para1 `0x1104`, para2 `0x08000000`, DRAM at 792 MHz.

There is no root filesystem yet. The first boot only needs to reach a shell; a Debian rootfs on a USB stick comes
after that.

The GPU side (Mesa Panfrost for Android, the Arm kbase ports to 6.18) lives in [gpu-drivers.md](gpu-drivers.md).

## First boot plan: FEL into RAM

FEL is the Allwinner boot ROM's USB recovery mode. In FEL, the chip runs code that the PC sends over USB straight
into RAM. Nothing touches the eMMC unless you tell it to. That makes it the right way to try a kernel nobody has
ever run on this board: if it hangs, a power cycle brings back stock Android exactly as it was.

The catch is the cable. The HY450's USB port needs a **USB-A to USB-A** cable for FEL; a USB-A to USB-C adapter
setup does not work. We have ordered a USB 2.0 A-to-A cable and are waiting for it. Until it arrives, everything
on this page stays offline.

The planned sequence:

| Phase | Step | Pass criterion |
|---|---|---|
| P0 | Cable, find the UART pads, confirm FEL entry | `sunxi-fel version` sees the SoC |
| P1a | FEL-load SPL + U-Boot (`hy450test`) | DRAM trains, U-Boot reports 2048 MiB, prompt appears |
| P1b | FEL-load the FIT (kernel + DTB) and boot it from RAM | Kernel log on UART, all four cores up |
| P1c | Debian rootfs on a USB stick | Shell, `free` shows ~2 GB |
| P1d | Hardware bring-up | Panel 0x30 lights up, HDMI-in port found, Wi-Fi, IR, fan |
| P1e | OPP work | HY450 OPPs at 1416/1512 MHz and GPU 700 MHz survive the 45-minute soak |
| P1f | Upstream | Send the HY450 profile to the project |

Our estimate for P0 is about a week and for P1 three to six weeks of full-time work (estimate, not measured).

The dev loop keeps every device rule:

- Every test boot goes over FEL into RAM.
- System, vendor and userdata live on a USB stick.
- **The eMMC controller is disabled in the development device trees**, so even a buggy kernel can't write to it.
- HDCP keys and the MAC address are read from copies in our backup, not from the eMMC.
- Power-cycle without the cable means stock Android on slot A, untouched.
- No eMMC write of any kind until we decide to install, and that will be a separate, deliberate step using the
  installer's dump and restore.

## The cable-free alternative (USB stick)

While waiting for the cable we found a possible way to RAM-boot from a USB stick with the stock bootloader. This
is analysis of the bootloader binary, **not tested**, and the cable remains the only recovery if the eMMC boot
chain itself ever breaks.

What we know from disassembly and Ghidra:

- The stock U-Boot (32-bit, 92 commands) reads `update/auto_update.txt` from a FAT32 stick on a normal power-on.
  The documented use is a full IMAGEWTY flash, which writes the whole eMMC and may wipe the HDCP keys. **That is
  never part of a dev loop.**
- The script is parsed line by line into a fixed template:
  `fatload usb 0 0x45000000 <tok2>;<tok0> <tok1> 0x45000000 <tok3>`. A line whose fourth token is `firmware`
  triggers the IMAGEWTY burn. Lines split on spaces only; tabs and `;` pass through to U-Boot's normal parser, so
  real commands can ride in the first tokens. Tokens must stay under 64 bytes (there is no length check).
- Apart from blinking the LED, the routine writes nothing (no environment, no flags, no secure storage) unless a
  line names `firmware`. After the last line it powers off.
- U-Boot has `usb`, `fatload`, `fdt`, `bootm` and `source`, but no `go`, `booti` or `bootz`.
- The stock BL31 (TF-A v1.0, AArch64 EL3) implements an Allwinner SMC, `0x8000ff04`, whose mode 1 enters
  **AArch64 EL1 with x0 = DTB**: exactly the arm64 Linux boot protocol. U-Boot already uses it.

So the design is: load kernel and DTB from the stick to their own addresses, then `bootm` a tiny "standalone"
uImage stub that cleans the data cache and issues the SMC. Limits: the kernel runs under the stock BL31 rather
than the project's TF-A, so PSCI, SMP bring-up and power-off may behave differently (start single-core), and the
stock power-management firmware stays in charge. Bonus: stock boot0 has already trained the 2 GiB DRAM.

Before any real attempt, the script must never contain `sunxi_flash`, `mmc write`, `saveenv` or `env`, and the
dev kernel keeps the eMMC controller disabled. Recovery is a power cycle without the stick.

## Open questions until the first boot

1. DRAM training at 2 GiB under the mainline SPL.
2. The HDMI socket's receiver port (the HY310's 0 or the HY320's 1).
3. The AFBD handoff words (we expect the HY310's, since the display firmware is identical).
4. Accelerometer axes and sign, measured in three poses.
5. Whether the thermal driver gets valid calibration (SID+0x14 is 0 on our chip).
6. The fan tachometer factor of two.
7. HY450 OPPs and the soak test.

## Safety rules

These apply to everything on this page, and to the HY450 in general. We broke none of them so far and don't
intend to start.

1. **Make a full eMMC backup first** and verify it. Ours sits outside this repo; see
   [backup-and-recovery.md](backup-and-recovery.md).
2. **Never switch the A/B slot by hand.** Only a validated OTA that fills every slot-B partition, including env
   and Reserve0, may do that.
3. **Never run `fastboot oem lock`.**
4. **Never hand-edit the env partitions** (env_a / env_b). They carry a CRC and boot-critical settings.
5. **Only flash images built for board `h716m-tuna_p3`.** Plenty of "HY450" images online are for the H726 boards.
6. **Test new kernels over FEL in RAM first.** Our test U-Boot has no eMMC environment, and the dev device trees
   disable the eMMC controller.
7. Never put the `firmware` keyword in a USB-stick update script unless you mean to reflash the whole eMMC.

## Raw notes and sources

Our working notes, unedited:

- [own-os.md](../docs/own-os.md): the full own-OS research page (route, board profile, cable-free boot analysis,
  kernel choice)
- [kernel.md](../docs/kernel.md): the stock kernel, its embedded config, and the source-availability research
- [hardware.md](../docs/hardware.md): measured CPU/GPU operating points, overclock research
- [vendor-driver-source.md](../docs/vendor-driver-source.md): vendor drivers recovered from the DWARF vmlinux
- [roadmap.md](../docs/roadmap.md) and [log.md](../docs/log.md)
- Board profile and build outputs: [mods/mainline-hy450/](../mods/mainline-hy450/) (`boards/hy450/README.md`,
  `out/BUILD.txt`, `out/SHA256SUMS`)
- Scripts: [re/newos/](../re/newos/) (`10`..`26` board profile, `30`..`41` build, `89`/`90` kernel version,
  `125` OPP research); bootloader analysis in [re/bootloader/](../re/bootloader/)

External:

- https://github.com/well0nez/allwinner-h713-linux (commit `efc7719`, 2026-11-23)
- https://github.com/cstenger/allwinner-h713-mainline (patch 0055 for the 1416 MHz finding)
- https://www.kernel.org/ (versions as of 2026-12-02)
- https://source.android.com/docs/core/architecture/kernel/android-common (Android common kernel branches)
- DietPi forum, H618 overclocking (2025-05):
  https://dietpi.com/forum/t/orange-pi-zero-3-2w-overclocking-not-working/23367
