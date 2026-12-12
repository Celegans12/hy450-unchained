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

## Build 2e: chain images rev 2, stock fastboot answered, install tool (2026-12-11)
**Corrections to the sections above [C]:**
- **The boot slot is B, not A.** Stock runs slot b since OTA v3 (backup-20261202/cmdline.txt `androidboot.slot_suffix=_b`;
  misc bootloader_control a:14/1/1 b:15/1/1, read with `re/newos/misc_ab_slot.py`). Stock U-Boot reads `boot` + the
  slot suffix, so the chain image goes into **the active slot's boot partition** (boot_b today). The install tool
  reads misc, insists on `--slot` matching it, and saves the current boot_<slot> before writing. Wherever this page
  says boot_a, read "the active slot's boot partition".
- **mkimage-hy450-chain.sh rev 1 wrote the stock BL31/OP-TEE `reg` with 2+2 cells, but our /reserved-memory has
  #address-cells = #size-cells = 1**: the kernel would have read `<0 0x48000000>` + `<0 0x180000>` = a no-map region
  0..0x48000000, over the kernel itself. Rev 2 writes the cells the node declares (checked: `reg = <0x48000000
  0x180000>`, `<0x48600000 0x100000>`). The 2026-12-07 test pack had this bug; never boot it (images/hy450-chain.img).
- Display carveouts: ours (mips-firmware 0x4b100000+0xe41000, framebuf 0x4bf41000+0x1a00000, decoder 0x4d941000+0x1e000,
  viddec-info +0x2000, cpu-comm 0x4e300000+0x500000) cover stock's package-DTB regions exactly (0x4b100000+0x2841000,
  0x4d941000+0x20000, 0x4e300000+0x500000, 0x4bf41000+0x1a00000). uboot-scanout@6c100000 (our U-Boot's) stays reserved.

**Stock fastboot `boot`, read from uboot_july.dis 0x4a0446f2-0x4a0447b4 (the open question) [C, disassembly]:**
- Download buffer **0x41000000, at most 0x2000000 bytes** (`FAILdownload: data > buffer`; getvar max-download-size =
  0x02000000). `boot` needs > 2048 bytes, checks the **uImage magic at buffer + 0x800**, prints "start addr", answers
  OKAY, waits 1 s; if the string at buffer + 0x40 is non-empty it becomes `bootargs`; then `bootm 0x41000800`.
  No magic -> "Booting raw image.." + "do_go fail" without any jump. So the expected format is an **Android boot
  image v0 with page size 2048 whose kernel is a legacy uImage** ([I] what the fastboot host builds itself from a bare
  file, so a bare uImage would probably work too); our fastboot images carry the header themselves (mkbootimg).
- bootm's copy to the load address is limited by env `load_boot_len_max` (default 0x2000000) (0x4a01127a,
  "Image too large: increase CONFIG_SYS_BOOTM_LEN"); comp none and gzip only. From the boot partition the data
  already sit at the load address (0x45000040) -> no copy, no limit. `autostart` unset -> `blx ep` (ARM).
- => fastboot images: header page + uImage, total and payload <= 32 MiB; the boot-partition image has no such limit
  (48 MiB budget below BL31). Our payload is ~30 MB (kernel 26.9 MB + 3 MB ramdisk): it fits with ~2 MB to spare.
  If the kernel grows past it, gzip does not help (the 32 MiB limit is on the uncompressed copy).

**Chain images rev 2 (re/newos/191 + mods/emmc-install/mkimage-hy450-chain.sh, checked by re/newos/209):**
| image | format | cmdline | use |
|---|---|---|---|
| chain-usb.img | fastboot | stick, verbose (console=tty0, loglevel 7) | rehearsal |
| chain-usb-noidle.img | fastboot | as chain-usb + cpuidle.off=1 | rehearsal fallback if idle hangs on stock BL31 |
| chain-usb-quiet.img | fastboot | stick, quiet | logo -> boot animation check, still no write |
| chain-emmc-fastboot.img | fastboot | eMMC, quiet | test after the data phase, boot slot still stock |
| chain-emmc.img | uImage | eMMC, quiet | the active slot's boot partition |
- Layout: fastboot = load = 0x45200000 - (stub + DTB + ramdisk), kernel at 0x45200000 (no padding: rev 1 had 2 MiB
  of padding plus the kernel's BSS inside the image, 35 MB, too big for fastboot); boot partition = 0x45000040 stub,
  DTB, ramdisk, kernel at the next 2 MiB boundary. Kernel + BSS ends below 0x48000000 in both.
- **Boot disk by cmdline, one vendor image:** `hy450.root=usb|emmc` (preinit) and, for the eMMC,
  `androidboot.boot_devices=soc/4022000.mmc androidboot.boot_part_uuid=<hy450_boot GUID of the planned GPT>`.
  First-stage init (system/core/init devices.cpp, block_dev_initializer.cpp) links /dev/block/by-name/<name> only for
  partitions on a boot device; with boot_part_uuid set, the boot device is exactly the disk holding that partition
  (the MMC device path) and init runs **strict**: partitions on other disks (a stick with hy450_* names: type scsi)
  neither get by-name links nor satisfy the first-stage waits. With boot_devices alone a stick's same-named partition
  could still be taken off the wait list (non-strict), so boot_part_uuid is what makes shadowing impossible. The
  kernel puts PARTUUID in lowercase in the uevent (checked: a model of the planned GPT through a loop device shows
  31 partitions, p27 PARTNAME=hy450_boot PARTUUID=8f7f8aa6-...). The GUID is baked into chain-emmc*.img: if 192 is
  re-run (new random GUIDs) the chain images must be rebuilt; 210 refuses a mismatch.
- **Quiet boot:** no console=tty0, `loglevel=3 quiet`, **`drm_client_lib.active=`** (empty: no DRM client, so no
  fbdev emulation and fbcon never takes the panel; CONFIG_FRAMEBUFFER_CONSOLE_DEFERRED_TAKEOVER is off in our kernel,
  so with the default fbdev client the afbd probe would modeset a black console over the logo). The afbd driver
  itself touches nothing at probe (it adopts the running display; first scanout change at the composer's first
  commit = the boot animation). Preinit prints only to kmsg. [I] whether stock U-Boot's logo buffer lies in a reserved
  region (else the kernel may reuse it while the logo is shown: garbage until the boot animation) - chain-usb-quiet
  shows it.
- Preinit in eMMC mode: no stick wait, no USB listing; log snapshot + hy450log on the eMMC's hy450_boot, and
  hy450_bootlog.sh stops hy450log at post-fs (it rewrites the whole ring buffer every 3 s: fine on a stick, needless
  eMMC wear for a whole session).

## Install tool: re/newos/210_emmc_install.sh (2026-12-11, dry-run default; tested only against a model FILE)
- eMMC to the PC: upstream's **installer** U-Boot role builds for our board (re/newos/208 ->
  mainline/build/uboot-hy450-installer/u-boot-sunxi-with-spl.bin, sha256 49edf776...): FEL-loaded, ENV_IS_NOWHERE,
  `usb start` + `ums 0 mmc 1`; in our U-Boot DT mmc1 = mmc@4022000 = the eMMC [C, aliases]. (CMD_SAVEENV is on in the
  merged config but there is no env location: harmless.) Load: `sunxi-fel uboot u-boot-sunxi-with-spl.bin`, then
  usbipd-attach the new mass-storage device (VID 1f3a) to WSL. Not tried on the hardware.
- Usage (as root): `wsl -u root env HOME=~ bash re/newos/210_emmc_install.sh --target /dev/sdX --stick /dev/sdY
  --slot b [--phase gpt|data|boot|all] [--write]`; `--restore <dir> --write` writes the saved copies back.
- Checks (all phases, read-only): size = 61472768 sectors; LBA 0-15 = backup's stock GPT or the planned one; **GPT
  disk GUID = the backup's** (unique per disk: this projector); backup GPT tail = backup/ (or planned); partitions
  1-25 identical; both boot0 copies = backup (Feb) or July boot0_sdcard.fex (the OTA re-burned boot0 on 2026-11-30;
  else stop unless --accept-boot0; boot0 is never written); misc's active slot = --slot; the planned GPT's CRCs,
  backup header self-consistency, disk GUID, 1-25 = stock; the 2e image's sha256 vs images/*.sha256, its
  hy450_boot/system/vendor fit and are ext4; chain-emmc.img's sha256, uImage magic, size <= boot slot, and its
  boot_part_uuid = the planned hy450_boot GUID; the stick is not the eMMC, not mounted, metadata/userdata fit,
  read-only e2fsck.
- Phases: **gpt** (LBA 0-15 + last 15 sectors) -> boot stock once (56-entry table) -> **data** (boot/system/vendor from
  the image, metadata + userdata from the stick, e2fsck -fy + resize2fs userdata to 20567 MiB) -> `fastboot boot
  chain-emmc-fastboot.img` from stock (boot slot still stock) -> **boot** (chain-emmc.img to boot_<slot>, only if the
  hy450_* filesystems are there and system is the 2e image's). Every write is read back (buffers flushed, caches
  dropped on a block device) and compared by sha256. Before the first write: LBA 0-33, the last 34 sectors,
  boot_<slot> and misc go to device-audit/emmc-install-<date>/ with SHA256SUMS.
- **Restore path:** `fastboot flash boot_<slot> <restore>/boot_<slot>.img` from stock fastboot (also
  backup-20261202/boot_b.img if it matched), or `210 --restore <dir> --write` via the installer U-Boot (boot slot +
  stock GPT LBA 0-15 + the 34-sector tail). Stock's UDISK keeps only its first 2 GiB: stock Android needs a data reset
  after a restore. boot0, packages and secure storage are never touched.
- Verified offline: dry run and a full `--write` run against a sparse model file (backup head 240 MiB, current misc +
  boot_a/b from backup-20261202, the stock tail; 2c image as image and stick): all read-backs matched, userdata grew
  to 20567 MiB and is clean, sgdisk -v clean, Linux parses 31 partitions; a re-run sees "planned"/"already"; restore
  brought the model back to "stock" with boot_b = backup-20261202/boot_b.img. Model deleted afterwards.

## Rehearsal plan (no writes): build 2e on stock's firmware, Android from the stick
Files: ~/build/h713/emmc-plan/chain-*.img (+ .sha256, .layout; copy to the PC side for a Windows fastboot). Nothing
here writes the eMMC; after any failure a power-cycle boots stock as before.
1. **Logging first:** the stick carries 2e (190, keeps the login); its hy450_boot gets the preinit snapshot, hy450log
   and the Android bootlog (now capped: 3 boots / 20 MiB). Check free space on hy450_boot before the round.
2. Stock running (stick out). `adb reboot bootloader` -> stock fastboot (fastboot logo). A-A cable to the PC
   (usbipd for WSL, or Windows platform-tools). `fastboot getvar max-download-size` must say 0x02000000.
3. `fastboot boot chain-usb.img`. When fastboot reports it finished (stock answers OKAY, waits 1 s, copies, starts):
   **unplug the cable, then plug the stick into the same port** (preinit waits 60 s for it). Kernel text on the panel.
4. Checks once Android is up (`adb connect <ip>:5555`):
   - `cat /proc/cmdline` (hy450.root=usb, no boot_part_uuid); `dmesg | grep hy450-preinit` (mode usb, stick found);
     `dmesg | grep -iE "psci|reserved mem|stock-"` (PSCI from stock BL31, stock-bl31/stock-optee regions);
     `cat /sys/devices/system/cpu/online` = 0-3; MemTotal close to the FEL boots.
   - **CPU idle on stock BL31:** `cat /sys/devices/system/cpu/cpu*/cpuidle/state*/usage` twice, 60 s apart (rising on
     all four cores), temperature vs FEL (77 C idle), 30+ min incl. YouTube without a hang. A hang before Android:
     power-cycle, repeat with **chain-usb-noidle.img** (cpuidle.off=1) and note it.
   - **HDMI direct path:** HDMI source on, `getprop vendor.hwc.hdmi_ring` = on, **colour** without the manual gain
     (0920), `dmesg | grep "panel VTotal"`: "VTotal A -> B to follow the HDMI source" (0921 works on stock's display
     state) or "looks wrong, rate matching off" (the register differs under stock U-Boot: note the value).
   - V8 video: YouTube on the video plane (dmesg V8 line, colour), codec service CPU; audio (speaker, sound modes);
     Wi-Fi joins; BT remote; keystone/picture apps open.
   - Standby (power key: lamp + fan off, back on). `reboot -p`: powers off? (PSCI SYSTEM_OFF via stock BL31/SCP);
     power on -> stock boots. `adb reboot` -> stock boots. `adb reboot efex` (cable in) -> `sunxi-fel -l` shows the
     H713, then power-cycle. `adb reboot bootloader` -> stock fastboot? (our reboot-mode for "bootloader" is untested).
5. `fastboot boot chain-usb-quiet.img` the same way: the **fastboot logo** (stock shows fastbootlogo.bmp in this mode)
   must stay on the panel, without black or garbage, until the boot animation; note the seconds to the animation.
   The real boot logo is seen only after the install, but the mechanism is the same.
6. If `fastboot boot` is refused: "data > buffer" = image > 32 MiB (check `ls -l`); "invalid boot image" = < 2 KiB.
   No picture change and no Android after 2 min: power-cycle (stock boots), read the stick's hy450_boot:/hy450-log on
   the PC. No preinit snapshot at all = the kernel never reached the ramdisk (stub/SMC/BL31 hand-over): fall back to A2
   (stub -> our U-Boot) or B.
**Then the install, with the user's OK** (210, phases gpt -> stock boot check -> data -> `fastboot boot
chain-emmc-fastboot.img` (Android from the eMMC, stick out; then with the stick in: it must be ignored) -> boot).
- Open: after the install, stick boots (FEL 175, chain-usb, the stick's extlinux) still use the USB boot_devices in
  non-strict mode, so the eMMC's same-named partitions can take names off first-stage init's wait list; preinit's
  60 s stick wait (the stick is enumerated before /init runs) is what keeps this working. A fixed GUID for the
  stick's hy450_boot (163) + boot_part_uuid in boot.img would make stick boots strict too [not done].

## Install path 2 (2026-12-11, after the ums/Windows exposure damaged the GPT): the FEL RAM test writes the eMMC
- **No ums, no Windows block device ever.** The projector runs the FEL RAM test (Linux in RAM, eMMC read-only until a
  phase sets it rw); it pulls payloads over the USB network from a PC http server (`re/newos/216_emmc_serve.ps1`,
  http://10.45.0.2:8000, the PC's Python 3.14 has a Public-profile inbound allow rule) and writes with dd, then reads
  back by sha256. Device script `re/newos/215_emmc_install_device.sh`, uploaded as a file (the telnet shell cuts lines
  > ~1 KB) with `tools/ramtest_put.py`, phases `check` (read-only) / `gpt` / `data` / `restore`. Long phases run in
  the background on the device with a log.
- **GPT files** (device-audit/emmc-install-20261211/, SHA256SUMS): the Dec-7 planned GPT with two corrections:
  sector 0 = stock's protective MBR (sgdisk had written the disk size instead of 0xFFFFFFFF) and UDISK's attribute
  bit 63 restored (stock sets 0x8000000000000000 on every partition; sgdisk's resize dropped it). sgdisk -v clean.
  Restore files: stock LBA 0-15 (backup) + stock last 33 sectors.
- **Payloads** (`re/newos/214_emmc_payload.sh`, ~/build/h713/emmc-plan/payload, copy in images/emmc-payload):
  boot/system/vendor from build 2e (e453ac83), metadata + userdata from the stick snapshot
  stick-data-20261211-0631 (copy sha = stick: userdata 24e9f49d), userdata e2fsck -fy + resize2fs to 20567 MiB
  (clean). Raw sha256: boot 6207f32c, system 58d3e6b9, vendor 7aa172a2, metadata 69067c11, userdata 8ceb5bc6.
- **Rehearsal** (`re/newos/217_emmc_model_test.sh`): sparse model of this eMMC (stock GPT, July boot0, the
  backup-20261202 partitions at their offsets) on a loop device, the projector's own ARM busybox as the only tools
  (qemu-user-static binfmt in WSL), local http server. check / gpt (31 partitions, p27 hy450_boot) / restore (26) /
  gpt passed; refusals tested: this morning's damaged GPT -> gpt and data refuse, foreign disk GUID -> refuse.
  data passed for boot/system/vendor/metadata (read-back + e2fsck clean); userdata verified natively (gunzip sha = MANIFEST).

## Route B chosen (user, 2026-12-11): own bootloader, stock removed, whole eMMC ours
Why: stock `fastboot boot` cannot run our code (log 2026-12-11 ~09:30), so route A (chain-load through stock's
bootloader) has no no-write test and would add stock BL31 as an unknown. Route B uses the chain every one of our
boots already used (our SPL + TF-A 0033 + U-Boot), as upstream ships it on the HY310 (same SoC).
**Upstream base layout (external/u-boot configs/hy310_defconfig + fragments, read 2026-12-11):**
- SPL at LBA 0x10 (= boot0 copy A, byte 0x2000); U-Boot proper raw at sector 0x800 (1 MiB,
  SYS_MMCSD_RAW_MODE_U_BOOT_SECTOR); environment in the eMMC at 0x700000 (ENV_OFFSET, mmc 1). All in gaps of the
  stock raw layout: secure storage 0x600000-0x60E000, tuning 0xBF7000, vendor packages 0xC00000/0x1004000 untouched.
- Optional H713_VENDOR_CHAINLOAD: SPL starts the vendor boot0 from LBA 0x100 for one boot when an RTC marker asks
  (not needed once stock is gone). H713_POWER_GATE (role "release"): mains-on -> red standby, power key (PL4) ->
  boot; RTC GP5 "RUN1" makes warm resets skip the gate; env h713_gate=0 disables it; holding the key 3 s at mains-on
  bypasses it once. H713_SPL_FORCE_MMC: recovery SPL over FEL that loads U-Boot from eMMC (never ship).
- **Display data come from the eMMC:** `h713_disp`/`h713_mips` (arch/arm/mach-sunxi/h713_mips.c) read the vendor
  display artifacts with fs_read from the partition named bootloader_<slot> (slot from misc), `bootloader`, or
  `hy310-boot`; env `h713_mips_dev` / `h713_mips_path` override. Our FEL boots read them from stock's bootloader_b.
**Files to carry over into hy450_boot (ext4 is fine, fs_read uses FS_TYPE_ANY)** - from backup-20261202:
  bootloader_b (FAT): mips/{display.bin, LogoRegData.bin, database.TSE, ProjectID_0x00*.TSE (ours 0x0034),
  pq_custom.TSE, projecttable.TSE, display_cfg.xml}, bootlogo.bmp, fastbootlogo.bmp (fonts/wavefile/bat not
  needed); Reserve0_b (FAT): panel_config.ini (our panel timing), pq_colortemp.ini, prj_mode.
**Our Android needs no stock partition at runtime** (no by-name/mmcblk0p/Reserve0/oem reference in
mods/android-hy450; vendor ships its own arisc/edid/hdcp22 firmware). MAC = HMAC(SID); no Widevine keybox.
**Plan (offline first, each write round with the user's OK):**
1. U-Boot eMMC role for the HY450 (base hy450 + release-like): env in mmc at 0x700000 or ENV_IS_NOWHERE with a
   fixed bootcmd; bootcmd = display init from hy450_boot (h713_mips_dev = hy450_boot's partition, path mips) ->
   ext4load kernel/DTB/ramdisk from hy450_boot -> booti with the eMMC cmdline (boot_part_uuid strict mode);
   power gate on; FEL marker + `reboot bootloader` behaviour kept. TF-A 0033 (CPU idle) inside.
2. New GPT: raw area 0-36 MiB kept as it is (first usable 73728, 56-entry table ending before LBA 16), our five
   partitions over the rest (userdata ~28 GB instead of 20.1).
3. hy450_boot content: Image, DTB, ramdisk (eMMC cmdline), mips/ + panel files above, boot script.
4. Full backup of today's stock first (everything but UDISK, ~2.7 GB, read-only over the RAM test; the Nov-30
   head is pre-July and the Dec-2 set has no super), so a restore gives exactly today's stock.
5. Install via the RAM test (215 extended: SPL to LBA 16, U-Boot to 1 MiB, GPT, data), model rehearsal first.
   Recovery at every stage: FEL is in the SoC ROM (pinhole / `reboot efex`); restore from the full backup.
**Bootloader built (2026-12-11 ~10:00, re/newos/219_build_emmc_uboot.sh, role fragment
mods/mainline-hy450/u-boot/configs/fragments/h713_hy450emmc.config -> mainline/build/uboot-hy450-emmc):**
- spl/sunxi-spl.bin (32 KiB, eGON, sha256 1c1f17d1...) -> LBA 0x10, ends 0xA000 (vendor boot0 copy B at 0x20000
  untouched). **Byte-identical to the FEL hy450test SPL** that ran on every FEL boot, when built with that build's
  SOURCE_DATE_EPOCH (2026-12-07 22:14:48 UTC; the build stamp otherwise reorders merged strings: ~500 bytes of
  string data and pointers, no code). Needs H713_VENDOR_CHAINLOAD=y as in the base (inert unless RTC GP7 =
  0x001db007).
- u-boot.itb (941056 B, sha256 d5429da9...) = combined image minus the first 32 KiB -> sector 0x800 (1 MiB), ends
  0x1E5C00 (< secure storage 0x600000). FIT: U-Boot @0x4a000000, TF-A = build/out/bl31.bin byte-identical (0033,
  CPU idle), empty SCP, DT sun50i-h713-hy310 (as in the FEL roles).
- Config: ENV_IS_NOWHERE, no saveenv, no power gate (first install), no ums (CMD_USB_MASS_STORAGE /
  USB_FUNCTION_MASS_STORAGE off: today's GPT damage), FASTBOOT_FLASH on from the base (only after an explicit
  fastboot session: recovery tool), BOOTDELAY -2. bootcmd: h713_mips_dev=1#hy450_boot, h713_mips_path=mips,
  `h713_disp init 0x30 logo` (as every FEL boot), `ext4load mmc 1:1 0x43100000 boot.scr` + source; any failure ->
  `run fel` (FEL flag + reset: recovery without the pinhole). => hy450_boot must be partition 1 of the new GPT and
  hold mips/, bootlogo.bmp, panel files, boot.scr, Image, DTB, ramdisk.
**Route B GPT + hy450_boot (2026-12-11 ~10:00, re/newos/220_route_b_gpt_boot.sh; files in
device-audit/emmc-install-20261211/route-b/ and ~/build/h713/emmc-b/):**
- GPT (sgdisk on a sparse model + gpt_first_usable.py, stock sector 0 as protective MBR): disk GUID unchanged
  (ab6f3888-...: the install script's identity check still applies), 56 entries in LBA 2-15 (before the SPL at
  LBA 16), first usable 73728, last usable 61472752; 1 hy450_boot 128 MiB (73728) | 2 hy450_system 4 GiB |
  3 hy450_vendor 512 MiB | 4 hy450_metadata 16 MiB | 5 hy450_userdata 25227 MiB (24.6 GiB; the eMMC is 29.3 GiB,
  so "~28 GB" said in chat was wrong). Partition GUIDs of the 12-07 plan (hy450_boot 8f7f8aa6-... = cmdline
  boot_part_uuid). Both copies' CRCs, table end, MBR, disk GUID checked by the script; sgdisk -v clean (only the
  intended gap note).
- hy450_boot (ext4 128 MiB, from 2e's boot partition, resized): Image + hy450.dtb (= staged kernel / chain base
  DTB: ramp delay 25, our secure-bl31@40000000), ramdisk.img = chain-work's extended ramdisk (preinit, busybox,
  hy450log, display modules), boot.cmd/boot.scr (verbose first boot: 2e eMMC cmdline + console=tty0 loglevel=7;
  booti 0x40080000 / ramdisk 0x4FF00000 / DTB 0x4FA00000 as the FEL boots; failure -> run fel), mips/ (19 files),
  bootlogo.bmp, fastbootlogo.bmp, panel_config.ini (ProjectID = 48 = 0x30, as our h713_disp call),
  pq_colortemp.ini (all sha256-checked against backup-20261202). extlinux and the plain ramdisk removed. U-Boot's
  ext4 reader handles the features (incompat: filetype, extent, 64bit, flex_bg; metadata_csum read lazily).
  preinit finds hy450_boot by PARTNAME; Android by name via boot_part_uuid: numbers/sizes do not matter.
- Payloads (~/build/h713/emmc-b/payload; 214 with P= and USERDATA_MB=25227): hy450_boot f09770e2 (128 MiB),
  system 58d3e6b9, vendor 7aa172a2, metadata 69067c11 (unchanged), userdata regrown to 25227 MiB from the stick
  snapshot (e2fsck clean before/after), spl.bin 1c1f17d1, u-boot.itb d5429da9.
**Route B install tooling + rehearsal (2026-12-11 ~10:20):**
- Device script re/newos/222_emmc_install_b.sh (busybox, uploaded as /tmp/inst.sh): check | backup-sha | rawboot |
  gpt | data | restore. Order enforced: rawboot (SPL LBA 16 + u-boot.itb sector 2048) before gpt, so a power loss
  between phases leaves our U-Boot, which falls into FEL when hy450_boot is missing; gpt refuses unless our SPL/ITB
  are in place; data only on the route-B GPT. Identity = size + disk GUID; GPT state stock/routeb/other by sha; SPL
  state vendor-july/ours; ITB area zero/ours (stock 1 MiB..+1838 sectors is zero, checked on backup/). Keep area
  2-36 MiB (secure storage, tuning, packages, env slot) hashed before and checked after every write phase.
- Backup = head LBA 0..5555199 (2712.5 MiB: raw area + all stock partitions incl. super, up to UDISK) + tail (last
  34 sectors), uncompressed, pulled by the PC through a read-only CGI (re/newos/222_emmcread.cgi ->
  /www/cgi-bin/emmcread?bs=&skip=&count=, numbers only) and accepted only if the device's own sha256 of the same
  ranges matches (BACKUP.SUMS). Restore writes both back = today's stock exactly (UDISK content is ours by then:
  stock Android would need a data reset).
- PC side re/newos/223_route_b_pc.ps1: prepare (images/emmc-b-payload + MANIFEST) | upload | backup | serve.
- Rehearsal re/newos/224_emmc_b_model_test.sh (model: first 36 MiB of backup/, July boot0, backup-20261202
  partitions, stock GPT; projector's busybox under qemu): check, CGI backup (download = device sha = model start),
  gpt refused before rawboot, rawboot (+ rerun), gpt (5 partitions), data (boot/vendor/metadata; e2fsck clean),
  check (routeb/ours/ours, keep hash unchanged), restore -> **model identical to its start (head + tail)**.
  Refusals (rerun with the loop device writable; the first run's tamper writes had hit the read-only device):
  foreign GUID, this morning's damaged GPT, data on stock GPT, unknown first stage at LBA 16, data in the U-Boot
  area, CGI junk/missing params -> all refused. System/userdata not rewritten in the model (emulated gunzip;
  same code path, verified natively in step 0).
**Device rounds (2026-12-11):** round 1 read-only full backup (backup.md); **install round 12:35-13:30 done**: rawboot,
gpt, data all read back, keep area 748f2ed2... unchanged throughout; final check GPT routeb / SPL ours / ITB ours.
The data phase's "already written?" pre-hash costs ~13 min on userdata (skip it for a fresh install next time).
Start long device jobs as `(cmd > log 2>&1 < /dev/null &)` (no nohup; ramtest_shell joins lines with "; ").
**Quiet boot + power gate, prepared (2026-12-11 ~14:45; not yet written):**
- Quiet: boot.scr only (hy450_boot is mounted rw in Android at /mnt/vendor/hy450log, which also holds the boot logs
  hy450-log/: so the file is replaced, never the partition). bootargs = 2e cmdline-emmc + printk.devkmsg=on
  log_buf_len=4M (console=tty0 and loglevel=7 dropped; `loglevel=3 quiet drm_client_lib.active=` back). boot-quiet.scr
  c1681f7d; the current boot-verbose.scr f126f816 kept for rollback.
- Gate: role fragment h713_hy450emmcgate.config (= hy450emmc + H713_POWER_GATE + _IR), built with
  `R=hy450emmcgate OUT=hy450-emmc-gate 219` -> u-boot.itb 5cc5b976 (same size, TF-A at the same offset 875008, 16 gate
  strings); **SPL byte-identical (1c1f17d1), so only the 1838 ITB sectors change.** HY450 fit checked: power key PL4
  (vendor sunxi-keyboard, vendor-driver-source.md), remote NEC 0x02/0x1d is one of the two the gate decodes; our
  TF-A 0033 writes GP5 "GATE" + reset on power off; no crust on the ARISC -> the gate loop waits on key + remote.
  Unknown until tested: the HY450 standby LED colour with PB5 low, and whether the IR receiver sits on PL9.
  Bypass: hold the power key while plugging in mains (3 s). No env (h713_gate=0 not available).
- Write path: from Android as root, no FEL round: re/newos/225_quiet_gate.sh check|write|rollback (files in
  /data/local/tmp/qg, from device-audit/emmc-install-20261211/route-b/quiet-gate). All checks (identity, GPT, SPL,
  file shas, known ITB/boot.scr state) before the first write; boot.scr via copy + rename; ITB read back, SPL and
  keep area re-hashed. Model rehearsal: write, rerun, rollback -> model identical to its start; refusals (foreign
  GUID, unknown ITB -> boot.scr untouched, bad file, wrong boot dir). Device `check` (toybox) clean: ITB nogate, SCR
  verbose, keep 748f2ed2...
- Recovery if the gate never opens: key held at mains-on (bypass) -> Android -> `225 rollback`; else pinhole FEL ->
  RAM test -> write u-boot-nogate.itb at sector 2048.
**Quiet boot + power gate verified (2026-12-11 ~15:05, user):** standby LED red at mains-on, power key -> blue + quiet
boot, restart boots through, `reboot -p` -> standby, the remote's power key wakes it from the gate. Open: no power-off
entry in our TvSettings menu (only Restart); power off is `adb shell reboot -p` for now.

## Updating the installed system without FEL: one-shot update boot (2026-12-12 night)
For every build after the install, so no cable swap or RAM test is needed. Offline-built and model-tested; **not yet
run on the device** (the first run needs the user's OK: it writes hy450_system and hy450_vendor).
- **Updater** `mods/mainline-hy450/usbhost/hy450update` (busybox sh, in the new ramdisk via 191; preinit runs it only
  when the cmdline has `hy450.update=1`, eMMC mode, before Android's first stage, so system/vendor are not mounted).
  Order: (1) verify everything (UPDATE.SUMS copied into the ramdisk; .gz images on userdata, boot files on
  hy450_boot:/update, sizes vs partitions) - any mismatch: nothing written, exit 2, preinit `reboot -f` -> the old
  build (GP4 is already cleared); (2) per partition `gunzip | dd conv=fsync`, page cache dropped, read back against
  the raw sha, one retry, skipped if already equal; (3) boot files: current -> `<file>.prev`, update/<file> ->
  `<file>` (renames, no extra space), read back. Result: hy450_boot:/hy450-log/update-result.txt (DONE / REFUSED /
  FAILED) + update.log. exit 0 -> Android of the new build boots on.
- **Update boot**: the try-once hook (boot.scr 4aecf7f7, RTC GP4 "TEST") sources test/boot.scr = the payload's
  update.scr: the installed quiet bootargs + `hy450.update=1`, loading update/Image, update/hy450.dtb,
  update/ramdisk.img. /data is not encrypted (fstab has no fileencryption), so the updater reads
  /data/local/tmp/hy450-update directly (ext4, read-only mount).
- **Tools**: `re/newos/231_update_payload.sh` (LABEL=..., WSL as root: payload into images/update-<label>/ from the
  USB image + chain-work; checks the ramdisk carries the current hy450update and the installed bootargs match the
  new cmdline) -> `re/newos/229_stage_update.sh check|stage|arm|result <label>` (Git Bash + adb; `stage` copies
  files only and sha-checks them on the device; `arm` = THE WRITE: arms GP4 and reboots; `result` shows the log
  and removes the staged .gz).
- **Model test** `re/newos/230_update_model_test.sh` (loop-device model of the route-B layout, the projector's
  busybox under qemu): no SUMS / bad .gz sha / image larger than its partition -> refused, partitions and boot
  files untouched, nothing left mounted; full update -> both partitions = new images, boot files moved, .prev
  kept, DONE; rerun -> refused (update/ empty), nothing written. FAILS=0 (2026-12-12 04:25). Bug found and fixed
  on the way: reading UPDATE.SUMS from userdata in the loop kept it busy at unmount.
- Expected time on the device: ~3 GiB system + 384 MiB vendor (gunzip + write + read back + pre-check), a few
  minutes with the logo on the panel. U-Boot starts no watchdog (CONFIG_WATCHDOG_AUTOSTART off), so a long preinit
  is safe.
- **Rollback**: boot files only: `cd /mnt/vendor/hy450log; mv Image.prev Image` (and hy450.dtb, ramdisk.img,
  bootlogo.bmp). system/vendor of the previous build are not kept on the device: a failed partition write means
  FEL + 222 data with the previous payload (images/emmc-b-payload has 2e's).
