# Community knowledge and model variants

We are not the first people to open one of these projectors up, in software or with a screwdriver.
This page collects what the 4PDA forum, XDA and a handful of open-source projects have learned about
the HY450 and its many siblings, sorts out which "HY-something" runs on which chip, lists the known
problems with their fixes, and says where our own findings agree, disagree or add something new.

Community statements are user reports unless we say we checked them. We paraphrase; post numbers and
links are there so you can read the originals.

## Contents

- [The naming mess](#the-naming-mess)
- [Variants of the HY450](#variants-of-the-hy450)
- [The sibling family](#the-sibling-family)
- [The 4PDA HY450 thread](#the-4pda-hy450-thread)
- [Known problems and fixes](#known-problems-and-fixes)
- [XDA and other forums](#xda-and-other-forums)
- [Open-source projects](#open-source-projects)
- [Firmware hunting: is there anything newer?](#firmware-hunting-is-there-anything-newer)
- [How our findings compare](#how-our-findings-compare)
- [Raw notes and sources](#raw-notes-and-sources)

## The naming mess

Magcubic (and the factories behind it) reuse model names across chips, boards and even SoC vendors.
Some ground rules we learned the hard way:

- **"HY450" is not one device.** There's the original HY450 (ours), the HY450C, the HY450 Max and an
  HY450 Pro that is mentioned but rarely seen. They don't all share a chip.
- **Two Allwinner platforms are in play.** The **H713** family (`sun50iw12p1`, platform `ares`,
  Android 11, 32-bit userspace) and the **H726** (`sun50iw15`, platform `hermes`, Android 14). Our
  HY450 is H713, marketed as "H716M" and marked H716 on the chip.
- **"HY300" even covers a Rockchip.** The HY300-Ultimate project documents an HY300 built on a Rockchip
  RK3326 with Android 12 and a completely different software stack.
- **Download labels are unreliable.** Re-upload sites label chips wrong in both directions. We stopped
  trusting labels and read build properties instead; see
  [firmware-internals.md](firmware-internals.md#finding-the-right-firmware-for-your-board).

## Variants of the HY450

| Variant | Chip / Android | What we know |
|---|---|---|
| **HY450** (ours) | H713 ("H716M"), Android 11, board `h716m-tuna_p3`, 2 GB DDR3 | Builds Feb 2025 and Jul 2025 seen. Mainboard silkscreen `HY450_QZ713_V1`. 1080p 4.5" LCD. |
| **HY450C** | 4PDA users: brighter, louder, less dust-proof, runs autofocus at every power-on (#127) | XDA reports an HY450C build `Projector_20251225` on the H726 / Android 14 platform with an AIC8800D80 Wi-Fi chip and MagcubicOS 1.0.13. Its LED trimmer sits elsewhere (#107, #142). |
| **HY450 Max** | Conflicting reports, see below | Throw ratio 1.0:1, a replaceable foam filter around the lens, about 71 °C CPU after 2 h at 22 °C room temperature (#116). |
| **HY450 Pro** | Unknown | Only mentioned. |
| Unbranded copies | Unknown | Sold on Ozon, per 4PDA. |

The HY450 Max deserves a paragraph. On 4PDA, users said its info screen claims "Android 14" but that it
is really the same Android 11 platform (#105, #113). The rooted "HY450 Max" image we examined from the
XDA MediaFire folder (build `Projector_20260425`) is genuinely H726 / Android 14. visorcraft's HY450 Max
toolkit calls it H713 and reports a retail build `Projector_20260821`. So either both chips have been
sold under that name, or someone's label is wrong. If you own a Max, check `ro.hardware` before taking
anyone's advice, ours included.

## The sibling family

These are the models whose firmware we compared with ours. "Same platform" means H713 / Android 11
with the same vendor base (the build user `hotack` turns up everywhere).

| Model | Chip | Builds seen | Relation to ours |
|---|---|---|---|
| HY310 | H713 | Projector.20250214, Projector.20250724 | **Electrically almost identical**: same display firmware, panel files, fan, motor, IR and Wi-Fi pins. 1 GB DRAM vs our 2 GB, different accelerometer. The mainline Linux project's main target. |
| L018 | H713 (older builds), H726 (Dec 2025 build) | Projector.20250514, projector.20251202 | Same platform for the H713 builds. One user reports a Sept 2026 L018 update blocked developer options. |
| HY300 Pro / Pro+ | H713 for older builds, H726 for newer | projector.20250506, projector.20250922 (H713); 20251107 to 20260116 (H726) | Different board (`h713_tuna_p3`): 720p panel, other pins, DC focus motor. Some units ship extra malware (`com.hotack.silentsdk`). |
| HY320 | H713 | UI_Veng.projector.20241119 | Same platform; the ReHY320 project's subject. HY320 Pro builds are H726. |
| HY350 | H713 | UI_Veng.projector.20241025 | Old build. |
| HY350 Max | H726, Android 14 | Projector_20260113 (official) | Other chip. FloForge's CleanRom target. |
| HY300 Max, HY300 Ultra | H726 | 20250806, 20250918 | Other chip. |
| HY350GT / HY300GT | Different platform | Use `update.swu` (SWUpdate) | Not comparable. |
| HY300 (some units) | Rockchip RK3326, Android 12 | | Not even Allwinner. |

What carries over between siblings and what doesn't:

- **Carries over (same H713 platform):** the security findings. The setuid `wifi` su, the `qw` root
  daemon, `systemmixservice`, `dbgserver`, the `hotel_server` and `replace_file` scripts, the root
  switch in adbd and the IR factory-reset are byte-identical between our July build and the HY300 Pro+
  20250922 build. The software fixes mostly carry over too.
- **Doesn't carry over:** anything board-level. boot0 (DRAM timing), U-Boot (with its device tree),
  `Reserve0` (panel timing), kernel modules (the HY300 Pro+ 00049 kernel is from another SDK branch and
  fails our vermagic).
- **H726 is a different world.** Different SoC, Android 14, Magisk patches `init_boot` instead of
  `boot`, and Android TV Magisk modules from the H713 threads bootloop it.

## The 4PDA HY450 thread

The Russian 4PDA forum has the one real HY450 community thread (topic 1102310): 8 pages, 147 posts,
February 2025 to November 2026. It blocks automated fetching, so we read it in a normal browser. The
first post holds little more than a few links. The main topics, in order of how much space they get:

**LCD burn spots.** The big one. After about two months, brown or yellow spots appear on the 4.5" LCD
(#66–#70, #97, #100). Heat and light from the LED cook the polariser film on the heat glass. The
community fix is to turn down the LED driver's trimmer resistor:

- Drill a small hole in the bottom of the case, about 80–83 mm × 39 mm (with the unit upside down and
  the power socket toward you on the right: 80–83 mm from the left short edge, 39 mm from the far long
  edge). The trimmer sits about 20 mm deep, beside the LED's positive terminal (#18; the original
  source was a Telegram channel).
- Turn it about 20 turns counter-clockwise. There's no hard stop. Users aim for about 72 W at the
  wall (#92), roughly 30 % less brightness (#70).
- Users who did it early never got spots (#70). One user lowered lamp power from 120 W to 100 W (#134).
- On the HY450C the trimmer is elsewhere (#107 found only a shielding pad; #142 found it, still about
  20 turns).

Our addition: the "Lamp" brightness setting in MagcubicOS does **not** reduce LED power. It writes to
a backlight node, and mainline reverse engineering shows that path doesn't reach the LED on these
boards. We tested it: Lamp 100 → 50 made no visible difference. The trimmer is the only fix we know.
Later posts (#138–#141, Aug 2026) report dead LEDs as well.

**Cooling.** CPU temperatures of 87–92 °C under HDMI or video in stock form (#11, #80, #94, #132).
What people tried:

| Mod | Result (user reports) |
|---|---|
| 92 mm fan on top, blowing through holes cut in the case | Best result: board ≤ 50 °C (#24, #27) |
| 120 mm exhaust fan at the back | 92 → 64 °C in one report (#80), only about 5 °C in another (#81); 90 → 80 °C on a 450C (#94) |
| Heatsink glued onto the SoC | About −10 °C (#13) |
| Rear fan sealed with hot glue, own 12 V supply | "Solved overheating" (#145) |

One useful fact from #81: the internal blower cools the LCD and the LED heatsink (intake → LCD → LED),
and the Android board is passively cooled and separate. This matches our measurements: CPU and GPU
throttling only starts at 105 °C, and the fan has no idea how hot the SoC is.

**Hardware and spares.** The panel is a 40-pin 4.5" LCD, part numbers Z4451080 -V01/-V06 and Z4451080P
-V09, available on AliExpress (#97, #103). The panel flex latch is fragile; a folded piece of plastic
film works as a shim (#19, #23). One user swapped the fan and IR sensor connectors while cleaning and
killed IR power-on and USB (#41–#43); the Bluetooth remote still worked once booted.

**Firmware and flashing.** Two firmware posts: a full USB-burn image called "factory version" on Google
Drive (#7, #12), whose poster could never get the flash to start, and a SpectraOS build dated
2024-11-16 as split 7z attachments plus Allwinner USB driver, PhoenixUSBPro and a helper batch file
(#47). That build is older than our Feb factory build. The method is PhoenixUSBPro with the Allwinner
USB driver, holding the reset pinhole while connecting USB, then powering on; which button exactly was
never clearly confirmed. A vendor FactoryMenu APK was posted too (#44). We downloaded none of it: we
already had a newer, verified full image and our own backup, and a full burn may wipe the HDCP keys.

**A brick report.** #21 (February 2025) bricked a unit with firmware supplied by the seller: LED on,
buttons dead, nothing on USB, SoC getting warm. No fix was posted.

**Security.** Nothing. Nobody in the thread mentions the app store, the malware or the telemetry.
Our findings are new to that community.

## Known problems and fixes

| Problem | Community | Our finding |
|---|---|---|
| LCD burn spots | Turn the LED trimmer down ~20 turns (#18, #70, #92) | Agree. Software "Lamp" doesn't dim the LED. |
| Overheating | Extra fans, SoC heatsink | Agree. Throttle at 105 °C; our module lowers the first trip to 90 °C and caps the CPU while the screensaver runs. |
| Factory / panel menu | YouTube video (#3), FactoryMenu APK (#44), LazyMedia Deluxe can launch it (#146) | Remote keys 300/298/297 open it. `com.htc.hyk_test` is exported. Key 299 in the factory menu can factory-reset. |
| How to enable USB debugging (#128, unanswered) | | About → click "Device model" five times → ADB toggle |
| No HDMI source at boot (#36, #72) | | A hidden `persist.sys.default_source`. No auto-switch in stock; our Guard app adds one (untested with a live source). |
| Apps can't launch each other (#45) | | Possibly the vendor `persist.sys.implicit_policy` (guess, unchecked) |
| Launcher scrolls by itself, settings won't open (#102) | Reboot via the power menu, then press Home repeatedly to reset (#104) | **Careful.** Repeated HOME at power-on factory-wipes our unit. Reboot, then wait. |
| Projection settings stopped opening after a "June 2025 OTA" (#57) | | We never saw a June build. |
| Slow Wi-Fi with big files (#145) | USB Ethernet or Wi-Fi adapter | AIC8800 chip; Miracast GO excluded from some 5 GHz channels, power-save on. We measured 286 Mbit/s on a 40 MHz channel; the SDIO bus caps raw throughput around 200 Mbit/s. |
| USB HDD/SSD not detected (#13, #110) | Powered USB hub | |
| Picture size | Max useful image about 120" at about 170 cm (#35) | |
| Sound | Better with DRC changed (#13) | The kernel codec has no EQ/DRC; the vendor HAL has a 7-band EQ and lip-sync delay, now in Guard. |
| "No Internet" in Europe | FloForge: the captive-portal URL is a Chinese endpoint | Check `settings get global captive_portal_https_url` |
| Settings missing from the launcher | magcubic-root: `am start -n com.android.settings/.Settings` | Same on ours. |
| Play Protect and Google receivers disabled | magcubic-root: the vendor `appsdisable` tool does it; `settings put global start_disable 0` re-enables | `appsdisable` is byte-identical on ours. |

## XDA and other forums

**XDA "[BETA] Android TV and Root Tutorial for AllWinner H713 projectors"** (thread 4744020, June 2025
to November 2026). Highlights:

- An H713 build **projector.20250922** for the HY300 Pro+ exists, said to be the last H713 build. We
  diffed it against ours: different board, nothing worth cherry-picking.
- **Some later H713 board revisions have secure boot fused.** On those, unsigned boot0 is rejected and
  community recovery is impossible. Ours is not fused.
- An ADB-root trick: append `ro.adb.secure=0`, `ro.debuggable=1`, `ro.secure=0` and
  `service.adb.root=1` to `/oem/customer.prop`, which init loads at boot. Handy, and also an attack
  path: anything that can write `/oem` gets root ADB on the next boot. On stock firmware, `/oem` is
  world-writable. Our module mounts it read-only.
- `echo N > /sys/class/prj/bl_duty` dims the LED on an HY350 Max (H726) but reboots an HY310 (H713).
  On ours it reboots too; see [backup-and-recovery.md](backup-and-recovery.md#reading-sysclassprjbl_duty).
- FEL: pinhole under the HDMI port, or IR Vol+ after power-on. Unplug USB 5 V first. SoC ID 0x1860
  needs xfel or patched sunxi-tools. **On our unit, IR Vol+ at power-on factory-wipes instead.**
- PhoenixUSBPro reports errors better than PhoenixSuit. Use USB 2.0 cables.
- Security reports from one HY300 Pro+ owner: DNS-tunnelled traffic, odd Wi-Fi behaviour, LAN
  scanning, weak vendor admin panels, telemetry logs with MAC and serial. We have not reproduced any
  of it on our unit.
- A hardware claim: the Wi-Fi is Wi-Fi 5 1x1, not Wi-Fi 6 as advertised.

**XDA "List of rooted firmware for Magcubic HY300/HY400"** (MrMarcal, June–November 2026, MediaFire
folder). Ten models of rooted re-uploads. We identified every image by its own build properties; the
results are in the [firmware hunting](#firmware-hunting-is-there-anything-newer) table. The folder also
has a keystone Magisk module for H726 units by the same author (keystone stored in
`persist.htc.keystone.*`, reapplied at boot, larger manual limits, auto-keystone off on manual set).
We used it as a reference for our own persistent keystone, not installed.

**FloForge "HY350 Max CleanRom"** (August 2026), a write-up on an H726 unit. Not our chip, but full of
lessons that apply: the package cache and fingerprint trap after OTAs, the bootloader A/B partitions
(including the panel init data in the `bootloader` FAT), the A/B fallback by repeated power cuts, the
vendor update UI's zip quirks, the `V*.fex` checksum files in IMAGEWTY images, the Chinese captive
portal, and an idle traffic count of about 35 requests a minute on stock (store, casting, OTA and Baidu
hosts).

## Open-source projects

| Project | Device | What it does | What we took from it |
|---|---|---|---|
| [well0nez/allwinner-h713-linux](https://github.com/well0nez/allwinner-h713-linux) | HY310, HY300 Pro (H713) | Mainline Linux 6.18 with about 378 patches, an open boot chain (SPL, TF-A, U-Boot), Debian 13 + Kodi. Works: eMMC, USB, Wi-Fi, BT, IR, panel via the vendor display firmware, HDMI-in up to 4K30 with HDCP, audio, Panfrost GPU, video decode, thermal, fan, focus, keystone. No suspend. | The base of our own mainline port. The HY450 ≈ HY310 comparison. A read-only FEL probe U-Boot for full eMMC backups from RAM. Register-level knowledge (PQ registers, gamma curves, thermal sensor). The CPU voltage-table finding below. |
| [well0nez/magcubic-root](https://github.com/well0nez/magcubic-root) | HY310, L018 (H713) | README + `awimg.py` (IMAGEWTY extract/replace/repack with checksum fixes) | USB-stick full flash recipe, FEL steps, rooting reports, the `appsdisable` note, the silentsdk warning. |
| [florentineprinzessinzusachsen/badbox-h713-projector](https://github.com/florentineprinzessinzusachsen/badbox-h713-projector) | Wielo/Atongmu AT-M269 (H713, other OEM) | Documents a BADBOX 2.0-class chain: a dropper, a `plugin.jar` loader with encrypted modules, residential-proxy modules | IoC lists. A full sweep of our images: **none of their chain is present on ours**, but several OEM base components are byte-identical. Their loader uses DNS-over-HTTPS, so a hosts file alone can't stop that family. |
| [maximilian-sh/hy350max-badbox-removal](https://github.com/maximilian-sh/hy350max-badbox-removal) | HY350 Max (H726) | BADBOX removal for that model | Background for our residential-proxy section and the v3 research. Its firmware carries the chain; ours does not. |
| probonopd/china-android-tv-deshittify | HY310 (H713) | Debloat and hardening, the closest public project to ours | Several corrections (below), tvserver HIDL codes, USB audio overlay idea, recovery lessons, more IoCs and privacy settings. |
| YuujiLab/HY300-H713-Research | HY300 Pro+ board HY200_QZ713DF_A1 (1 GB, kernel 4.9) | UART, FEL, U-Boot RE, fastboot unlock, anti-rollback | Recovery background. Board details don't transfer. Their anti-rollback claim doesn't match our U-Boot. |
| raffaeledf9/ReHY320 | HY320 (H713 `tuna_p3`) | Full vendor-package audit and a way back to stock | Closest sibling project. |
| visorcraft HY450 Max toolkit, HY450-Control | HY450 Max | Root/debloat toolkit, a control app using the vendor TV API | Interface ideas for our Guard app. Its "no try counters" claim is wrong for our U-Boot. |
| zane-programs/hy300-malware-analysis | HY300 Pro+ | Analysis of `com.hotack.silentsdk` | Background on the proxy dropper. Not present on ours. |
| shift/sun50iw12p1-research, xboot/xfel, srgneisner/hy300-linux-porting, lolmam/HY300-H713-Research | H713 | FEL fixes for SoC 0x1860, FEL tool, Linux porting notes, eMMC-dump root | Tooling for the FEL route. |
| uictorius/imagewty-tool | Allwinner | IMAGEWTY tool | Suggested when imgRePacker fails on 0x403 headers. |
| Hen-Dricks/HY300-Ultimate | HY300 (Rockchip RK3326) | Documentation skeleton and reports | Nothing applies. Proof that "HY300" also means Rockchip. |

Other repositories we read during the v3 research: XxAMGxX/magcubic-h726-limpieza and
battleof3/magcubic-h726-cleanup (H726 cleanup), det-peralta/hy300-projector-settings,
tthumbra/hy300-keystone, shaaz1000/fastprojector, nedimdmir/projection, bendezr/magcubic-l018-firmware
and lineage-on-magcubic/device_magcubic_l018.

**The CPU voltage finding (cstenger, patch 0055 in the mainline project).** The vendor's CPU
operating-point parser reads a 2-byte speed cell, so the per-bin voltage keys in the device tree never
match, and the plain values are used instead, which are 0 µV for several frequencies. On an HY310,
1416 MHz corrupted memory under long GPU and display load. We measured ours: 1512 MHz runs at a defined
1.10 V, and 1392 MHz isn't offered at all. So we made our CPU cap optional instead of default. The
mainline project caps at 1296 MHz, which is below our stock speed; our HY450 mainline profile has to
restore and soak-test the stock operating points.

## Firmware hunting: is there anything newer?

We looked hard, because a newer H713 build would have been a better base. Every image was identified
by its own build properties and device tree, not by its file name.

| Source / label | Real build | Chip | Compared with our 20250731 |
|---|---|---|---|
| androidpctv "HY450 Allwinner H726" | Projector.20250731.195040 | H713 | **Our build** (Magisk-rooted boot) |
| XDA MediaFire "HY450 H726" | Projector.20250731.195040 | H713 | Same as above |
| XDA MediaFire HY310 | Projector.20250724.102119 | H713 | 1 week older |
| XDA MediaFire HY300 Pro "H713" | projector.20250506 | H713 | Older |
| androidpctv HY300 Pro "H713" | projector.20250506.140915 | H713 | Older |
| XDA MediaFire HY320 "H713" | UI_Veng.projector.20241119 | H713 | Older |
| XDA MediaFire HY350 "H713" | UI_Veng.projector.20241025 | H713 | Older |
| XDA, HY300 Pro+ (Mega) | projector.20250922.093247 | H713 | Newer, but a **different board** |
| Official site, HY350 Max | Projector_20260113.184230, SPL 2024-06-05 | H726 | Other chip |
| androidpctv HY350 MAX "H713" | Same Jan-2026 H726 build | H726 | Mislabelled |
| XDA MediaFire HY450 Max | Projector_20260425.213643 | H726 | Other chip |
| XDA MediaFire L018 "H726" | projector.20251202 | H726 | Other chip |
| 4PDA SpectraOS IMG | 2024-11-16 build | H713 (board unverified) | Older |

Conclusion: **no H713 / Android 11 build newer than Projector.20250731 exists for the HY450 in any
source we found.** The vendor's 2025–2026 work is on H726 / Android 14. The official support site only
lists H726 models, and their USB update method ("hold Power until the LED goes red, then blue", with an
`update/` folder on a FAT32 stick) is the U-Boot USB-stick path.

For the curious, we also diffed the Jan-2026 H726 build against ours. The vendor did clean up a little
on the new platform: the adware SDK, the telemetry service, one updater, the setuid `wifi` su and the
`hotel_server` trigger are gone, and the store and casting updaters moved to HTTPS. Still present:
`qw`, `systemmixservice`, `dbgserver`, `replace_file`, a world-writable `mmcblk0`, the casting app's
LAN control, and SELinux permissive. New: a root boot script that evaluates lines from a file on
`/sdcard`. One step forward, one sideways.

## How our findings compare

**Where the community and we agree:**

- The LED trimmer is the fix for burn spots; software dimming doesn't help.
- Cooling is the board's weak point, and a better fan helps.
- The USB-stick full flash path exists (we confirmed it in U-Boot's code and device tree).
- The A/B fallback works by repeated failed boots (FloForge in practice, us in the U-Boot code).
- `bl_duty` reboots H713 units.
- The bootloader doesn't check the boot image hash (Magisk-patched boots work everywhere).

**Where we disagree, or the details differ on our unit:**

| Claim | Source | On our HY450 |
|---|---|---|
| Press Vol+ on the remote at power-on for FEL | XDA, YuujiLab | **Factory reset and wipe of /data.** No IR-to-FEL path in our U-Boot. |
| Spam Home to reset a broken launcher | 4PDA #104 | Same trap: 3× HOME within 3 s at power-on wipes /data. |
| U-Boot has no A/B try counters | visorcraft | It does: tries are decremented and slots marked unbootable. |
| USB-burn anti-rollback requires a strictly newer image | YuujiLab | Equality only: older images pass. |
| `/system/bin/wifi` gives root only from the UART shell | YuujiLab | We got uid 0 over ADB. |
| HY450 Max is the same Android 11 platform | 4PDA #105, #113 | The Max image we examined is H726 / Android 14. |
| Hide `com.htc.hyk_test` | Our own first plan | probonopd: hiding breaks Bluetooth remote reconnection; disable it instead. We followed them. |
| Keystone doesn't survive a reboot | Our own early guess | probonopd was right: SurfaceFlinger persists the corner values itself. We verified it. |
| `qw` owns TCP 65528 | Our early notes | probonopd: it's `dbgserver` (unauthenticated register, I2C, SPI and file access). `qw`'s root socket is a world-writable Unix socket. |
| Sleep is a normal standby | Common assumption | It's the vendor's deep standby: the unit drops off the network within seconds and sometimes cold-boots. Our power menu offers shutdown, restart and "Lamp off" instead. |

**What we add that we haven't seen elsewhere:**

- The whole security picture for the HY450: three root backdoors, world-writable eMMC and physical
  memory devices, the world-writable `/oem` that init trusts, unauthenticated LAN remote control in the
  casting app, the app store's silent install channel, the test-key signing, the IR factory-wipe at
  power-on. Details in [`../docs/security.md`](../docs/security.md).
- A verified, byte-exact backup method without root, and proof that the July "H726" image is ours.
- Own OTAs signed with our own key, installed without a cable ([custom-ota.md](custom-ota.md)).
- Kernel modules built for the unpublished stock kernel, a hot-fix module for the `bl_duty` crash and
  the video decoder's mmap hole, and a newer Mali GPU driver with security fixes running under the stock
  GPU userspace.
- The H726 cleanup comparison and the firmware hunt above.

## Raw notes and sources

- Wiki: [`../docs/community-4pda.md`](../docs/community-4pda.md) (the full digest with post numbers),
  [`../docs/v3-plan.md`](../docs/v3-plan.md) (sources list), [`../docs/vendor-firmware.md`](../docs/vendor-firmware.md),
  [`../docs/root.md`](../docs/root.md) (rooting reports from comparable units),
  [`../docs/hardware.md`](../docs/hardware.md) (trimmer position, fan research), [`../docs/log.md`](../docs/log.md)
- Our comparison work: [`../re/newfw/REPORT.md`](../re/newfw/REPORT.md) (H726 builds),
  [`../re/h713sep/`](../re/h713sep/) (HY300 Pro+ 20250922), [`../re/febjuly/`](../re/febjuly/),
  [`../re/malware/REPORT.md`](../re/malware/REPORT.md), [`../re/bootloader/REPORT.md`](../re/bootloader/REPORT.md)
  (IR wipe, anti-rollback, USB stick)
- 4PDA topic 1102310, "Magcubic HY450 [Android]", read 2026-12-01
- XDA threads 4744020 (H713 Android TV and root) and the MrMarcal rooted-firmware list
- FloForge, "HY350 Max CleanRom", 2026-08-31
- The repositories in the table above, at the commits noted in the wiki digest
