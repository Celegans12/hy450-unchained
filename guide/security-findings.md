# Security findings on the Magcubic HY450

This page lists every security problem we found in the stock firmware of our HY450 (Allwinner H713,
Android 11, security patch level 2022-02-05, builds `Projector.20250227` and `Projector.20250731`). For
each one we say what it is, how we found and checked it, what it means in plain words, how bad we think
it is, and what we did about it.

The short version: the vendor shipped a device with several independent ways to become root, a flash
chip any app can rewrite, SELinux switched off in all but name, and firmware signed with keys Google
publishes for testing. Most of it is now closed on our unit. Some of it can't be closed without the
vendor's kernel source, and we say so where that's the case.

## Contents

- [How to read this page](#how-to-read-this-page)
- [Summary table](#summary-table)
- [1. Root backdoors](#1-root-backdoors)
- [2. World-writable storage and memory](#2-world-writable-storage-and-memory)
- [3. SELinux, properties and boot configuration](#3-selinux-properties-and-boot-configuration)
- [4. Signing keys](#4-signing-keys)
- [5. Network-facing problems](#5-network-facing-problems)
- [6. Physical access: remotes, USB sticks and buttons](#6-physical-access-remotes-usb-sticks-and-buttons)
- [7. Old components](#7-old-components)
- [8. Smaller things](#8-smaller-things)
- [What is still open](#what-is-still-open)
- [Raw notes and sources](#raw-notes-and-sources)

## How to read this page

**Severity** is our own rough rating for a device like this one, sitting on a home network:

| Rating | Meaning |
|---|---|
| Critical | Any installed app, or anyone who controls a network path, gets full control of the device |
| High | Full control needs one extra step, or the damage is serious but limited (one app, one subsystem) |
| Medium | Real weakness, but needs local network access, physical access, or luck |
| Low | Bad practice, information leak, or only reachable by something that already has root |

**Confidence** follows the wiki's labels: *confirmed* means we measured it on the device or read it in
code or bytes; *inferred* means it follows from what we saw but we did not prove it end to end. Inferred
items are marked as such.

"Any app" really means any app here. Because SELinux is permissive on this build (see
[3.1](#31-selinux-is-permissive)), the only thing between an ordinary app from the Play Store and a
device node is the Unix file mode. When that mode is `0666` or `0777`, there is nothing between them.

**The fixes** live in three places, described in detail in [defanging-stock-firmware.md](defanging-stock-firmware.md):

- **HY450 Guard** ([`../mods/guard`](../mods/guard)): a system app, no root needed.
- **The hardening module** ([`../mods/hardening-module`](../mods/hardening-module)): a Magisk module, needs root.
- **Kernel and firmware pieces**: `hy450fix.ko` ([`../mods/kernel/hy450fix`](../mods/kernel/hy450fix)), the patched Mali driver ([`../mods/kernel/mali`](../mods/kernel/mali)) and our own OTA ([`../mods/firmware`](../mods/firmware)).

## Summary table

| # | Finding | Severity | Status on our unit | Fixed by |
|---|---|---|---|---|
| 1.1 | `/system/bin/wifi` is a setuid-root `su` | Critical | Fixed | Module stub |
| 1.2 | `qw` Superuser daemon runs as root at boot | Critical | Fixed | Module stub + stop |
| 1.3 | `systemmixservice`: unauthenticated root file/property gateway | Critical | Fixed | Module stub |
| 1.4 | `hotel_server.sh` / `replace_file.sh` root copy scripts, app-triggerable | High | Fixed | Module no-ops + property reset |
| 1.5 | `dbgserver` root TCP debug server, app-startable | High | Fixed | Module stub |
| 1.6 | `hotack.adb.root` switch in adbd | Medium | Mitigated | Reset at boot; fully closed only with SELinux enforcing |
| 2.1 | Whole eMMC (`/dev/block/mmcblk0`) is `0666` | Critical | Fixed | Guard + module |
| 2.2 | Four `0777` nodes give physical RAM access (`/dev/mem` equivalents) | Critical | Fixed | Module `lock_nodes` + `hy450fix.ko` |
| 2.3 | Video engine nodes: `0666`, mmap length unchecked | High | Fixed | `hy450fix.ko` limit + `lock_nodes` |
| 2.4 | `/dev/sunxi_smc` `0666`: secure-monitor register reads | Low | Fixed | `lock_nodes` |
| 2.5 | `/sys/class/prj` `0777`: reboot-on-read, out-of-bounds kernel write | High | Fixed | Module perms + `hy450fix.ko` |
| 3.1 | SELinux permissive on a user build | Critical | Partly mitigated | Stubs for dangerous services; enforcing planned |
| 3.2 | Any app can set properties and start/stop init services | Critical | Partly mitigated | Same as 3.1 |
| 3.3 | `/oem`: world-writable FAT that init loads at boot | Critical | Fixed | Module `oem_ro` + watcher |
| 3.4 | Permission-grant whitelists naming apps that aren't installed | High | Fixed | Module: trimmed lists |
| 4.1 | Platform signed with the public AOSP test key | Critical | Can't fix without re-signing the system | (we use it ourselves) |
| 4.2 | OTA updates signed with, and verified against, the public AOSP test key | Critical | Fixed | Module: our own `otacerts.zip` |
| 5.1 | Vendor OTA updater over plain HTTP | High | Fixed | Disabled + hosts |
| 5.2 | Casting app accepts LAN remote control with no authentication | High | Fixed | Module firewall |
| 5.3 | Casting app self-updater: MD5-only, silent system install | High | Fixed | Updater service disabled + egress block |
| 5.4 | StoreOS server-controlled silent install channel | Critical | Fixed | Disabled, hidden, hosts (see [malware page](malware-and-residential-proxies.md)) |
| 5.5 | StoreOS exported services and LAN upload server | Medium | Fixed | StoreOS removed |
| 5.6 | Sound-trigger test console on TCP 14035 | Medium | Fixed | Module firewall |
| 5.7 | ADB over TCP 5555 enabled | Low | Optional | Module `adb_lan_off` flag |
| 6.1 | Factory IR codes map "factory reset" and test modes | Medium | Fixed | Module keylayout overlay |
| 6.2 | U-Boot wipes the device on 3 key presses at power-on | Medium | Open (documented) | Nothing; don't press keys at boot |
| 6.3 | U-Boot flashes from any USB stick at power-on | Medium | Open | Physical access only |
| 7.1 | WebView 83 (mid-2020) and no way to update it | High | Fixed | WebView 158 as a system update |
| 7.2 | Mali GPU driver r20p0 with in-the-wild exploited CVEs | High | Fixed | Patched r38p2 driver |
| 7.3 | Patch level 2022-02, APEX modules never updated | High | Open | Needs firmware rebuild |
| 7.4 | Kernel 5.4.99, missing hardening options | Medium | Partly mitigated | `init_on_free=1` via OTA v3 |
| 7.5 | Casting native code: Mongoose 6.15, OpenSSL 1.0.2q, FFmpeg 4.0 | Medium | Partly mitigated | Firewall covers some ports |
| 8.1 | Unprotected `com.htc.set_fan_power` broadcast | Medium | Open | |
| 8.2 | Other world-writable nodes (`/dev/input`, `/dev/video*`, focus motor) | Medium (inferred) | Open | |
| 8.3 | `AppAliveTime` usage broadcast, readable by any app | Low | Open | |
| 8.4 | `appsdisable` switches off Play Protect boot receivers | Low | Open | |
| 8.5 | Throttling only starts at 105 °C | (safety) | Fixed | Module: trip at 90 °C |
| 8.6 | Secure world: ATF v1.0 debug build, OP-TEE 3.7 | Low | No action | |
| 8.7 | CloseDialog: microphone, internet, hard-coded AI API key | Low (disabled here) | Disabled | Guard |

Adware, telemetry and the residential-proxy question have their own page:
[malware-and-residential-proxies.md](malware-and-residential-proxies.md).

## 1. Root backdoors

Three of these give root outright, the other three give root to anything that can flip a property.
Nothing we use day to day turned out to depend on any of them; for `systemmixservice` we checked
explicitly.

### 1.1 The `wifi` su

**What it is.** `/system/bin/wifi` is a `su` binary with the setuid bit set (mode `06755`, owner root).
It has nothing to do with Wi-Fi. Running `wifi 0 id` prints `uid=0`.

**How we found it.** The first on-device audit listed setuid files. We confirmed root over ADB. One
community report says it only works from a UART shell; on our unit it worked over plain ADB.

**Detail.** It gives uid 0 but without `CAP_DAC_OVERRIDE`, so it can't open partition nodes or other
apps' data directories directly. That turned out not to matter much, because the raw eMMC was
world-writable anyway (2.1).

**Impact.** Any process that can execute files, which is every app, can run commands as root.

**Severity.** Critical.

**Fix.** The hardening module mounts a stub over it: a shell script, mode `0755`, no setuid, that prints
"disabled by HY450 hardening" and exits with status 1. The module's installer explicitly sets no setuid
bit anywhere. The vendor removed this binary themselves in their 2026 firmware for the H726 models, which
we take as a quiet admission.

### 1.2 The `qw` daemon

**What it is.** `qw --daemon` is a Superuser daemon in the style of koush's old Superuser, started as root
by `qw.rc` at every boot. In the July image it automatically allows the root, system and radio users. So
any app running as the system user (and there are several, see 4.1) gets root through it.

**How we found it.** Running process list in the first audit, then static analysis of the binary
(`../re/vendor/REPORT.md`). A community project reports its socket is `0777` and gives root to any uid;
we did not test that claim ourselves.

**Impact.** Root for any system-uid app at least; possibly for any app.

**Severity.** Critical.

**Fix.** Module stub (`exit 0`) mounted before the service starts, plus `setprop ctl.stop qw` in
post-fs-data, first thing in `service.sh`, and in the 60-second watchdog loop. Guard also has an
(off by default) switch to stop it without root. Note that `getprop init.svc.qw` can lie after the
process is killed; `pidof qw` is the reliable check.

### 1.3 `systemmixservice`

**What it is.** A binder service named `softwinner.systemmix`, from Allwinner's SDK, running as root. Its
methods: read any file, create or overwrite any file, delete and rename files, make directories with mode
`0777`, mount and unmount any filesystem with caller-chosen flags, get and set any system property
(including `ctl.*` and `sys.powerctl`), and replace the boot logo and boot animation.

Its `onTransact` checks exactly one thing: that the caller spelled the interface name right. No uid
check, no permission check, no path filter.

**How we found it.** Static analysis of the library and the SELinux policy (`../re/systemmix/`), then a
check on the device. The vendor policy lets all app domains call it, and with SELinux permissive the
policy doesn't matter anyway.

**Who uses it.** Nobody. No APK, JAR or native binary in the firmware references it. On the device the
only process holding a reference was servicemanager. The same libraries ship byte-identical in a sibling
firmware that carries the full BADBOX 2.0 malware chain.

**Impact.** Any app can read or write any file as root.

**Severity.** Critical.

**Fix.** Module stub at `/system/bin/systemmixservice` (`exit 0`), mounted before the service class
starts, plus a `ctl.stop systemmix` fallback at boot and every 60 seconds. Verified after reboot:
`service check softwinner.systemmix` reports "not found", no crashes, nothing missing.

### 1.4 `hotel_server.sh` and `replace_file.sh`

**What they are.** Two root shell scripts triggered by properties:

- `persist.sys.hotelserver_run=1` makes root copy files from `/sdcard` into `/oem`: `customer.prop`
  (which init loads as system properties at boot), preinstall APKs (installed silently at the next boot),
  config files, and boot logos into the `bootloader_a` partition.
- `persist.sys.replace_start=1` makes root run `cp -rf /storage/*/resource_update/oem/* /oem/`, so a USB
  stick can write anything into `/oem`. In the July build this copy got wider than in February.

**The extra twist.** PhoneWindowManager sets the first property when it receives the broadcast
`com.htc.hotel_server_run`, and that broadcast is unprotected. An app with no permissions at all can send
it.

**How we found it.** Reading init scripts and the framework (`../re/vendor/REPORT.md`,
`../re/framework/`).

**Impact.** Any app can plant files that run as root at the next boot. Chained with 3.3, that's a
persistent root service.

**Severity.** High (Critical in combination with 3.3).

**Fix.** Both scripts are replaced by `exit 0` stubs. Post-fs-data resets
`persist.sys.{hotelserver_run,replace_start,license_file,cp_oem_config,install_start}` to 0 before init
can act on them. The broadcast still gets through, but now it starts a script that does nothing.

### 1.5 `dbgserver`

**What it is.** A vendor root TCP debug server offering i2c, register and `/dev/hidtvreg` access (a
community project puts it on TCP 65528 and calls it unauthenticated). It is "disabled" in init and starts
when `persist.vendor.dbgserver=1`.

**How we found it.** Init scripts and the binary (`../re/vendor/REPORT.md`). Our kernel report first
said only `vendor_init` could set that property. Then we proved otherwise: unprivileged `adb shell`
(uid 2000) set `persist.vendor.dbgserver` successfully, because SELinux only logs denials (3.2).

**Impact.** Any app can start a root network service that exposes hardware registers and memory.

**Severity.** High.

**Fix.** The module puts a stub at `/system/vendor/bin/dbgserver` that runs `sleep` forever instead of
exiting. (It has to idle: init restarts this service whenever it exits.) The property is reset at boot and
the 60-second loop stops the service if it's running. Verified: `setprop ctl.start dbgserver` leaves
nothing listening.

### 1.6 `hotack.adb.root`

**What it is.** A vendor property baked into adbd (`com.android.adbd/bin/adbd`): when it is `1`, adbd
keeps root even though `ro.debuggable=0`. Nothing in the image sets it. ADB authorisation itself is intact
(`ro.adb.secure=1`, the stock AOSP authorisation code), so this is not an authentication bypass.

**How we found it.** Strings and decompiled code of adbd (`../re/framework/`).

**Impact.** Anyone who can set the property and already has authorised ADB gets root ADB. While SELinux
is permissive, any app can set it (inferred from 3.2; we did not try this particular property).

**Severity.** Medium.

**Fix.** Post-fs-data resets it to 0 if it's 1, and Guard's health check flags it. A late `setprop` by an
app is only fully blocked once SELinux enforces.

## 2. World-writable storage and memory

### 2.1 The whole eMMC is `0666`

**What it is.** The vendor's ueventd rules create `/dev/block/mmcblk0`, the entire flash chip, as `0666`.
Every app can read and write every partition, the bootloader, the U-Boot environment and the secure
storage area holding the HDCP keys and serial number.

**How we found it.** `ls -l` in the first audit. We then used it ourselves: our full backup was taken
over Wi-Fi by reading this node, before we had root.

**Impact.** Any app can read everything on the device, including other apps' data at block level, and
can brick it or implant a persistent backdoor in boot images. Since secure boot is off and AVB is not
enforced (see [root.md](root.md)), a modified boot image will boot.

**Severity.** Critical.

**Fix.** Guard sets it to `0660` at every boot and whenever it runs (switch, on by default). The module
does the same, earlier, in post-fs-data. Verified after reboot. Removing both returns it to `0666`.

### 2.2 Physical RAM, four ways

**What it is.** Four vendor device nodes are `0777` and give access to physical memory:

| Node | What the driver allows |
|---|---|
| `/dev/hidtvreg` | mmap of a user-chosen page offset, plus an ioctl that reads any physical address |
| `/dev/sunxi_memremap` | an ioctl that remaps a user-supplied physical address |
| `/dev/cpu_comm` | mmap with an unbounded page offset |
| `/dev/demux` | a fixed physical page, user-chosen length (inferred) |

There is also `/dev/mcu_comm` (`0777`), used by the TV service. Each of these is functionally `/dev/mem`.

**How we found it.** Disassembly of the drivers in the unstripped kernel (`../re/kernel/REPORT.md`). At
first we thought SELinux limited them to privileged apps and a few HALs. Then we measured that SELinux is
permissive, which made every one of them reachable from any app.

**Impact.** Read and write all RAM from an ordinary app: every secret, every process, the kernel itself.

**Severity.** Critical.

**Fix.** Two layers:

- Module flag `lock_nodes`: `system:media 0660` for these five, so only root, system and the media
  group can open them. Before switching it on we watched which processes held them during real use
  (video playback, encoding, keystone, the live-TV app): only the root TV service (`cpu_comm`,
  `mcu_comm`) and mediaserver (`cedar_dev`). Everything kept working.
- `hy450fix.ko` patches the drivers' file operations in place and logs every mmap and ioctl to
  `/proc/hy450fix` (mode `0600`), with optional limits.

### 2.3 The video engine nodes

**What it is.** `/dev/cedar_dev` and `/dev/cedar_go` (the Allwinner and Google video decoder blocks) are
`0666`, and their mmap length is not checked.

**How we found it.** Driver disassembly, then an audit of real use with `hy450fix.ko` in logging mode:
every mmap in every test (H.264, HEVC and VP9 playback, H.264 encoding, YouTube) was offset 0, length
`0x1000`, by mediaserver or the codec process. `cedar_go` was never opened at all.

**Impact.** Physical memory access from any app (inferred from the unchecked length).

**Severity.** High.

**Fix.** `hy450fix.ko` with `limit cedar 0x1000 0 0` and `enforce 1`, saved in the module's limits file
and applied at every boot. Zero denials during normal playback. `lock_nodes` sets both to
`media:camera 0660`. `cedar_go` stays in audit mode until we see something use it.

### 2.4 `/dev/sunxi_smc`

**What it is.** `0666`. Its one ioctl reads up to 10 words through the secure monitor's `readl` call. The
secure monitor only allows a short whitelist of addresses, one of which overlaps the eFuse area where an
HDCP key lives (inferred).

**Severity.** Low.

**Fix.** `lock_nodes` sets it to `media:media 0660`.

### 2.5 The projector control class

**What it is.** `/sys/class/prj/*`, 18 attributes, all `0777`. Two bugs stand out:

- `bl_duty` dereferences a NULL pointer (this board has no backlight entries), and `panic_on_oops=1`
  turns that into a reboot. **Merely reading the file reboots the device.** Writing it does too.
- `blid` and `fanid` accept any index, and `speedlevel` then writes out of bounds in kernel memory.

Neighbouring nodes (`prj343x` sensors, the accelerometer's raw register interface) were `0777`/`0666` too.

**How we found it.** The hard way, for the first one: reading `bl_duty` rebooted the projector during a
fan investigation. Then disassembly.

**Impact.** Any app could reboot the device at will, or attempt a kernel write.

**Severity.** High.

**Fix.** The module chowns these nodes to `system:system 0660`. `hy450fix.ko` makes `bl_duty` return
`ENODEV` instead of crashing, range-checks `blid`/`fanid`/`speedlevel`, and refuses input the vendor
parser would have misread. Verified: reading `bl_duty` returns an error and the device keeps running.

## 3. SELinux, properties and boot configuration

### 3.1 SELinux is permissive

**What it is.** `getenforce` says `Permissive`. The vendor_boot command line carries
`androidboot.selinux=permissive`, and on this user build init honours it.

**How we found it.** We first assumed the user build would ignore the flag and enforce anyway (several
of our early reports say so). A measurement on 2026-12-02 proved that wrong. Every "SELinux only lets X
reach Y" statement in our older notes is void.

**Impact.** Android's mandatory access control does nothing. Only Unix file modes stand between apps and
the rest of the system. That's why most of section 2 is Critical rather than High.

**Severity.** Critical.

**Why we haven't simply switched it on.** In one 8-minute capture there were about 116 would-be denials
from system_server, the TV service, the composer, the audio HAL, the sensors HAL, init and others. We
grouped them into 47 distinct pairs: about half harmless, the rest would break the IR remote, low-memory
killer whitelist, lamp and fan control, autofocus, voice remote, volume saving and more. Our OTA keeps
the permissive flag for that reason.

**Fix status.** Partly mitigated by removing the dangerous targets (section 1). A draft policy covering
the real breakage, validated against the July policy, and a staged plan (rules live while permissive,
then a short enforcing window, then enforcing after boot, then before zygote) are in
`../re/selinux/`. Not installed yet.

### 3.2 Any app can set properties and start services

**What it is.** Android 11's property service only checks SELinux. With SELinux permissive, **any app
can set any property that doesn't start with `ro.`, and can start or stop any init service** through
`ctl.start`/`ctl.stop`.

**How we found it.** Policy reading, then a proof: unprivileged `adb shell` set a vendor-reserved
property (`persist.vendor.dbgserver`) and got a "permissive=1" denial in the log instead of a refusal.

**Impact.** Every property-triggered root service in section 1 is reachable by any app, and so are
`sys.powerctl` (reboot or power off) and the vendor root triggers.

**Severity.** Critical.

**Fix status.** Every vendor root service that an app could start is now a stub (1.2 to 1.5). The rest of
this class closes only with SELinux enforcing.

### 3.3 `/oem`: a world-writable boot configuration partition

**What it is.** `/oem` is the `media_data` partition: FAT, mounted read-write with `fmask=0000` and
`dmask=0000`, so every file in it is effectively `0777`. Init also does `chmod 777 /oem`. The vendor's
own init file has the read-only mount line, commented out.

Init loads `/oem/customer.prop` as system properties at boot, and `/oem/etc/init/*.rc` as init services,
as root. That directory doesn't exist yet, so any app could create it. The partition also holds the IR
remote tables, input keylayouts, the low-memory-killer whitelist, the boot logo and animation, and
permission-override files (3.4).

**How we found it.** Strings in `/system/bin/init` and ueventd, then the mount table on the device.
A community post documents using `/oem/customer.prop` to get ADB root without flashing, which is the
same door seen from the other side.

**Impact.** Any app can install a root service that starts at the next boot.

**Severity.** Critical.

**Fix.** Module flag `oem_ro` remounts `/oem` read-only in post-fs-data, before any app starts. Guard's
health check and the module's watcher flag a planted `/oem/etc/init`, root-ADB lines in `customer.prop`
and a read-write `/oem`.

**The catch we hit.** We first checked file modification times, saw nothing written in three days, and
concluded nothing writes `/oem` in normal use. Wrong: the audio HAL saves every volume step to
`/oem/audio_config.ini` and then applies the saved value. With `/oem` read-only, the save failed silently
and the volume slider moved while the sound stayed at the old level. The module now keeps that one file
in `/data/vendor/hy450/`, bind-mounts it over the original, and only then remounts `/oem` read-only.
Lesson learned: only an A/B test proves a file isn't written.

On the first boot after our OTA v3 the read-only remount failed with `EBUSY` for reasons we never found.
The module now retries at boot and every 60 seconds and logs to `/data/adb/hy450/boot.log`.

### 3.4 Permission-grant whitelists

**What it is.** The vendor framework (`PrjScreen`) reads four lists:

- `grant_permission_apps.ini`: listed packages receive **every install-time permission, signature
  permissions included**.
- `allow_skip_permissions_review.ini`: listed packages skip the legacy permission review.
- `porvider_whitelist.ini`: URI grants allowed from the system uid.
- `unknow_source_whitelist.ini`: exists; we found no reader.

The stock lists named eleven packages, several of which aren't installed (dangbei launcher and store,
bestv, a hisilicon file explorer, baidu input and others). Anyone publishing an app under one of those
package names would get every permission on install. Copies in `/oem/etc/` take precedence over the
system ones.

**How we found it.** Decompiled framework (`../re/framework/`).

**Severity.** High.

**Fix.** The module overlays all four files with lists of only the apps that are actually installed and
need it (the voice search app, plus the vendor video player for grants). `oem_ro` stops anyone planting
an `/oem/etc` override, and the watcher reports one if it appears.

## 4. Signing keys

### 4.1 The platform key is the public AOSP test key

**What it is.** Android signs its core system apps with a "platform" key. Apps signed with the same key
can ask to run as the system user. AOSP publishes a test platform key for development builds; real
products are supposed to replace it. This firmware didn't. The framework, Settings, the launcher and all
vendor apps are signed with the public test key (certificate SHA-256 starting `C8:A2:E9:BC:CF:59:7C:2F`).

**How we found it.** We fetched the test key from AOSP's `android11-release` branch and compared
fingerprints (`../device-audit/check-platform-key.sh`).

**Impact.** Anyone can write an app that runs as the system user on this device. Several vendor apps
already do: StoreOS, the OTA updater, the casting receiver. A system-uid app plus 1.2 means root.

**Severity.** Critical.

**Fix status.** Can't be fixed without re-signing the whole system, which would break the vendor-signed
verified-boot chain. We turned it into a tool instead: HY450 Guard is signed with this key, runs as the
system user, and needs no root. Everything else on this page relies on closing what a system app can do
next.

### 4.2 OTA updates trust the public AOSP test key

**What it is.** `update_engine` verifies update payloads against `/system/etc/security/otacerts.zip`.
On this device that file holds one certificate: the AOSP test key (SHA-256 starting `A4:0D:A8:0A`). The
vendor's own OTA is signed with the same key (`../device-audit/check-ota-key.sh`).

**Impact.** Anyone can build an update this device will accept. Combined with the plain-HTTP updater
(5.1), anyone on the network path could push firmware. We proved the first half ourselves: our own
self-built OTAs installed fine, which is also how we rooted it ([root.md](root.md)).

**Severity.** Critical.

**Fix.** The module replaces `otacerts.zip` with one that contains only our own RSA-4096 certificate.
From then on `update_engine` accepts only payloads signed with our private key. On the PC, AOSP's
payload checker accepts our rollback package with our certificate and rejects the test key; on the
device, OTA v3 signed with our key installed cleanly (2026-12-02).
Disabling the module brings the test key back, which is the escape hatch if our key were ever lost.

## 5. Network-facing problems

### 5.1 Vendor OTA updater over plain HTTP

**What it is.** `com.htc.htcotaupdate` checks `ota.triplesai.com:8080` and a second host plus a hard-coded
IP, all plain HTTP, sends the MAC address, serial number and sales channel, and installs
`/cache/update_signed.zip` through the recovery system. The 2026 firmware for other models added an HTTPS
endpoint but kept the old ones.

**Impact.** With 4.2, a man in the middle could serve a malicious update. Without 4.2, it still leaks
device identifiers in the clear.

**Severity.** High.

**Fix.** Disabled by Guard (re-disabled within about 2 seconds if anything turns it back on), hidden by the
module, hosts null-routed, the IP rejected by the module's outbound firewall. Three more update channels
exist; see the [malware page](malware-and-residential-proxies.md#the-other-update-channels).

### 5.2 Casting app: remote control from the LAN, no authentication

**What it is.** `com.android.toofifi`, the screen-casting receiver, runs as the system user and listens on
TCP 7889 and UDP 6889 (plus several helper ports). Anyone on the same network can send it commands to
press keys, inject touches anywhere on screen, type text into the focused field, list installed apps and
launch any app. There is a PIN command, but it only returns a result; it doesn't gate the others. The
remote power-off command exists but is switched off in this build. A mirroring mode captures the screen
with projection permission granted automatically (inferred).

**How we found it.** Static analysis of the app (`../re/casting/` scripts); the command dispatch path has
no PIN, session or address check. The 2026 version for H726 models is unchanged in this respect.

We're deliberately not documenting the protocol in more detail than that.

**Impact.** Anyone on your Wi-Fi (a guest, a compromised laptop, a smart plug with bad firmware) can
drive the projector like a remote control with a touchscreen: open apps, type, change settings. Since the
injected keys come from a system app, they can go anywhere a user could.

**Severity.** High.

**Fix.** The module's inbound firewall drops TCP 7889, 7890, 8890, 10008 to 10013 and UDP 6777 to 6999
and 10014 to 10016. These are exactly the ports the app listens on. AirPlay, DLNA and the other casting
protocols use different ports and still work. Flag `casting_remote` reopens them if you want the phone
remote feature. Disabling the app altogether also works but kills wireless casting.

### 5.3 Casting app: self-updater

**What it is.** The same app checks `server.mphotool.com:8680` over plain HTTP, with the MAC address in
the URL. The server answers with a download URL and an MD5 sum. The app downloads the APK, checks it
against the MD5 the same server supplied, and installs it silently as the system user.

**Impact.** Anyone on the network path gets code running as the system user, which with 1.2 meant root.

**Severity.** High.

**Fix.** The module disables the app's `UpgradeService` component and rejects outbound TCP 8680. We left
`server.mphotool.com` resolvable on purpose, because casting licence activation uses it.

### 5.4 StoreOS silent install channel

The vendor app store can silently install, uninstall and launch anything its server names, as the system
user. This is the biggest door on the device and has its own section on the
[malware page](malware-and-residential-proxies.md#storeos-the-delivery-truck). Severity Critical.
Fixed: disabled by Guard, hidden by the module, its self-installed update removed, its hosts null-routed.

### 5.5 StoreOS exported services and LAN upload server

**What it is.** Two StoreOS services are exported without a permission: any app can make it fetch the app
list or show a system-uid update dialog for a URL of its choice. While its upload screen is open, StoreOS
runs a web server on ports 8899 to 8908 with install, uninstall and delete endpoints, protected by an
8-character token.

**Severity.** Medium. **Fix.** StoreOS is disabled and hidden; nothing listens.

### 5.6 Sound-trigger console on TCP 14035

**What it is.** The audio HAL process exposes the AOSP *stub* sound-trigger HAL's test console on
TCP 14035 on all network interfaces: an unauthenticated text console meant for faking wake-word events in development. When a
client disconnected, the audio service crashed and restarted. That process also holds access to the
physical-memory nodes in 2.2, so a memory bug in the console would be a short path to all of RAM
(inferred).

**How we found it.** Port-to-process mapping on the device, then connecting to it.

**Severity.** Medium.

**Fix.** Module firewall drops inbound 14035 (IPv4 and IPv6). Removing the library would also need the
VINTF manifest entry removed, which we haven't done.

### 5.7 ADB over the network

`service.adb.tcp.port=5555` is set and ADB over Wi-Fi is on. It still requires an authorised key, and we
use it (it's our only way in without a USB A-to-A cable). Flag `adb_lan_off` firewalls it. Severity Low.

## 6. Physical access: remotes, USB sticks and buttons

### 6.1 Factory IR codes

**What it is.** The vendor keylayouts map factory remote codes (NEC address `0x3412` and others) to
`PRJ_FACTORY_RESET`, `PRJ_CLR_DATA` and a set of test modes. Any cheap IR transmitter, or a phone with an
IR blaster, can send them.

**Severity.** Medium (needs line of sight).

**Fix.** The module overlays six vendor keylayouts with 74 factory and test mappings commented out. All
other lines are byte-identical to stock. Our remote is a Bluetooth LE remote with its own keylayout, so
this doesn't affect it. The front-panel keylayout with factory keys in `/oem` turned out not to be loaded
by any input device.

### 6.2 U-Boot wipes the device on three key presses

**What it is.** U-Boot's own device tree has an IR "boot recovery" node in factory-wipe mode: **three
presses of HOME or VOLUME UP within 3 seconds while the projector is powering on** make U-Boot set the
"boot factory and wipe data" flag. That erases `/data`, and with it Magisk, our module's settings, Guard
and every app.

A popular community tip ("spam Vol+ at power-on to enter FEL mode") triggers exactly this on our unit.
There is no IR path to FEL here.

**Severity.** Medium (an annoyance more than an attack, but a destructive one).

**Fix.** None in software short of patching U-Boot, which is single-copy and not worth the risk. Just
don't press keys during power-on.

### 6.3 USB-stick reflash at power-on

**What it is.** On a normal boot, U-Boot checks its device tree, and if `auto_update` is set (it is), it
loads `update/auto_update.txt` from a USB stick and runs it. The community uses this to reflash full
images. U-Boot's anti-rollback check only refuses an *identical* version, not an older one.

**Impact.** Anyone with physical access and a USB stick can reflash the device at power-on. Whether such
a flash keeps the HDCP keys and serial number is unknown.

**Severity.** Medium (physical). **Fix.** Open. It's also a recovery path, so we're not in a hurry.

## 7. Old components

### 7.1 WebView 83

The system WebView was AOSP `com.android.webview` 83.0.4103.120, a Chromium from mid-2020, and the
firmware's provider list allowed only that package, so the Play Store could never update it. Every login
page, in-app browser and ad rendered with it. Severity High.

**Fix.** The stock WebView is signed with the public test key (4.2), so a newer build re-signed with the
same key installs as a normal update. We repackaged Google's stable WebView 158 under the AOSP package
name. Details and undo in [defanging-stock-firmware.md](defanging-stock-firmware.md#webview-158).

### 7.2 Mali GPU driver r20p0

The GPU kernel driver is Arm's Mali r20p0 (UK 11.17, around 2019). `/dev/mali0` is `0666` and must stay
that way, because every app that draws anything uses it. We checked the code for the fixes of the Mali
bugs that were exploited in the wild: CVE-2021-28663, CVE-2021-28664, CVE-2022-22706, CVE-2022-38181,
CVE-2023-26083 and CVE-2023-4211 are all unfixed; CVE-2022-36449 and CVE-2022-46395 most likely too
(inferred). Severity High: these are exactly the bugs real-world Android exploit chains used.

**Fix.** A newer Arm driver, r38p2, with our Allwinner glue and two patches, swapped in at boot. The
vendor's 2019 userspace driver runs on it unchanged. Details in
[defanging-stock-firmware.md](defanging-stock-firmware.md#patched-mali-r38p2-gpu-driver).

### 7.3 Patch level 2022-02-05

The security patch level is honest: the January and February 2022 fixes are present; the May 2022 fixes
are missing, and so is everything after. All mainline APEX modules are still the factory version. libwebp
CVE-2023-4863 is unpatched (inferred). Severity High. **Open:** fixing this means rebuilding AOSP
components, which is outside what a systemless module can do.

### 7.4 Kernel 5.4.99

The kernel is a vendor 5.4.99 fork whose source was never published. Missing hardening: no
`SLAB_FREELIST` hardening, no `INIT_ON_*` by default, no `FORTIFY_SOURCE`, no `DMESG_RESTRICT`. Module
signing is off (useful to us, also to anyone with root). Likely reachable bugs, inferred from version
ranges only: CVE-2021-0920, CVE-2024-36971, and over USB CVE-2024-53104, -53197 and -50302. Not
reachable: CVE-2021-22555, CVE-2022-0185, Dirty Pipe. Severity Medium.

**Fix status.** Our OTA v3 adds `init_on_free=1` to the kernel command line (freed memory gets zeroed),
confirmed active with a small check module, with no measurable cost. Real CVE fixes need the source.

### 7.5 Casting native code

The AirPlay library embeds Mongoose 6.15 (CVE-2019-13503 and others), an engineering-build mDNSResponder
and libplist. The USB-cast player bundles FFmpeg 4.0 and OpenSSL 1.0.2q (end of life). The Huawei Cast+
component pairs with a PIN (inferred); DLNA has no authentication, as the UPnP standard allows.
Severity Medium. **Partly mitigated:** the firewall closes the remote-control ports, but AirPlay and DLNA
stay open so casting works.

## 8. Smaller things

### 8.1 Unprotected fan broadcast

PhoneWindowManager acts on `com.htc.set_fan_power` from any sender, switching the fan off. Our first
reading was that the fan watchdog would then power the unit off. A later look at the driver showed that
switching the fan/lamp line off pauses the watchdog, so the more likely result is a running device with
no fan (inferred). Either way, any app can do it. Severity Medium. **Open:** locking the sysfs node
doesn't help, because system_server does the write.

### 8.2 Other world-writable nodes

`/dev/input/*` is `0666` (with SELinux permissive, apps can probably read and inject input events;
inferred), init sets `/dev/video*`, the focus motor nodes and the fan PWM to `0777`, and the focus motor
has commands that bypass its end-stop. The Wi-Fi RF `scan_device` node is `0666` with no capability
check. The module's current scripts don't touch these. Severity Medium (inferred).

### 8.3 Usage broadcast

The modified `ProcessRecord` sends an implicit `com.intent.AppAliveTime` broadcast with the foreground
package and time. No permission is required to receive it, so any app can watch what you use. Severity
Low. Open.

### 8.4 Play Protect switched off at boot

A vendor boot script, `appsdisable`, disables Google boot receivers, Play Protect among them. Severity
Low. Open; re-enable with `settings put global start_disable 0` if you want to try.

### 8.5 Thermal throttling at 105 °C

Not a security bug, but a safety one: nothing is bound to the 80 °C trip, and CPU/GPU throttling only
starts at 105 °C (critical at 115 °C). There is no temperature sensor on the fan; the only thermal shutdown
is a stalled-fan watchdog. The module lowers the passive trip to 90 °C and caps the CPU at its lowest
step while the screen-off screensaver has the fan switched off.

### 8.6 Secure world

The ARM Trusted Firmware is a debug build of a 2014-era v1.0 fork; OP-TEE is 3.7 from 2023 and probably
affected by CVE-2022-46152 and CVE-2023-41325 (not verified). The eFuse-burn calls are only reachable
from root or the kernel. The trusted-app signing key is the vendor's own, not OP-TEE's public default, so
there's no trusted-app loading hole. Severity Low on a single-owner device. No action.

### 8.7 CloseDialog

In the July build the vendor's power-menu app gained microphone and internet permissions, a voice SDK
and a DeepSeek client with a hard-coded API key. It runs as the system user. It has been disabled on our
unit since day one (Guard keeps it disabled), which is also why a short power-key press did nothing
until Guard took over that key.

## What is still open

In order of how much it bothers us:

1. **SELinux permissive** (3.1, 3.2). The draft policy exists; the on-device capture comes next.
2. **Patch level 2022-02** (7.3) and the unpatched 5.4 kernel (7.4). Needs a firmware rebuild or the
   vendor's source.
3. **Remaining world-writable nodes** (8.2) and the fan broadcast (8.1).
4. **Physical paths** (6.2, 6.3). Acceptable for a device in our own living room.

## Raw notes and sources

Everything above comes from these notes and reports, which have the evidence (addresses, strings,
measurements):

- [`../docs/security.md`](../docs/security.md): the running security log, incl. systemmix, `/oem`, SELinux and casting.
- [`../docs/firmware-deep-dive.md`](../docs/firmware-deep-dive.md): bootloader, kernel, vendor services, round 2 findings.
- [`../docs/mods.md`](../docs/mods.md) and [`../docs/v3-plan.md`](../docs/v3-plan.md): what was installed when, and how it was verified.
- [`../docs/community-4pda.md`](../docs/community-4pda.md): community reports, marked as such.
- [`../re/vendor/REPORT.md`](../re/vendor/REPORT.md): root daemons, init triggers, TV service.
- [`../re/kernel/REPORT.md`](../re/kernel/REPORT.md): device nodes, `prj` bugs, kernel config.
- [`../re/selinux/REPORT.md`](../re/selinux/REPORT.md): denial analysis and the enforcing plan.
- [`../re/mali-kernel/REPORT.md`](../re/mali-kernel/REPORT.md) and [`../re/mali/REPORT.md`](../re/mali/REPORT.md): GPU driver CVEs and ABI.
- [`../re/bootloader/REPORT.md`](../re/bootloader/REPORT.md): secure boot, IR wipe, USB-stick flash.
- [`../re/secure/REPORT.md`](../re/secure/REPORT.md): ATF, OP-TEE, SCP.
- [`../re/febjuly/REPORT.md`](../re/febjuly/REPORT.md) and [`../re/newfw/REPORT.md`](../re/newfw/REPORT.md): what changed between builds and in the vendor's 2026 firmware.
- [`../re/malware/REPORT.md`](../re/malware/REPORT.md): StoreOS and the other vendor apps.
- Scripts: [`../re/framework/`](../re/framework/), [`../re/casting/`](../re/casting/), [`../re/systemmix/`](../re/systemmix/), [`../device-audit/`](../device-audit/).
