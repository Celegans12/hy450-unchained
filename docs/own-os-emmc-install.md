# Replacing stock: our Android on the eMMC (design, 2026-12-07)

Goal (user, 2026-12-07): power on -> logo -> Android boot animation -> home, like stock. No cable, no stick, no kernel
text. FEL must stay one command away for development (`adb reboot efex`).

## Boot chain, stock vs ours

| Step | Stock | Ours today (development) | Ours installed (plan) |
|---|---|---|---|
| Chip ROM | | | |
| boot0 (DRAM) | raw eMMC 0x2000 / 0x20000 | stock's | **stock's, untouched** |
| U-Boot + ATF + SCP + OP-TEE (sunxi-package) | raw eMMC 0xc00000 / 0x1004000 | ours over FEL (SPL + TF-A + U-Boot) | **stock's, untouched** |
| boot_a | stock kernel 5.4 | - | **our mainline U-Boot as a "kernel"** (chain-load) |
| kernel + DTB + ramdisk | boot_a / vendor_boot_a | ours over FEL | ours, from `hy450_boot` on the eMMC |
| Android | super (2 GiB) + UDISK | the USB stick (`hy450_*`) | `hy450_*` partitions carved from UDISK |

Everything below 36 MiB (boot0, the package, secure storage at 0x600000) stays as it is. Only GPT partitions change,
so a failed install is undone with fastboot/FEL and `backup/` (boot_a.img, GPT), never with a bootloader burn.

## FEL stays available (verified in stock boot0, re/bootloader/boot0_july.dis 0x105ac0)
- boot0 reads RTC general-purpose register 2 (`0x07090100 + 2*4 = 0x07090108`). `0x5aa5a55a` -> prints
  "eraly jump fel" and enters FEL. (`0x5aa55aa5` = crash-dump handshake, then FEL.)
- Our kernel: a reboot handler (in hy310-board-mgr) that writes 0x5aa5a55a to 0x07090108 for `reboot efex`.
  Then `adb reboot efex` from our Android works exactly like from stock.
- Still there: stock U-Boot fastboot (`reboot bootloader`: RTC code 0x5f), the pinhole, boot0's UART key '2'.

## Partitions (proposal)
Shrink UDISK (26.7 GiB) and add, with the stick's names so fstab and images stay the same:
`hy450_boot` 64 MiB (kernel, DTB, ramdisk, boot script), `hy450_system` 3 GiB, `hy450_vendor` 384 MiB,
`hy450_metadata` 16 MiB, `hy450_userdata` (rest). Stock partitions 1-25 stay (stock can be restored by flashing
boot_a back). With the stick and the eMMC both present the by-name links would clash: the installed system ignores
USB storage for these names (fstab by-name from mmcblk0 only) - to design.

## Open questions / work items
1. **Chain-load:** build our U-Boot as an arm64 "Linux Image" (CONFIG_LINUX_KERNEL_IMAGE_HEADER, position
   independent) packed into an Android boot image that stock U-Boot accepts (header version, load address,
   which DTB it passes - ours ignores it).
2. **Stock firmware underneath:** our kernel then runs on stock's ATF BL31 v1.0 (2024), OP-TEE and SCP instead of
   our TF-A. Check PSCI (cpu on/off, reset, poweroff), the SCP/AR100 interplay (standby), and the display: stock
   U-Boot has already started the display coprocessor (logo) before our U-Boot runs `h713_disp init`.
3. **Our U-Boot from the eMMC:** load kernel/DTB/ramdisk from `hy450_boot` instead of FEL; quiet boot (no
   console=tty0, loglevel low), logo kept on screen until the boot animation.
4. **FEL marker** in our kernel (above), plus `reboot bootloader` (RTC code for stock U-Boot fastboot; register to
   find in uboot_july.dis).
5. **Install tool:** GPT edit + image writes from FEL or fastboot, with read-back verification; restore path.

## Test path that writes nothing
Stock U-Boot's fastboot has `boot` (re/bootloader/REPORT.md): `adb reboot bootloader` on stock, then
`fastboot boot chain.img` runs our U-Boot from RAM -> our kernel -> Android from the stick. That proves items 1-3 on
the real stock firmware before any eMMC write. The eMMC write (item 5) comes only after that, with the user's OK.

## Findings 2026-12-07 03:10 (upstream H713 project, ~/build/h713/mainline)
- **U-Boot roles we can reuse:** `installer` (FEL-booted U-Boot that exposes the eMMC to the PC as a USB drive:
  `ums 0 mmc 1`) = install and restore tool with no fastboot needed; `release` = their shipping eMMC boot.
  Our `hy450fel` role already has the USB fastboot gadget.
- **Upstream's eMMC install replaces boot0** with their SPL (H713 DRAM driver replaying stock's BT0 sequence,
  `H713_SPL_FORCE_MMC` recovery option) and adds a **power gate** (mains-on -> standby LED, wait for the power
  key, like stock). That is option B, proven for Debian on the HY310.
- **U-Boot supports `LINUX_KERNEL_IMAGE_HEADER`** (arch/arm/Kconfig), needed for option A.

| | A: chain-load (preferred) | B: upstream style, own boot0 |
|---|---|---|
| Written | boot_a + new GPT partitions only | boot0 + package area too |
| Bootloader risk | none (stock boot0/U-Boot untouched) | a bad first stage needs the pinhole/FEL |
| FEL from Android | stock boot0 marker (RTC 0x07090108) | must be added to our SPL |
| Stock power-key standby | stock U-Boot does it | upstream power gate |
| Firmware under the kernel | stock BL31/OP-TEE/SCP (to verify) | our TF-A (what FEL boots today) |
| Test without writing | `fastboot boot` from stock U-Boot | FEL only |
Plan: try A first via `fastboot boot`; fall back to B if our kernel does not run well on stock's BL31/SCP.

## Chain-load mechanics (2026-12-07 03:50, from the 2026-12-02 offline analysis in own-os.md "Checked offline")
- Stock U-Boot and the stock kernel are **32-bit**; ours are arm64. Stock BL31 (ATF v1.0, EL3) implements
  `ARM_SVC_RUNNSOS` = SMC `0x8000ff04(entry, dtb, mode)`; **mode 1 = AArch64 EL1h with x0 = DTB** (the arm64
  Linux protocol). Stock U-Boot's kernel start already contains this path.
- Stock boot: `boot_normal=sunxi_flash read 45000000 boot;bootm 45000000` - the whole boot partition (64 MiB)
  lands at 0x45000000 and `bootm` runs it; `bootm` also runs a legacy uImage of type *standalone* as a plain jump.
- **Design A1 (no U-Boot of ours):** boot_a = [uImage standalone header][stub][kernel Image][our DTB][ramdisk].
  The stub (~50 instructions) copies the kernel to a 2 MiB-aligned address, places DTB and ramdisk (addresses
  baked into the DTB's /chosen initrd-start/end at build time), cleans the D-cache (BL31's RUNNSOS turns the
  EL1 MMU/caches off) and issues SMC 0x8000ff04(kernel, dtb, 1). Stock U-Boot has already started the display
  coprocessor and the logo; our afbd driver adopts the panel as the MIPS firmware left it (as it does after our
  own U-Boot). Kernel runs at EL1 on stock BL31/OP-TEE/SCP (no KVM; PSCI SMP to verify).
- **Design A2 (fallback):** the stub enters our arm64 U-Boot instead, which then runs `h713_disp init` and boots
  the kernel as over FEL today.
- **No-write test:** stock fastboot `boot` loads an image into RAM and boots it the same way -> A1 can be tested
  with `fastboot boot a1.img` from stock, Android from the stick, nothing written to the eMMC.
- Build items: the stub (assembly, standalone uImage via mkimage), an image packer script (re/newos/), kernel
  cmdline baked into the DTB (/chosen bootargs) without console=tty0 and with a quiet loglevel.
- **Memory map under stock firmware** (stock pkg DTB reserved-memory vs ours): stock BL31 @ 0x48000000 (0x180000)
  and OP-TEE @ 0x48600000 (0x100000) instead of our TF-A @ 0x40000000; the display-coprocessor regions
  (0x4b100000 firmware/cfg/TSE, 0x4bf41000 framebuffer, decd 0x4d941000, cpu_comm 0x4e300000) are the same.
  -> an install DTB variant with those two no-map regions instead of secure-bl31@40000000. Stock DTB also
  says psci-1.0 via smc (same interface our kernel uses).
- **Read size:** `sunxi_flash read 45000000 boot` from 0x45000000; a full 64 MiB read would reach BL31 at
  0x48000000. Safer form: boot_a keeps an Android boot-image header (`ANDROID!`, bounds the read) whose "kernel"
  is our AArch32 stub + payload; stock bootm's 32-bit kernel jump then lands in the stub, which issues RUNNSOS.
  To confirm in uboot_july.dis: how sunxi_flash sizes the read, and the kernel jump for a non-arm64 Android image.
- **Read size settled (uboot_july.dis 0x4a00cab4-0x4a00cb08):** `sunxi_flash read <addr> boot` reads the first
  64 sectors, then: `ANDROID!` -> size from the Android header; **uImage magic (0x27051956) -> exactly
  ih_size + 64 bytes**; anything else -> the whole partition (would run into BL31 at 0x48000000).
  => boot_a = legacy uImage, type standalone. Layout (A1): 0x45000000 header, 0x45000040 stub (AArch32),
  0x45200000 arm64 Image (2 MiB aligned, runs in place), then DTB and ramdisk; everything below 0x48000000
  (48 MiB budget). The stub cleans the D-cache and issues SMC 0x8000ff04(0x45200000, dtb, 1).
- **Built offline 2026-12-07 04:00 (untested on hardware):** `mods/emmc-install/stub.S` (216-byte AArch32 stub:
  set/way D-cache clean, SMC 0x8000ff10(dtb), SMC 0x8000ff04(kernel, dtb, 1)) and
  `mods/emmc-install/mkimage-hy450-chain.sh IMAGE DTB RAMDISK CMDLINE OUT` (layout from the Image header, DTB gets
  stock BL31/OP-TEE no-map regions instead of our TF-A one, /chosen bootargs + initrd range, uImage standalone
  via the project's mkimage). Test pack with tonight's kernel: 30.0 MiB uImage, kernel 0x45200000, DTB
  0x46c60000, ramdisk ending 0x46dff60a (limit 0x48000000); layout checked byte by byte.
- **Next (needs the user):** pack with the FEL ramdisk (Android ramdisk + /hy450 preinit and display modules, as
  175 builds it) and the usbhost DTB, then on stock `adb reboot bootloader` + `fastboot boot chain.img` with the
  stick in. Watch: does stock fastboot `boot` run a standalone uImage (else: `fastboot` stage then the stock
  `bootm` via its oem/run command), does the kernel reach the console/display, PSCI SMP on stock BL31.

## Partition plan, dry run (2026-12-07 05:20, re/newos/192_emmc_partition_plan.sh)
Model of the eMMC built from backup/ (primary GPT from emmc-head, backup GPT from gpt-backup-tail), changes applied
to the model only; the new GPT sectors are saved in ~/build/h713/emmc-plan/ for the install step.
| # | Partition | Size |
|---|---|---|
| 1-25 | stock, unchanged (checked identical) | |
| 26 | UDISK (stock userdata) | 26.7 GiB -> **2 GiB** (stock stays bootable as a fallback after a data reset) |
| 27-31 | hy450_boot 64 MiB, hy450_system 4 GiB, hy450_vendor 512 MiB, hy450_metadata 16 MiB, hy450_userdata 20.1 GiB | |
**Two traps found:**
- **Stock's GPT holds only 26 entries (LBA 2-8), all used, and stock boot0 starts at LBA 16** (byte 0x2000,
  eGON.BT0). A normal 128-entry table (LBA 2-33) would overwrite boot0. Sectors 9-15 are zero in the backup,
  so the table grows to **56 entries = LBA 2-15** (the most that fits); the script checks the table ends before
  LBA 16 and that the model's boot0 bytes are unchanged. The saved primary GPT is LBA 0-15 only.
- **sgdisk then sets FirstUsableLBA to 16**, declaring boot0, the packages and secure storage free space.
  `re/newos/gpt_first_usable.py` puts it back to 73728 in both headers (CRCs recomputed); gdisk: valid GPT.
**Before writing for real (user's OK):** check stock U-Boot and the stock kernel still find all partitions with a
56-entry table (boot stock once after writing only the new GPT, before any data); restore path = write back the
backup's LBA 0-8 and zero LBA 9-15 (never write the backup's LBA 16+ ranges blindly), plus the backup GPT tail.
