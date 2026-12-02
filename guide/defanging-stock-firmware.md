# Defanging the stock firmware

This is a walkthrough of everything we changed on the HY450's stock Android 11 to close the holes listed
in [security-findings.md](security-findings.md), in order of increasing intrusiveness: first what needs
no root at all, then the Magisk module, then kernel modules, a replacement GPU driver and our own signed
OTA. For each piece we explain what it does, why, how it's built, what can go wrong and how to undo it.

**This is a research notebook, not an installer.** Every step here was done by hand, on one unit, with
a verified backup and a lot of checking in between. The scripts contain our own paths, expect our build
environment (WSL on Windows), and assume you've read the notes behind them. If you want a one-click
"make my projector safe" button, this isn't it, and we'd be suspicious of anyone who offers one for a
device like this.

## Contents

- [Before you touch anything](#before-you-touch-anything)
- [The order we did it in](#the-order-we-did-it-in)
- [Level 0: disable from ADB](#level-0-disable-from-adb)
- [Level 1: HY450 Guard (no root)](#level-1-hy450-guard-no-root)
- [Level 1: WebView 158](#webview-158)
- [Level 2: the hardening module (Magisk)](#level-2-the-hardening-module-magisk)
- [Level 3: hy450fix.ko](#level-3-hy450fixko)
- [Level 3: patched Mali r38p2 GPU driver](#patched-mali-r38p2-gpu-driver)
- [Level 4: our own OTA key and OTA v3](#level-4-our-own-ota-key-and-ota-v3)
- [What we tried that didn't work](#what-we-tried-that-didnt-work)
- [Raw notes and sources](#raw-notes-and-sources)

## Before you touch anything

These rules come from mistakes we either made or avoided by a whisker:

- **Make a full eMMC backup first.** The flash holds your HDCP keys and serial number in a raw area
  (offset `0x600000`), plus `Reserve0` and the `/oem` partition with your unit's calibration. Nobody can
  give those back. On stock firmware the whole eMMC is world-readable, which is how we took ours: over
  Wi-Fi, in about 8 minutes, verified with SHA-256 against hashes computed on the device. See
  [`../docs/backup.md`](../docs/backup.md).
- **Never switch the A/B slot by hand.** Only a complete, validated OTA that fills every slot-B partition
  (including `env` and `Reserve0`) may switch slots.
- **Never run `fastboot oem lock`.** It wipes data and locks the bootloader.
- **Never hand-edit the `env_a`/`env_b` partitions.** They are CRC-protected and U-Boot depends on them.
- **Only flash images made for board `h716m-tuna_p3`.** Plenty of "HY450" firmware online is for the H726
  chip. (The androidpctv image labelled "HY450 H726" turned out to be for our board after all; check the
  build properties, not the label.)
- **Don't press keys on the remote while the projector powers on.** Three presses of HOME or VOL+ within
  3 seconds make U-Boot factory-reset the unit, which takes root, Guard and every module with it.

## The order we did it in

| Level | Piece | Needs | Fixes | Undo |
|---|---|---|---|---|
| 0 | `pm disable-user` from ADB | ADB | Malware, adware, telemetry, updaters | `pm enable` |
| 1 | HY450 Guard | ADB | Keeps them disabled, eMMC `0660`, health check, power menu | `adb uninstall` |
| 1 | WebView 158 | ADB | 2020 browser engine | `pm uninstall-system-updates` |
| 2 | Hardening module v1.3 | Root (Magisk) | Root backdoors, nodes, `/oem`, firewall, hosts, OTA trust | Remove module in Magisk |
| 3 | `hy450fix.ko` | Root + module | Kernel driver bugs | Delete flag file, reboot |
| 3 | Mali r38p2 | Root + module | GPU driver CVEs | Delete flag file, reboot |
| 4 | Our OTA key + OTA v3 | Root + module | OTA trust, `init_on_free` | Another OTA signed with our key |

Levels 0 and 1 are where most of the value is for most people. Everything from level 2 on needs root;
[root.md](root.md) explains how we got it.

## Level 0: disable from ADB

**What.** The first thing we did, on day one, before any research:

```sh
adb shell pm disable-user --user 0 com.htc.storeos
adb shell pm disable-user --user 0 com.htc.htcotaupdate
adb shell pm disable-user --user 0 com.htc.expandsdk
adb shell pm disable-user --user 0 com.htc.eventuploadservice
adb shell pm disable-user --user 0 com.htc.closedialog
```

**Why.** These are the app store with the silent install channel, the plain-HTTP updater, the adware,
the telemetry and a power-menu app that gained a microphone and internet access (see
[malware-and-residential-proxies.md](malware-and-residential-proxies.md)).

**Result.** They stopped, and stayed disabled across a power cycle.

**Risks.** Disabling `closedialog` makes a short press of the power key do nothing (Guard fixes that
later). Disabling the casting app (`com.android.toofifi`) would kill wireless casting, so we didn't.
Don't disable `com.htc.hyk_test` by *hiding* it later: a community project found that hiding it breaks
Bluetooth remote reconnection; disabling is fine.

**Limits.** It's one command away from being undone, by you or by anything else with enough
privileges. StoreOS had already installed an update of itself into `/data/app` before we got to it,
which `pm disable-user` doesn't remove. And we missed a second updater with a misleading name on the first
pass. Hence level 1.

**Undo.** `adb shell pm enable <package>`.

## Level 1: HY450 Guard (no root)

Source and build script: [`../mods/guard`](../mods/guard).

### Why it works without root

Android lets an app run as the system user if it's signed with the same key as the platform. Real
products use a private platform key. This firmware uses the **public AOSP test key**, which anyone can
download from AOSP. So we sign our own app with it, declare `android:sharedUserId="android.uid.system"`,
and Android installs it as a system-user app from a plain `adb install`. That's the same hole that lets
the vendor's own apps do what they do; here we use it to undo their work.

### What it does

On every boot, every package added, replaced or changed, and when you press "Apply protections now":

- **Keeps a blocklist disabled**: `com.htc.storeos`, `com.htc.htcotaupdate`,
  `android.rockchip.update.service`, `com.htc.expandsdk`, `com.htc.eventuploadservice`,
  `com.htc.closedialog`, the HY450 Max variants `com.hy.storeos` and `com.hy.hyotaupdate`, and **any
  package whose name starts with `com.hotack.`**. If something re-enables one, the package-changed event
  wakes Guard and it's disabled again within about two seconds (tested with StoreOS).
- **Tightens `/dev/block/mmcblk0` from `0666` to `0660`** (switch, on by default). The owner is
  already system, so a system-uid app can `chmod` it. ueventd resets it on every boot, so Guard reapplies
  it at every boot.
- **Can ask init to stop the `qw` root daemon** via `ctl.stop` (switch, off by default). This only works
  because SELinux is permissive; with the module installed it's redundant.
- **Power-key menu** (on by default): the vendor framework launches whatever app is named in
  `persist.sys.power_package`/`power_class` on a short press. With CloseDialog disabled, the key did
  nothing. Guard points it at its own menu (shut down, restart, lamp off, cancel) and only touches those
  properties if they hold the vendor's values or its own. Switching the menu off restores the vendor
  values.

Guard 2.x added, all read-only or user-facing:

- **Security health check** (read-only): armed root-trigger properties (`hotack.adb.root`,
  `persist.vendor.dbgserver`, the hotel/replace/install triggers), running `qw` or `dbgserver`, planted
  override files (`/oem/etc/init`, the permission whitelist overrides, `/sdcard/runin_config`,
  `/sdcard/preinstall`, `/system/xbin/sysu`), root-ADB lines in `/oem/customer.prop`, whether `/oem` is
  writable, known-bad packages, third-party apps installed by an unexpected installer, accessibility
  services other than the vendor's Netflix helper, and which GPU driver is loaded.
- **Keystone** (4 corners, 3 profiles), **picture and sound** (picture modes, basic sliders, lip-sync
  delay), a **sleep timer** that shuts down rather than entering the flaky vendor standby, and an
  opt-in **HDMI auto-switch**. These are features rather than security, but they let us disable vendor
  apps without losing functions.
- **An OTA installer**: hands a full A/B OTA zip to `update_engine`. The receiver that triggers it
  requires the `DUMP` permission, which the ADB shell has and ordinary apps don't. This is how we
  installed our own firmware without a cable (level 4 and [root.md](root.md)).

### How it's built

[`../mods/guard/build.sh`](../mods/guard/build.sh), run in WSL: `javac` against the API 23 `android.jar`
(with small stubs for the hidden `UpdateEngine` API, removed before dexing), `dx`, `aapt`, `zipalign`, and
`apksigner` with the AOSP test platform key (`platform.pk8`/`platform.x509.pem` from AOSP's
`build/target/product/security` on the `android11-release` branch). The key is public; it is not in this
repo only because it isn't ours to redistribute.

Install with `adb install HY450-Guard.apk`; upgrades with `adb install -r` (same signature). The launcher
entry is "HY450 Guard". Logs: `adb logcat -s HY450Guard`.

### Risks

Low. A system-uid app can do a lot of damage if it's buggy; Guard's actions are limited to disabling
listed packages, one `chmod`, two vendor properties and the user-facing screens. If the blocklist
matched something you need, you'd notice it disabled and could re-enable it after removing Guard.

### Undo

1. Switch the power-key menu off in Guard (restores the vendor properties).
2. `adb uninstall org.hy450.guard`.
3. Re-enable anything you want back with `adb shell pm enable <package>`.
4. Reboot; ueventd returns `mmcblk0` to `0666`.

## WebView 158

Source: [`../mods/webview-repack`](../mods/webview-repack).

**What.** The system WebView was AOSP 83.0.4103.120 from mid-2020, and the firmware's provider list only
allowed `com.android.webview`, so Google's updatable WebView could never take over. We replaced it with
Google's stable **WebView 158.0.8127.93**, installed as an ordinary update of the built-in package.

**Why it works.** The stock `com.android.webview` is signed with the public AOSP *testkey* (the same key
the OTAs use). An APK with the same package name and the same key installs as an update. So we take
Google's stable WebView, rename its package to `com.android.webview`, and sign it with the testkey.

**How it's built.**

1. Download the stable `com.google.android.webview` for `armeabi-v7a` (or arm64 plus armeabi-v7a,
   Android 10+). **Verify its signature first**: Google's WebView signing key is `CN=webview, O=Google
   Inc.`, SHA-1 starting `1F:38:7C:B2`. That is not the Play Services key.
2. [`repack.py`](../mods/webview-repack/repack.py) rewrites the package name in the binary manifest's
   string pool (7 strings) **and** in the fixed-width package-name field of `resources.arsc`.
3. `zipalign -p`, then `apksigner` with the testkey. [`build.sh`](../mods/webview-repack/build.sh) wraps
   this; its input path is hard-coded, so edit it for a new version.
4. `adb install -r`, then check `adb shell dumpsys webviewupdate`.

**What went wrong first.** Our first build renamed only the manifest. Every app that used WebView
crashed with "Package not found: com.android.webview", because the resource table still carried the old
name. We reverted within minutes and fixed the arsc patch. Test with the WebView shell before you trust
it.

**Risks.** It doesn't update itself. You have to repeat the process for each new Chrome stable. A broken
build takes every WebView-using app down with it until you undo.

**Undo.** `adb shell pm uninstall-system-updates com.android.webview` returns to version 83.

## Level 2: the hardening module (Magisk)

Source: [`../mods/hardening-module`](../mods/hardening-module). Current version: v1.3. Needs Magisk
([root.md](root.md)). Everything is systemless: Magisk mounts our files over the originals at boot, and
removing the module in the Magisk app undoes all of it after a reboot.

### What it replaces (always on)

| Original | Replaced by | Why |
|---|---|---|
| `/system/bin/wifi` (setuid su) | Shell stub, mode `0755`, prints "disabled", exits 1 | Root for any process |
| `/system/bin/qw` | `exit 0` | Superuser daemon |
| `/system/bin/systemmixservice` | `exit 0` | Root file/property gateway |
| `/system/bin/hotel_server.sh`, `replace_file.sh` | `exit 0` | Root copy into `/oem` triggered by apps or USB sticks |
| `/system/vendor/bin/dbgserver` | `sleep` forever | Root TCP debug server; must idle because init restarts it on exit |
| `/system/etc/hosts` | 34-entry blocklist | Vendor store, OTA, ads, telemetry, geolocation, community indicators |
| `/system/etc/security/otacerts.zip` | **Our certificate only** | Only OTAs signed by us are accepted |
| Four permission-whitelist `.ini` files | Only the apps actually installed | Squatting a listed name gave every permission |
| Six vendor IR keylayouts | 74 factory/test keys commented out | Factory reset by any IR transmitter |
| `/product/app/{StoreOs_QZ, HtcOtaUpdate_QZ, UpdateService_L010, ExpandSDK, EventUploadService}` | Hidden (`.replace`) | Dropper, updaters, adware, telemetry |

The installer (`customize.sh`) sets every stub to `0755` with no setuid bit, and writes a README of the
option flags to `/data/adb/hy450/`.

### What runs early (`post-fs-data.sh`)

Before most services start:

- `chmod 0660 /dev/block/mmcblk0` (Guard does the same later; belt and braces).
- `setprop ctl.stop qw`.
- Resets the vendor root triggers to 0 with `resetprop`: `persist.sys.hotelserver_run`,
  `replace_start`, `license_file`, `cp_oem_config`, `install_start`, `persist.vendor.dbgserver` and
  `persist.appupdate.enable` (that last one was actually `1` on our unit). Sets `hotack.adb.root` to 0
  if it's 1. Stops `dbgserver`.
- Optional: swaps the GPU driver (see [below](#patched-mali-r38p2-gpu-driver)).
- Optional: remounts `/oem` read-only, after bind-mounting a writable copy of `audio_config.ini` over the
  original (the audio HAL writes the volume there on every step; without this the volume gets stuck).
  Logs to `/data/adb/hy450/boot.log`, because the log daemon isn't up yet.

### What runs late (`service.sh`)

- Stops `qw` and `systemmix` first thing if they're running.
- **Accelerometer IRQ storm fix**: the vendor configured the accelerometer's interrupt pin with the wrong
  polarity on a level-triggered line, which fired about 760 interrupts per second at idle. Setting one
  register to active-low brings it to about 31/s (one per sample) and idle CPU busy from 13 % to 9 %,
  with keystone tilt data still live.
- **Firewall**, in its own chains (`HY450_IN`, `HY450_OUT`), IPv4 and IPv6:
  - inbound drop: TCP 14035 (the sound-trigger test console), and the casting app's remote-control
    ports (TCP 7889, 7890, 8890, 10008 to 10013; UDP 6777 to 6999 and 10014 to 10016), unless the
    `casting_remote` flag exists; TCP 5555 (ADB) only if `adb_lan_off` exists;
  - outbound reject: TCP 8680 (the casting app's APK updater), the vendor OTA's hard-coded address and
    the community-listed proxy and C2 addresses (IPv4).
  - A self-check (`fw_ok`) verifies the key rules after setup and every 60 seconds and rebuilds the
    chains if any is missing. We added it after the first boot came up without the 7889 rule: iptables
    calls had failed while netd held the xtables lock. All calls now use `-w`.
- **Locks the projector control nodes** (`/sys/class/prj/*`, the `prj343x` sensor nodes, the
  accelerometer's writable nodes) to `system:system 0660`.
- **Thermal**: lowers the CPU zone's passive trip from 105 °C to 90 °C. Optional `cpu_cap` flag with a
  frequency in kHz (it must be one the CPU lists; 1392 MHz doesn't exist on our unit).
- **Screensaver cool-down** (on unless `no_ss_cool`): the vendor's screen-off screensaver switches the
  lamp *and the fan* off. While it runs, the CPU is capped at 672 MHz; on wake the cap is lifted.
- **Apps**: `pm disable` of the factory test app `com.htc.hyk_test`, the third updater
  `com.softwinner.update`, and the casting app's `UpgradeService` component.
- **Watch**: logs a warning if `/oem/customer.prop` contains root-ADB or trigger lines, or if any
  override file (`/oem/etc/init`, the whitelist overrides, `/sdcard/runin_config`) appears.
- Then a loop every 60 seconds: stop `qw`/`systemmix`/`dbgserver` if they came back, re-check the
  accelerometer, the firewall, the `/oem` remount and the thermal trip.

Logs: `adb logcat -s HY450Hardening`. The line starting "applied v1.3" summarises the state.

### Option flags

Create an empty file in `/data/adb/hy450/` to switch an option on, delete it to switch it off, reboot.

| Flag | Default | Effect |
|---|---|---|
| `lock_nodes` | off | Physical-memory nodes to `system:media`/`media:camera`/`media:media 0660` |
| `oem_ro` | off | `/oem` read-only (with the audio fix) |
| `hy450fix` | off | Load the kernel hot-fix module; limits from `hy450fix.limits` |
| `mali_r38` | off | Patched GPU driver; file content = GPU MHz, empty = 700 |
| `casting_remote` | off | Keep the casting remote-control ports open |
| `adb_lan_off` | off | Firewall ADB on 5555 |
| `no_thermal` | off | Keep the stock 105 °C trip |
| `cpu_cap` | none | CPU cap in kHz (file content) |
| `no_ss_cool` | off | Full CPU speed during the fan-off screensaver |
| `privacy` | off | Location, background scans and assist capture off |

On our unit `lock_nodes`, `oem_ro`, `hy450fix` and `mali_r38` are on. We switched them on one at a time,
each after checking what actually used the thing we were about to restrict.

### How it's built

[`build.sh`](../mods/hardening-module/build.sh), in WSL. On first run it generates our OTA signing key
(RSA-4096) and puts only the certificate into `otacerts.zip`. It copies `hy450fix.ko` and the Mali
module in from the kernel build output, generates the keylayout overlays from the vendor files with a
`sed` that comments out factory and test keys, creates the `.replace` markers, and zips the result.

Installing: in the Magisk app (Modules, install from storage), or `su -c magisk --install-module <zip>`
once ADB root is granted in Magisk's Superuser list. On this TV build of Magisk, ADB `su` was refused at
first and the file picker needed D-pad key events rather than taps; see [root.md](root.md).

### Risks

- **Things that silently depend on what you lock.** The volume bug above is the example. "No recent
  modification time" is not proof that nothing writes a file. Only an A/B test is.
- **The firewall can break casting** if you rely on the phone remote feature. Use `casting_remote`.
- **The OTA key.** Once the module is active, the device accepts only OTAs signed with *your* key. Lose
  the private key and you can't push an OTA until you disable the module (which brings back the test
  key).
- **Untested hardware paths.** HDMI input with a live signal and some casting modes weren't fully
  exercised with `lock_nodes` on. We reasoned they go through root or mediaserver, which keep access.

### Undo

Remove the module in the Magisk app and reboot. Flags can be removed one by one (delete the file,
reboot). Nothing in the module writes to a partition.

## Level 3: hy450fix.ko

Source: [`../mods/kernel/hy450fix`](../mods/kernel/hy450fix). Build kit: [`../mods/kernel`](../mods/kernel).

### Why a kernel module

Some holes are in the vendor's kernel drivers: a sysfs file that reboots the device when read, missing
bounds checks, device nodes whose mmap length nobody checks. Userspace can lock the file modes, but it
can't fix the code. We have no kernel source, so we can't rebuild the kernel. We can, however, load our
own module: module signing is off, and the stock kernel was built with embedded headers and has 10,290
exported symbol checksums.

### What it does

- **Projector class fixes (always on)**: `bl_duty` read and write return `ENODEV` unless a backlight
  actually exists and the index is valid (on this board none does, so the reboot-on-read bug is gone);
  `blid` and `fanid` writes are range-checked; `speedlevel` checks the fan index; input the vendor parser
  would have misread is refused.
- **Device guard**: for `hidtvreg`, `cpu_comm`, `demux`, `mcu_comm` and `sunxi_memremap`, the drivers'
  operation tables are in writable memory and are patched in place. The `cedar_dev`/`cedar_go` tables
  are read-only, so the character device is pointed at a guarded copy instead. Every distinct mmap and
  ioctl (device, command or offset and length, uid, process) is recorded in `/proc/hy450fix` (mode
  `0600`). By default it only records. Limits are set with lines like `limit cedar 0x1000 0 0`, then
  `enforce 1`.
- **On our unit**: we recorded normal use (H.264, HEVC and VP9 playback, H.264 encoding, YouTube, the
  keystone screen, the live-TV app), saw only offset 0, length `0x1000` on the video engine, and set
  exactly that limit with `enforce 1`. Zero denials since. `cedar_go` stays in audit mode because nothing
  has used it yet.

### How it's built

1. [`01_kheaders.sh`](../mods/kernel/01_kheaders.sh) extracts the exact build headers and all export
   checksums from the stock kernel image.
2. [`05_kit.sh`](../mods/kernel/05_kit.sh) assembles a build tree: vanilla linux-5.4.99 build scripts,
   the stock headers on top, the vendor config, and a `Module.symvers` regenerated from the stock
   checksums, including the symbol namespaces the stock kernel uses.
3. [`08_check.sh`](../mods/kernel/08_check.sh) builds a module and compares its vermagic, `struct module`
   size and import checksums against stock.

Compiler: Arm GNU Toolchain 10.3 (the vendor's Linaro GCC 5.3 is no longer downloadable; the calling
convention is the same). The vendor's per-task stack-canary plugin is rebuilt and used. A
[`hello`](../mods/kernel/hello) module proved the kit before anything else was loaded.

**Design choices.** We didn't use ftrace redirection: on this ARM32 kernel the tracing call sits after
the function has already pushed its frame, so redirecting would leave a stray frame on the stack.
Swapping function pointers the kernel already calls through, in writable memory only, is simpler. The
module refuses to load unless the kernel version string matches our build exactly, and checks every
attribute name and function address before touching anything. It has no unload; a reboot reverts it.

**What went wrong first.** The first load failed safely: the stock kernel namespaces some VFS symbols,
and our module didn't declare the import. Fixed in the kit and the module.

**Device steps**: [`device-test.sh`](../mods/kernel/device-test.sh) (`hello`, `fix`, `status`, `fds`).

### Risks

Medium. It patches live kernel structures. An independent review found nothing that could oops or hang
and nothing that breaks legitimate callers in audit mode; we fixed what it did find (a write barrier,
aggregated audit records, locking). Enforcing a limit that a codec needs would break that codec, which is
why we audited first and left `cedar_go` alone.

### Undo

Delete `/data/adb/hy450/hy450fix` and reboot.

## Patched Mali r38p2 GPU driver

Source: [`../mods/kernel/mali`](../mods/kernel/mali) (`overlay-r38p2/`, `patches-r38p2/`); background in
[`../re/mali-kernel/`](../re/mali-kernel/) and [`../re/mali/`](../re/mali/).

### Why

The stock GPU kernel driver is Mali r20p0 from around 2019, with none of the fixes for the Mali bugs that
were exploited in the wild (we checked the code). Every app can reach `/dev/mali0`, and that can't change.
The userspace half is a closed blob we can't replace, so the question was whether a newer kernel driver
would still talk to the old blob.

### What we found

- The blob negotiates interface version 11.17 and accepts any newer minor. Every ioctl it uses still
  exists in **r38p2**, including the old JIT initialisation call, except one legacy hardware-counter
  call used only for profiling. From r42 on, the old JIT call is gone and the blob would break.
- The r38p2 tree from Google's Nest mirror already contains the fixes for CVE-2022-38181,
  CVE-2022-46395 and CVE-2023-4211 (checked against r43p0). CVE-2023-26083 was still open by default.

### What we changed

- **Allwinner glue**, rebuilt from the stock module's disassembly: clock and reset setup, runtime power
  management with 100 ms autosuspend, fixed clock (default 700 MHz, which is what this unit's chip bin
  runs stock), and a `gpu_mhz` parameter that only accepts frequencies in the device tree's table. Left
  out on purpose: the protected-mode register, the vendor's debug frequency writer (no validation) and
  its scene control.
- **Patch 0001**: the timeline stream is no longer readable by unprivileged apps (the CVE-2023-26083
  fix, as in r43p0). Root can re-enable it for profiling.
- **Patch 0002** (hardening from r43p0): JIT soft jobs are refused from a process other than the one
  that created the GPU context.
- After independent review: forced GPU re-initialisation after system suspend (the vendor glue skipped
  it), cleaner failure paths.

Build: [`30_mali.sh`](../mods/kernel/30_mali.sh) then [`31_malicheck.sh`](../mods/kernel/31_malicheck.sh),
with the same kit as `hy450fix.ko`. All 299 imports match the stock kernel's checksums.

### How it's loaded

The stock driver is loaded early in boot, before Magisk runs. So the module's post-fs-data step, when
the `mali_r38` flag exists, unloads the stock driver and loads ours before SurfaceFlinger and the
hardware composer start. A boot counter guards it: **if two boots in a row don't reach
`boot_completed`, the stock driver is kept** until you delete the counter file.

We tested it live first: stopped the UI and the composer, swapped drivers, UI back in 11 seconds,
SurfaceFlinger reporting the stock r20p0 userspace on our r38p2 kernel driver, zero GPU faults. Only then
did we create the flag.

### Risks

Medium to high in principle: a GPU driver that fails means no picture. In practice the fallback counter
covers a driver that hangs the boot. Unloading the stock driver prints four harmless warnings from a
vendor double-release. One duplicate frequency notice at probe is also harmless.

### Undo

Delete `/data/adb/hy450/mali_r38` and reboot.

## Level 4: our own OTA key and OTA v3

Scripts: [`../mods/firmware`](../mods/firmware).

### Our own OTA key

**Why.** The device trusted the public AOSP test key for OTA updates, so anyone could build an update it
would accept, and the vendor's updater fetched over plain HTTP.

**What.** The module's build script generates an RSA-4096 key once and installs only its certificate in
`otacerts.zip`. From then on `update_engine` accepts only payloads signed with that key.

**Tooling changes.** Our payload generator [`gen_payload.py`](../mods/firmware/gen_payload.py) sizes the
signature from the key (256 bytes for the test key, 512 for ours). AOSP's payload checker hard-codes 256
bytes, so we patched our copy to accept 512. Our rollback package (an exact copy of the earlier firmware)
was re-signed with our key and checked: our key passes, the test key fails.

**Risk.** Keep the private key backed up and secret. If you lose it, disable the module (the test key
comes back), install a test-key-signed OTA, re-enable.

### OTA v3

**What.** A full A/B OTA: the vendor's July 2025 system, vendor and product images **unchanged and still
vendor-signed**, our Magisk-patched boot image, the July bootloader bundle (more on that below), our own
`env` and `Reserve0` copies (they carry user settings), and one change in `vendor_boot`: the kernel
command line gains **`init_on_free=1`**, so freed memory is zeroed. Built by
[`build-v3.sh`](../mods/firmware/build-v3.sh); [`v3-vendor-boot.py`](../mods/firmware/v3-vendor-boot.py)
edits only the 2048-byte header command line. Signed with our key.

**What we didn't change.** We had planned to drop `androidboot.selinux=permissive` from the command line.
We kept it after measuring that the device really runs permissive and vendor services depend on it:
dropping it would break sound, picture and possibly boot. The CPU cap, thermal trip and GPU driver are all
done at runtime by the module, so there was no reason to touch the vendor or dtbo images.

**Validation.** AOSP's payload checker passes with our public key. Applied on the PC, all 13 partitions
come out identical to their sources. We measured a performance baseline before installing.

**Install.** Through Guard, which hands the zip to `update_engine`; it writes the inactive slot (B), the
vendor's custom step writes `env_b`/`Reserve0_b` and re-burns the bootloader, and the reboot switches
slots. About 3.5 minutes. The device booted slot B in 68 seconds with Magisk, the module, Guard,
`hy450fix` and Mali r38p2 all carried over. A tiny check module confirmed `init_on_free=1` is active in
the kernel. Measured cost: none (zeroing moves from allocation to free rather than doubling).

**The scary part.** Allwinner's OTA "custom" step is mandatory (an OTA without it is rejected), and it
**burns boot0 and U-Boot on every OTA**. Those are not A/B. We ship the vendor's own July bootloader, which
was already on the device, so the burn rewrites identical content; this path ran cleanly three times. A
bad bootloader would need FEL or a serial console to recover, and we have no USB A-to-A cable yet.

**Undo.** During the first boots, U-Boot's A/B try counter falls back to the old slot if the new one
never boots successfully. After a successful boot the virtual A/B snapshot merges and the change is
permanent; the way back is another full OTA (for example the rollback package), signed with our key and
installed the same way. **Never switch slots by hand.**

## What we tried that didn't work

- **A WebView provider overlay without flashing.** We built a resource overlay adding Google's WebView to
  the allowed provider list. Android accepted it from `/data`, but WebViewUpdateService reads the list
  through `Resources.getSystem()`, which only sees overlays baked into the firmware. Dead end without
  flashing; the repack route worked instead. The overlay is in
  [`../mods/webview-overlay`](../mods/webview-overlay) for a future firmware build.
- **Our first OTAs.** Without the custom step: rejected. With a custom zip padded after its end record:
  rejected. With only the environment in it: rejected, because the step insists on burning a bootloader.
  Each attempt cost about four minutes, and every one left the device safely on its old slot.
- **SELinux enforcing.** Not yet. About 116 would-be denials in 8 minutes, half of them real breakage.
  A draft policy and a staged plan are in [`../re/selinux/`](../re/selinux/).
- **A dynamic GPU clock.** Measured: the GPU is powered down over 99 % of the time at the home screen
  anyway, and changing the PLL while running is a known hang cause on this chip family. Skipped.

## Raw notes and sources

- [`../docs/mods.md`](../docs/mods.md): Guard, WebView, the module up to v1.2, the OTA key.
- [`../docs/v3-plan.md`](../docs/v3-plan.md): `hy450fix.ko`, Mali r38p2, module v1.3, OTA v3, and every on-device verification.
- [`../docs/custom-firmware.md`](../docs/custom-firmware.md): the OTA approach, failed attempts and the A/B fallback.
- [`../docs/security.md`](../docs/security.md): `/oem`, systemmix, SELinux.
- [`../docs/backup.md`](../docs/backup.md): how the backup was taken and what must be preserved.
- [`../re/kernel/REPORT.md`](../re/kernel/REPORT.md), [`../re/mali-kernel/REPORT.md`](../re/mali-kernel/REPORT.md), [`../re/mali/REPORT.md`](../re/mali/REPORT.md), [`../re/selinux/REPORT.md`](../re/selinux/REPORT.md), [`../re/bootloader/REPORT.md`](../re/bootloader/REPORT.md).
- Code: [`../mods/guard`](../mods/guard), [`../mods/hardening-module`](../mods/hardening-module), [`../mods/kernel`](../mods/kernel), [`../mods/webview-repack`](../mods/webview-repack), [`../mods/firmware`](../mods/firmware).
- Device-side check scripts: [`../device-audit/`](../device-audit/) (e.g. `v13-verify.sh`, `ota-v3-verify.sh`, `mali-boot-verify.sh`).
