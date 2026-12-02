# Tools

The tools we used on the HY450 and the ones we wrote along the way: what each does, where it lives in
this repo and how to run it. Almost all of the work was done with ADB over Wi-Fi, Python and a WSL
Ubuntu box on a Windows PC, without opening the case and, until recently, without a USB cable.

Our own scripts are small, single-purpose and mostly dependency-free. Read them before you run them.
That's good advice for any script from the internet, and these were written for one specific
projector.

## Contents

- [The setup](#the-setup)
- [Third-party tools](#third-party-tools)
- [Talking to the device: ADB habits](#talking-to-the-device-adb-habits)
- [Firmware image tools](#firmware-image-tools)
- [OTA tools](#ota-tools)
- [Bootloader and eMMC tools](#bootloader-and-emmc-tools)
- [Device audit scripts](#device-audit-scripts)
- [Reverse-engineering folders](#reverse-engineering-folders)
- [Kernel module kit](#kernel-module-kit)
- [Building the Magisk module and Guard](#building-the-magisk-module-and-guard)
- [Gotchas](#gotchas)
- [Raw notes and sources](#raw-notes-and-sources)

## The setup

| Machine | What runs there |
|---|---|
| Windows PC | Android platform-tools (`adb`, `fastboot`), Python 3, PowerShell |
| WSL Ubuntu on the same PC | Everything that needs Linux: firmware unpacking, OTA building and checking, jadx, Ghidra, the kernel module kit, the mainline build container |
| The projector | Shell scripts pushed over ADB to `/data/local/tmp` and run there |

Nothing exotic. The one piece of hardware we eventually needed is a **USB 2.0 A-to-A cable** for
fastboot and FEL. An A-to-C cable to a PC's USB-C port doesn't work: both ends are USB hosts.

## Third-party tools

| Tool | Version we used | What for |
|---|---|---|
| Android platform-tools | 37.0.3 (winget `Google.PlatformTools`) | `adb` over Wi-Fi, later `fastboot` |
| Python | 3.14 on Windows, system Python 3 in WSL | All our analysis scripts |
| jadx | 1.5.7 | Decompiling vendor apps and `framework.jar` / `services.jar` for diffs |
| Ghidra | 12.2 with OpenJDK 25 | Decompiling the stock U-Boot and 2,121 vendor kernel functions from the debug `vmlinux` |
| bsdiff / bspatch, puffin | Built from AOSP android11-release source | Applying the vendor's incremental OTA on the PC |
| `paycheck.py` | AOSP android13 `update_engine` scripts | Validating our payloads (patched to accept 512-byte RSA-4096 signatures) |
| avbtool | AOSP | Reading vbmeta and AVB footers |
| `lz4` | | Rebuilding the original boot ramdisk (`lz4 -l -12`) |
| Magisk | v31.1, official GitHub release | Root, via a boot image patched on the device |
| Arm GNU Toolchain | 10.3-2021.07 (`arm-none-linux-gnueabihf`) | Building kernel modules for the stock 32-bit kernel |
| podman | | The container for the mainline Linux / U-Boot build |
| VLC | | Playing test videos on the device (the stock player won't open files from ADB) |

Tools we know about but haven't needed yet: `delta_generator` (AOSP's payload generator; we wrote our
own instead), PhoenixSuit / PhoenixUSBPro (Allwinner's USB flasher), sunxi-fel / xfel (FEL; stock
sunxi-tools needs patches for this SoC), `awimg.py` from well0nez/magcubic-root and imagewty-tool for
repacking IMAGEWTY images.

## Talking to the device: ADB habits

Enable ADB on the projector: Settings → About → click "Device model" five times → ADB toggle in
developer options. Then from the PC:

```
adb connect <projector-ip>:5555
adb shell getprop ro.build.display.id
```

The projector advertises itself over mDNS, so `adb mdns services` finds the address if you don't know
it. ADB over the network is on port 5555 on stock firmware, which is convenient for us and for anyone
else on your network. Our hardening module has an opt-in flag (`adb_lan_off`) to close it when we're
not working on the device.

How we run anything non-trivial on the device:

```
adb push some-check.sh /data/local/tmp/
adb shell sh /data/local/tmp/some-check.sh > some-check.txt
```

Writing the commands into a `.sh` file instead of `adb shell "..."` avoids every quoting problem
PowerShell can invent (see [Gotchas](#gotchas)). Most scripts in [`../device-audit/`](../device-audit/)
are written this way and save their output next to themselves as `.txt` (the outputs aren't
published; they contain unit-specific data).

For root, after Magisk: on this TV build Magisk refuses `su` from ADB at first without even showing a
prompt. We granted the shell root once in the Magisk app (Superuser → Shell); since then
`su -c sh /data/local/tmp/x.sh` works. Installing a module from the app's file picker needs the remote
or `input keyevent` DPAD presses; screen taps from ADB don't select files in that picker.

## Firmware image tools

**`awimg_list.py`** lists, and optionally extracts, the entries of an Allwinner IMAGEWTY full image
(unencrypted). It handles both descriptor layouts we've met, picking the one whose name field is
printable, since the header version alone doesn't decide it.

```
python -I awimg_list.py image.img                         # list entries
python -I awimg_list.py image.img outdir boot.fex env.fex # extract the named ones
```

**[`lp_extract.py`](../re/newos/lp_extract.py)** reads the dynamic-partition (LP) metadata in a raw
`super` image, lists the logical partitions with their sizes and extents, and extracts the ones you
name. Zero extents are skipped (sparse output). It wants a raw image; if yours is in Android sparse
format, convert it first (`simg2img` does that). We worked from a decompressed copy of the factory
image's super.

```
python -I lp_extract.py super.raw                          # list
python -I lp_extract.py super.raw outdir system_a vendor_a # extract
```

`lp_unpack.py` in the device-audit set is its older sibling and does the same job.

**`unmagisk_boot.py`** + **`footer2.py`** (in [`../mods/firmware/`](../mods/firmware/)) rebuild an
original boot image from a Magisk-patched header-v3 boot. Magisk keeps the original `init` and a list
of added files; the script rebuilds the ramdisk the way AOSP `mkbootfs` does and compresses it with
`lz4 -l -12`. If the result is byte-exact, its SHA-256 equals the vbmeta descriptor digest, which the
script checks when you pass it the expected digest. We used it to recover the vendor's original July
boot from the androidpctv image.

```
unmagisk_boot.py magisk_boot.img out_boot.img [expected_digest_hex used_size]
```

**`avb_info.py`** dumps the hash and hashtree descriptors from vbmeta images (root digest, salt,
chained partitions). **`verify_verity.py`** / **`verity_root.py`** compute the dm-verity root over a
filesystem image and look it up in vbmeta. One thing that cost us time: dm-verity with SHA-1 pads each
digest to 32 bytes when building the tree. Without that padding, nothing ever matches.

Some helpers for identifying images: `identify-androidpctv.sh` and `identify2.sh` to `identify5.sh` in
[`../mods/firmware/`](../mods/firmware/) (build props, kernel version, board name), `dt-extract.sh` and
`dt-grep.py` for device trees, and `bootres-compare.sh` / `reserve0-diff.py` for the FAT partitions.

## OTA tools

**`payload_manifest.py`** reads a `payload.bin` manifest without extracting anything: every partition
the update touches, its new size and hash, operation counts by type and the dynamic partition groups.
Good for a first look at any A/B update.

**`apply_payload.py`** applies an incremental A/B payload to partition images on the PC. It checks
every source partition against the payload's expected "before" hash and every result against the
expected "after" hash, using bspatch and puffin built from AOSP. In WSL:

```
python3 apply_payload.py update.zip outdir boot=boot_a.img system=system_a.img ...
```

We wrapped it in `run-apply.sh` for the vendor update. It also applies full payloads, which is how we
check our own builds (apply, then `cmp` every partition with its source).

**`ota_changed_blocks.py`**, `map_blocks.sh`: a rough mapping from changed blocks to files. Superseded
by applying the update and diffing the file trees, which is what **`tree-diff.sh`**, **`text-diff.sh`**
and **`decompile.sh`** (jadx + diff) do.

**[`gen_payload.py`](../mods/firmware/gen_payload.py)** generates a signed full A/B payload: `REPLACE`
/ `REPLACE_XZ` operations in 2 MiB chunks, Virtual A/B group and snapshot flag, payload and metadata
signed with RSASSA-PKCS1-v1_5 / SHA-256. See [custom-ota.md](custom-ota.md#building-a-payload) for a
full command line.

**`make-custom-zip.py`** / **`make-custom-zip-july.py`** build the Allwinner `custom.zip` that the
update path insists on, padded to 4 KiB inside the zip comment. **`v3-vendor-boot.py`** edits only the
2048-byte command-line field of a header-v3 `vendor_boot`. **`build-v0.sh`** to **`build-v3.sh`** put
it all together, and **`validate-v0.sh`** / **`verify-v0-ourkey.sh`** / **`check-rsa4096.sh`** run the
paycheck and PC-apply checks.

On the device side: **`check-ota-key.sh`** and **`check-platform-key.sh`** compare the certificates
the device trusts with the public AOSP test keys. That's how we confirmed the test-key problem in the
first place. **`ota-v3-precheck.sh`**, **`ota-v3-verify.sh`** and **`ota-bench.sh`** are the before
and after checks for the v3 install.

## Bootloader and eMMC tools

All in [`../re/bootloader/`](../re/bootloader/) and [`../re/emmc/`](../re/emmc/), offline only.

**[`envtool.py`](../re/bootloader/envtool.py)** reads and writes the U-Boot environment format used in
`env.fex` and `env_a`/`env_b`: CRC32 at `[0:4]` over `[4:0x20000]`, key=value strings from byte 5.

```
envtool.py dump env.img
envtool.py set in.img out.img bootdelay=3 SOMEKEY=     # empty value deletes the key
```

It reproduces the factory env byte for byte. That makes it a tool for building `env.fex` for an OTA,
not for editing the device. Never write its output to the env partitions by hand (see
[backup-and-recovery.md](backup-and-recovery.md#hand-editing-env_a--env_b)).

| Script | What it does |
|---|---|
| [`boot0.py`](../re/bootloader/boot0.py) | Parses an `eGON.BT0` header and checks its sum32 (stamp `0x5F0A6C39` at +0x0C) |
| [`pkg.py`](../re/bootloader/pkg.py) | Parses and splits a sunxi-package (U-Boot, BL31, SCP, OP-TEE, DTB) and checks `add_sum` |
| `envcrc.py` | The CRC experiment that led to `envtool.py` |
| `cmds.py`, `xref.py`, `kref.py`, `annot.py`, `pic_annot.py` | Helpers for reading the U-Boot disassembly: command table, cross references, annotations |
| `s36_ghidra_uboot.sh` | Imports the July U-Boot into Ghidra (headless, Thumb at `0x4a000000`) and decompiles the USB-stick update routines |
| [`a1_map.py`](../re/emmc/a1_map.py) | Read-only map of the eMMC head: GPT, gaps, data runs |
| `a2_regions.py`, `a3_magic.py` | Classifies regions and scans for known magics |
| `b1_dtbo.py`, `b2_tail.py` | Decodes the dtbo partition and its AVB footer |
| `extract-current-bootloader.py` (in [`../mods/firmware/`](../mods/firmware/)) | Pulls the running boot0 and sunxi-package out of a full eMMC image |

## Device audit scripts

[`../device-audit/`](../device-audit/) holds over a hundred small scripts. All of them read; the few
that change state say so in their header. A selection, grouped:

| Area | Scripts | What they do |
|---|---|---|
| Backup | `hash-parts.sh`, `parts.sh`, `state-backup.sh` (+ `split-backup.ps1` on the PC) | On-device partition hashes, partition list, the post-change state backup |
| First audit | `audit2.sh`, `root-probe1.sh`, `peek*.sh`, `research-collect.sh` | Packages, services, ports, permissions, the backdoors |
| Keys and OTA | `check-ota-key.sh`, `check-platform-key.sh`, `ota-probe*.sh`, `check-bootloader.sh`, `check-hwboot.sh` | Signing keys, update_engine, bootloader versions, eMMC boot partitions |
| Hardening checks | `v13-precheck.sh`, `v13-verify.sh`, `verify-v12.sh`, `oem-*.sh`, `selinux-check.sh`, `selinux-stage0.sh`, `nodes-watch.sh` | Before and after our module; who opens the physical-memory devices; why `/oem` resists a read-only remount |
| Kernel and GPU | `prj-fix-test.sh`, `enforce-test.sh`, `gpu-swap.sh`, `gpu-idle.sh`, `mali-boot-verify.sh`, `initfree-check.sh`, `kernel_inspect.sh`, `inspect-boot.sh` | Testing the hot-fix module, the live Mali driver swap, `init_on_free` |
| Thermal and fan | `thermal-probe.sh`, `fan-probe.sh`, `fan-test.sh`, `fanclass.sh`, `cpu-probe.sh`, `ss-monitor.sh`, `sscool-test.sh`, `status-now.sh` | Trip points, fan control (there isn't any), temperatures during the screensaver |
| Sensors and keystone | `accel-*.sh`, `sensor-*.sh`, `polarity-test*.sh`, `drdy-test.sh`, `keystone-probe.sh`, `rotation-test.sh` | The accelerometer IRQ storm and its fix, keystone corner properties |
| Media | `yt-play.sh`, `sample-play.sh`, `vlc-check.sh`, `tvd-check.sh`, `find-media.sh` | Which decoder plays what, under which limits |
| Audio | `audio-port.sh`, `audio-console2.sh`, `mixer-read.sh`, `volume-*.sh` | The sound-trigger console on port 14035, the volume bug |
| Performance | `perf-baseline.sh`, `ota-bench.sh`, `idle-measure.sh`, `v3-measure.sh` | Baselines before and after changes |
| Network | `wifi-state.sh`, `wifi-ps-test.sh`, `usb-ports.sh` | Wi-Fi chip, power save, USB roles |
| Tooling | `build-tools.sh`, `fetch-src.sh`, `get-jadx.sh`, `toolcheck.sh` | Builds bspatch/puffin, fetches AOSP sources, installs jadx |

A note on the Python helpers mentioned on this page (`awimg_list.py`, `lp_unpack.py`,
`apply_payload.py`, `payload_manifest.py`, `avb_info.py`, `verify_verity.py`, `verity_root.py`,
`ota_changed_blocks.py`, `kernel_extract.py`) and `split-backup.ps1`: they live in `device-audit/`
in our working tree but are not in this repository's `device-audit/` folder at the time of writing.
`lp_extract.py` in [`../re/newos/`](../re/newos/) covers the super-image part.

## Reverse-engineering folders

[`../re/`](../re/) has one folder per study. Each has numbered scripts (run in order, outputs next to
them) and usually a `REPORT.md`:

| Folder | Study |
|---|---|
| [`bootloader/`](../re/bootloader/) | boot0, sunxi-package, U-Boot env, A/B, boot modes, burnboot, USB-stick update, IR factory wipe |
| [`emmc/`](../re/emmc/) | eMMC head map, dtbo overlays |
| [`secure/`](../re/secure/) | BL31, OP-TEE, the AR100 standby firmware, efuse access |
| [`kernel/`](../re/kernel/) | Kernel config, device nodes, SELinux rules for them, thermal, OPPs |
| [`vendor-drivers/`](../re/vendor-drivers/) | Ghidra decompilation of all vendor kernel code from the debug `vmlinux`, rebuilt into compilable C |
| [`drivers-tv/`](../re/drivers-tv/), [`drivers-misc/`](../re/drivers-misc/), [`drivers-wifi/`](../re/drivers-wifi/) | Vendor kernel modules: video engine, display, IR, input, sensors, AIC8800 Wi-Fi |
| [`display/`](../re/display/) | The MIPS picture coprocessor, panel config, keystone, secure storage |
| [`mali/`](../re/mali/), [`mali-kernel/`](../re/mali-kernel/) | The GPU userspace blob's kernel interface; the stock kbase module and its Allwinner glue |
| [`vendor/`](../re/vendor/), [`framework/`](../re/framework/), [`vendor-apps/`](../re/vendor-apps/), [`systemmix/`](../re/systemmix/), [`casting/`](../re/casting/) | Vendor services, framework changes, apps, the root binder service, the casting suite |
| [`malware/`](../re/malware/) | The app store's self-update, plus `ioc-check.sh`, a read-only indicator-of-compromise check you can run on your own unit |
| [`selinux/`](../re/selinux/) | Offline SELinux policy queries (`cilq.py`, `propctx.py`, `simulate.py`) and a draft enforcing policy |
| [`febjuly/`](../re/febjuly/), [`h713sep/`](../re/h713sep/), [`newfw/`](../re/newfw/), [`newdrivers/`](../re/newdrivers/) | Firmware comparisons: Feb vs July, HY300 Pro+ 20250922, H726 builds, newer driver candidates |
| [`guard2/`](../re/guard2/), [`features/`](../re/features/) | Interfaces for keystone, picture modes, lip-sync, HDMI hotplug |
| [`newos/`](../re/newos/) | The mainline / Android 17 research, plus `lp_extract.py` and `143_make_public_repo.py` (builds this repo from our working tree with an allow-list and redaction) |

**`cilq.py`** deserves a mention because we couldn't find an alternative that runs without setools.
It loads the CIL policy files of the July build and answers questions like "is source S allowed
permission P on target T?", "which rules does S have?", "which types are in attribute A?". From
PowerShell, run it through WSL: `wsl python3 <repo>/re/selinux/cilq.py allow priv_app sysfs file read`.

**Ghidra on the kernel.** The vendor shipped a debug `vmlinux` with full DWARF, so Ghidra gives real
names, types and line numbers. Two settings made it work: turn off the "Non-Returning Functions -
Discovered" analyzer, and NOP the ftrace `mcount` hooks in memory before analysis. The import and
setup scripts are `09_ghidra_get.sh` and `10_ghidra_import.sh` in [`../re/vendor-drivers/`](../re/vendor-drivers/),
with our Ghidra scripts in its `ghidra/` folder.

## Kernel module kit

[`../mods/kernel/`](../mods/kernel/) builds `.ko` files that load on the stock 5.4.99 kernel, without
the vendor's kernel source:

1. `01_kheaders.sh` extracts the exact build headers from the kernel's built-in `IKHEADERS` archive
   and the 10,290 export CRCs from the debug `vmlinux`.
2. `05_kit.sh` assembles a build tree: vanilla linux-5.4.99 kbuild scripts, the stock headers on top,
   the stock `.config`, and a `Module.symvers` regenerated from the stock CRCs. Kconfig is bypassed so
   the vendor's `autoconf.h` is never rewritten. The symvers carries the real symbol namespaces (the
   stock kernel namespaces 15 VFS internals and 25 usb-storage symbols, which our first module load
   tripped over).
3. `08_check.sh <module dir>` builds a module and compares its vermagic, `struct module` size and
   import CRCs with a stock module. `34_nscheck.sh` lists namespaced imports.
4. `device-test.sh` runs on the projector as root: `hello` (load and unload the test module), `fix`
   (load `hy450fix.ko` in audit mode), `status`, `fds`, `mali`. Nothing in it writes partitions; a
   reboot undoes every step.

`30_mali.sh` and `31_malicheck.sh` build and check the Mali r38p2 driver with our Allwinner glue.
`tools/` has two small test programs (`memchurn.c`, `mmaptest.c`) used for benchmarks and mmap tests.

The vendor's compiler (Linaro GCC 5.3) is no longer downloadable. Arm GCC 10.3 works because the
calling convention is the same; the vendor's per-task stack-canary GCC plugin is rebuilt and used.

## Building the Magisk module and Guard

- [`../mods/hardening-module/build.sh`](../mods/hardening-module/build.sh) zips the Magisk module
  (`post-fs-data.sh`, `service.sh`, overlaid `system/` files). Install it from the Magisk app or with
  `magisk --install-module`.
- [`../mods/guard/build.sh`](../mods/guard/build.sh) builds the Guard app from source with plain
  `javac` and `aapt` (stub classes for the hidden system APIs are compiled against and left out of the
  dex, since the framework provides them), and signs it with the platform test key, which is what
  makes it a system app on stock firmware. That only works because the vendor shipped the test key;
  on a device with a proper platform key, Guard would install as an ordinary app and do nothing
  useful.

## Gotchas

- **PowerShell eats quotes and `$`.** Both `wsl -- bash -c "..."` and `adb shell "..."` get mangled.
  Write a `.sh` file and run that.
- **Git Bash rewrites `/mnt/c/...` arguments.** Run WSL commands from PowerShell, not Git Bash.
- **CRLF.** Files written on Windows get CRLF line endings. `sed -i 's/\r$//' file.sh` before running
  them in WSL or on the device.
- **`getprop init.svc.qw` lies after a kill.** Use `pidof qw`. (Credit: probonopd's deshittify.)
- **`iptables` without `-w`** fails while `netd` holds the xtables lock at boot. The first boot with
  module v1.3 lost the loopback exception and one port rule that way; every call now uses `-w` and the
  module re-checks its rules every 60 s.
- **The stock video player** shows "not supported" for files opened from an ADB `VIEW` intent because
  the path arrives as null. It's not your codec; use VLC.
- **`adb shell input tap`** navigates menus but doesn't select files in the TV build's document
  picker. DPAD key events do.
- **Run Python on downloaded files with `-I`**, and never from inside the folder of an extracted
  firmware. An extracted image can contain anything, including a file named like a Python module.

## Raw notes and sources

- Wiki: [`../docs/tools.md`](../docs/tools.md), [`../docs/mods.md`](../docs/mods.md),
  [`../docs/v3-plan.md`](../docs/v3-plan.md) (kernel kit, device test order),
  [`../docs/vendor-driver-source.md`](../docs/vendor-driver-source.md) (Ghidra work),
  [`../docs/custom-firmware.md`](../docs/custom-firmware.md) (OTA tooling), [`../docs/log.md`](../docs/log.md)
- Folders: [`../device-audit/`](../device-audit/), [`../re/`](../re/), [`../mods/firmware/`](../mods/firmware/),
  [`../mods/kernel/`](../mods/kernel/), [`../mods/hardening-module/`](../mods/hardening-module/),
  [`../mods/guard/`](../mods/guard/)
- Outside tools: AOSP (`update_engine`, `paycheck.py`, bsdiff, puffin, avbtool), jadx, Ghidra, Magisk,
  Arm GNU Toolchain, well0nez/magcubic-root (`awimg.py`), uictorius/imagewty-tool, xboot/xfel
