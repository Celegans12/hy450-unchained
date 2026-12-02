# Custom firmware: discussion and plan

Status: **decided 2026-11-30: hardened Android** (keep Android and the projector features). **Superseded 2026-12-02:** the long-term track is now our own Android 17 on mainline Linux 6.18 (see own-os.md); the hardened stock Android here stays the daily system until that boots.

## Hardened Android roadmap
1. **No-flash fixes (now, no cable):** a system-signed helper app (public platform test key) plus a WebView fix (see below). Disable the 2nd updater `android.rockchip.update.service`. Block hosts.
2. **Cable arrives:** prove fastboot/FEL recovery. Decide on the vendor OTA (it carries the keystone improvements).
3. **"Clean stock" firmware** (from the 20250523 rebuild):
   - malware and updaters removed, `wifi` su and `qw` removed, `mmcblk0` → 0600, `/dev/video0` tightened
   - op-92 "all files" default reverted, factory-reset key 321 unmapped
   - our own OTA key in otacerts; Magisk optional
4. **Patch layer by layer:**
   - updatable apps (WebView, Play components)
   - rebuild unmodified AOSP native libs (media, Bluetooth, ssl) from the latest Android 11 security source
   - smali-patch only critical framework CVEs
   - kernel hot-patch modules for critical kernel CVEs

## WebView finding [C] (2026-11-30)
- The system WebView is **AOSP `com.android.webview` 83.0.4103.120**, a Chromium version from **mid-2020**.
- `config_webview_packages.xml`, unchanged in the OTA, allows **only `com.android.webview`**. Google's updatable WebView (`com.google.android.webview`) is not allowed, so the Play Store can never update it.
- Every app that shows web content (login pages, in-app browsers, ads) uses a 2020 browser engine.
- Fix options:
  - (a) Add `com.google.android.webview` as a provider through a framework resource overlay, then install Google WebView from Play. The overlay can be signed with the public platform key. Whether a /data-installed overlay is accepted for this resource without flashing still needs testing [I].
  - (b) Bake the same change into the clean-stock firmware (`/product/overlay`). This works for certain.

## Why it's possible here [C]
- The device accepts any OTA signed with the **public AOSP testkey**, and system apps signed with the **public platform test key**.
- AVB is not enforced. Separately from the OTA path, we can write partitions with fastboot/FEL once we have the cable.
- We have byte-exact stock images plus a verified rebuild of the 20250523 firmware, and working tools to unpack and repack ext4/super/payloads.
- A/B updates write to the inactive slot. Caveat: visorcraft said there are no automatic fallback try-counters; **U-Boot code shows they exist** (see further down), but a build that boots and is marked successful while broken still needs recovery by cable.

## Ways in, from least to most work
| # | Approach | What it fixes | Effort | Risk |
|---|---|---|---|---|
| A | **System-signed helper app** (no flashing) | Disable/hide malware, block hosts, change settings, revoke op 92 | Low | Very low |
| B | **"Clean stock" firmware** (stock or 20250523, modified) | Remove malware APKs; remove `wifi` su / `qw`; `mmcblk0` → 0600; drop both updaters; optional hosts blocklist; **our own OTA key** so nobody else can push updates; optional Magisk; keep all keystone features | Medium | Medium (needs cable) |
| C | **Targeted security patching** on top of B | Replace or patch the most exposed components | High, varies by component | Medium |
| D | **GSI** (newer generic Android on the vendor's Android 11 base) | Modern Android userspace with real security patches | High, experimental | High: keystone/projector framework hooks lost unless ported |
| E | **Mainline Linux** (well0nez/allwinner-h713-linux) | Replaces Android entirely (Kodi etc.) | High | HY450 not on their verified list |

## Security fixes: what's realistic
- **Android 11 is end-of-life.** Google's AOSP Android 11 security backports stopped in early 2024 [I, to verify]. The best *official* Android 11 level is about the 2024 bulletins. Anything newer would have to be backported by hand.
- The device has 3 layers, and each one is patchable to a different degree:
  1. **Updatable apps.** Patchable easily today. WebView, Chrome, Play Services and the Play Store update through Play, *if* the WebView provider config allows Google's WebView. Big gain, low effort.
  2. **AOSP framework and native libraries** (media codecs/`libstagefright`, Bluetooth stack, `libssl`, etc.). This is where most remote-exploitable Android CVEs live.
     - Native libs the vendor **didn't modify** could be rebuilt from the patched AOSP 11 branch and dropped in, if the ABI matches.
     - `framework.jar` and `services.jar` **are** heavily vendor-modified (keystone, PhoneWindowManager), so we can't swap them wholesale. Individual CVE fixes would have to be patched in at the smali level. That's tedious; do it only for high-severity issues.
  3. **Kernel 5.4.99 and vendor blobs.** Hardest. The vendor has published no kernel source. Without it we can't rebuild the kernel; at most a few hot-patches via modules. Kernel 5.4 upstream LTS fixes exist, but applying them needs the source.
- **Practical takeaway:** we can meaningfully cut the attack surface (B, plus app-layer updates, plus a few rebuilt native libs). We can't make it "a fully patched modern Android" without approach D, which costs the projector-specific features.

## Proposed path
1. **A now**, no cable needed: a tiny system-signed helper app. Also a good first test that the test-key route works.
2. **Cable arrives:** prove fastboot/FEL recovery.
3. **B:** build "clean stock" from the 20250523 rebuild (keeps the keystone improvements), sign it with *our* key, swap in our OTA cert, flash and test.
4. **C, step by step:** WebView/Play-updatable components first, then an audit of which native libs are unmodified AOSP and can be rebuilt with patches.
5. Explore D or E only if you want a newer Android more than the projector features.

## Open questions
- Does the stock WebView provider allow Google's updatable WebView? (check `config_webview_packages`)
- Which `/system/lib` native libs are byte-identical in function to AOSP android11 builds? We need the AOSP 11 build ID the vendor used: `RP1A.201005.006`, about the Oct 2020 base.
- Would update_engine on the device accept a **full** OTA we build with `brillo_update_payload` / `delta_generator`? (We still need to build delta_generator.)

## Cable-free OTA: A/B fallback exists [C/I] (2026-11-30)
- **U-Boot** (current and new) contains upstream Android A/B selection: "Attempting slot %c, tries remaining %d", "unbootable slot", and the `BCAB` bootloader_control struct read from `misc`. [C]
- **The `misc` backup** at offset 2052 holds a valid `BCAB` with CRC OK [C]:
  - slot a: priority 15, tries 1, **successful 1**
  - slot b: priority 15, tries **7**, successful 0 (b is empty today)
- **So:** after an OTA switches to a new slot, a boot that never reaches "boot successful" should be retried up to 7 times, then marked unbootable, and **the bootloader falls back to the untouched old slot**. [C from U-Boot code 2026-12-01: android_ab_select decrements tries and marks slot unbootable at 0; visorcraft's "no try counters" is wrong for our U-Boot. Fallback itself not yet exercised on device]
- **Limits:**
  - A system that hangs without rebooting needs a manual power-cycle per try.
  - A build that boots but breaks Wi-Fi/ADB has been marked successful, so there is no automatic fallback.
  - **boot0/U-Boot are not A/B.** The vendor OTA's `custom` bundle rewrites them. There are 2 boot-package copies on the eMMC, at 0xC00000 and 0x1004000, as Allwinner's own backup.
- The env has `ab_partition_list = bootloader,env,boot,vendor_boot,dtbo,vbmeta,vbmeta_system,vbmeta_vendor,Reserve0` and `slot_suffix=_a`.
- **Rule for our own OTAs:** touch **only A/B partitions** (boot, vendor_boot, dtbo, vbmeta*, system/vendor/product). **Never the bootloader** (no `custom`). Keep ADB over Wi-Fi + Guard in the build, and verify the payload on the PC first.

## Build approach decided 2026-11-30 (after recon) [C]
- **Payload key:** update_engine verifies payloads against `/system/etc/security/otacerts.zip`, which holds the AOSP **testkey** only. There's no update-payload-key.pub.pem. We can sign payloads.
- **Virtual A/B:** `ro.virtual_ab.enabled=true`, `dynamic_partitions` (+retrofit flag). Vendor payloads use group `sb` (2139095040 bytes: system, vendor, product), `snapshot_enabled`. **No postinstall steps.**
- **AVB:**
  - vbmeta, vbmeta_system and vbmeta_vendor are signed with the **vendor's private RSA2048 key** (pubkey sha1 `4728165b…`), not an AOSP test key.
  - `ro.boot.vbmeta.device_state=locked`; the bootloader passes `vbmeta.digest`.
  - So **don't modify system/vendor/product** (that would force re-signing the vbmeta chain, which risks rejection).
- **No `update_engine_client`** binary on the device, but the `android.os.UpdateEngineService` binder service exists. The plan is to trigger it from Guard (system uid) via `android.os.UpdateEngine.applyPayload`.
- **Design:** our OTAs ship the vendor-signed system/vendor/product/vbmeta*/dtbo/vendor_boot images **unchanged**. All changes go in **boot** (Magisk-style systemless: patched ramdisk + module that bind-mounts replacements). The HY300 Magisk reports show the bootloader doesn't check the boot hash. If it does on our unit, A/B fallback brings back slot a.
- **Stages:**
  - **OTA v0** = exact copy of the current stock (tests the generator + slot switch).
  - **OTA v1** = v0 + Magisk boot + hardening module (stub `wifi` su, stop `qw`, our own otacerts key, static WebView overlay, hosts blocklist).
  - **OTA v2** = move to vendor 20250523 (keystone), still without the bootloader bundle. Kernel 00046 with the old U-Boot DT is a compatibility question.

## OTA v0 status (2026-11-30) [C]
- `mods/firmware/gen_payload.py` makes a full payload (REPLACE/REPLACE_XZ only, 2 MiB ops) signed with the AOSP testkey. Payload hash = header+manifest+blobs (**excludes** the metadata-signature block). Dynamic group `sb`, `snapshot_enabled`.
- Build: `mods/firmware/build-v0.sh`. Output in WSL `~/ota-work/ota-v0/` (`update.zip`, 674 MB; payload at offset 247).
- Contents: an exact copy of current slot a: boot, vendor_boot, dtbo, vbmeta(+system/vendor), **env, Reserve0, bootloader**, system, vendor, product. **No `custom`**, so no boot0/U-Boot burning.
- **Validation** (`mods/firmware/validate-v0.sh`):
  - AOSP `paycheck.py` (android13 scripts) **passes** with the testkey and **fails** with a wrong key.
  - A PC-side apply reproduces all 12 partitions **byte-identical** to the backup.
  - Two generator bugs were caught by paycheck and fixed: ZERO ops aren't allowed in full payloads, and the payload-hash range was wrong.
- **Installer:** Guard 1.1 `OtaReceiver`/`OtaService`:
  - `am broadcast -n org.hy450.guard/.OtaReceiver -a org.hy450.guard.APPLY_OTA --es zip /data/local/tmp/update.zip`
  - The sender needs the DUMP permission (adb shell).
  - A dry run bound to update_engine OK (status 0).
- **Not installed.** Open risk: how U-Boot handles slot b (env_b/Reserve0_b now filled by the payload). Untested.

## OTA v1: vendor July 2025 stock to slot B (built 2026-11-30, NOT installed) [C]
- Build: `mods/firmware/build-v1.sh`. Output in WSL `~/ota-work/ota-v1/update.zip` (687 MB).
- **boot:** the original July boot, reconstructed from androidpctv's Magisk image with `mods/firmware/unmagisk_boot.py` + `footer2.py`.
  - The salted AVB digest **equals the vendor-signed vbmeta descriptor** (`d0f75066…`).
  - Reproducing it needed: the mkbootfs cpio conventions (trailer ino = next and mode 0755, pad to 256), `lz4 -l -12`, and the original 704-byte footer vbmeta re-placed at 35717120.
  - Magisk records the original boot SHA1 in `.backup/.magisk`.
- **vendor_boot, dtbo, vbmeta ×3, system/vendor/product:** vendor-signed July images, verity verified.
- **bootloader:** July boot-resource (newer `mips/database.TSE`, logo).
- **env, Reserve0:** **our current copies**. They carry user state: `prj_mode`, colour temperature, mirror mode, CEC. Otherwise identical to the factory template.
- **Not touched:** boot0/U-Boot. This means the July kernel 00047 runs under our older U-Boot 00020; the vendor pairs it with 00024. That's a compatibility risk; A/B fallback covers a failed boot.
- **Validation:** paycheck passes; PC apply byte-identical for all 12 partitions.
- **Virtual A/B note:** after slot b boots and is marked successful, snapshots **merge** and slot a's dynamic partitions are reclaimed. The automatic fallback only covers the first boots. The later way back is **OTA v0**, rebuilt with a current timestamp so update_engine accepts it.

## Install attempts (2026-11-30) [C]
- **v1 (no custom):**
  - update_engine wrote and **verified all 12 partitions on-device** (VAB snapshots OK, postinstall OK).
  - Then Allwinner's **CustomInstallRunnerAction** failed: "/data/ota_package/custom.zip: No such file". The whole update was **rejected safely**: still on slot a, snapshots unmapped.
  - **Lesson: every OTA must contain a `custom` partition.** It's written by update_engine to `/data/ota_package/custom.zip` and processed by `device/softwinner/common/recovery/UpdateCustom.cpp` / `BurnCustomPartition.cpp`, per entry:
    - boot0_*.fex, u-boot.fex, toc*.fex → burnboot (eMMC boot area)
    - env.fex, Reserve0.fex, boot-resource.fex → partitions
  - Our approach: a custom.zip with **only env.fex (our env_a)**, so no bootloader burn.
- **v1b (custom.zip padded with zeros after EOCD):** update_engine wrote it fine, but the action said "Invalid file". libziparchive rejects bytes after the EOCD. Rejected safely again.
- **Fix:** pad to 4 KiB **inside the zip comment**, as the vendor's custom.zip does (comment of 4017 zeros). `mods/firmware/make-custom-zip.py` asserts the EOCD ends at EOF. v1b and v0 rebuilt with it.
- **Each attempt costs ~4 min** and leaves the device on slot a when it fails.
- **v1b (fixed zip, env.fex only):** the zip opened, but the action logged `filepath_uboot: u-boot.fex`, `filepath_boot0: boot0_sdcard.fex`, "Path: failed", "update uboot failed!". So **the custom step REQUIRES u-boot.fex + boot0_sdcard.fex and burns them on every OTA.** Rejected safely; still on slot a.
- **Current bootloader extracted exactly** from the backup (`mods/firmware/extract-current-bootloader.py`, saved in WSL `~/ota-work/current-bootloader/`):
  - boot0 at 0x2000 and 0x20000: identical, eGON.BT0, 32768 B, sum 0xda7fecf2.
  - U-Boot sunxi-package at 0xC00000 and 0x1004000: identical, 1245184 B, `U-Boot 2018.05-00020` (Feb 27 2025).
  - Same formats and sizes as the vendor's custom.zip files.
- **No eMMC hardware boot partitions** (mmcblk0boot0/1 don't exist). The device boots from the user-area copies above.
- **Decision needed:** re-burn the identical current bootloader (content unchanged), or the vendor's July bootloader (00024, matches the July kernel, what the vendor's own OTA does).
- **User decision 2026-11-30: use the vendor July bootloader** (option B). `mods/firmware/make-custom-zip-july.py` mirrors the vendor custom.zip layout and order:
  - env.fex = our env_a, first 128 KiB (nothing past that)
  - boot0_nand.fex and boot0_sdcard.fex (July, eGON.BT0, 32 KiB)
  - u-boot.fex = July factory `boot_package.fex` (sunxi-package 1245184 B, `U-Boot 2018.05-00024`, Jul 31 2025)
  - toc1.fex, toc0.fex (8-byte markers)
  - Reserve0.fex = ours
  - Sizes and formats are identical to the vendor May custom.zip. Build: `build-v1c.sh` → `~/ota-work/ota-v1c`.
  - **This burns the bootloader, which is not A/B.** A failure here needs the cable/FEL to recover.

## ✅ OTA v1c INSTALLED 2026-11-30 16:40–16:47 (cable-free) [C]
- Applied via Guard → update_engine. Result `errorCode=0`.
- The custom step:
  - wrote `Reserve0_b` and `env_b` ("burnPartition succeed!")
  - burned the July boot0/U-Boot (not logged to logcat; confirmed after reboot via kernel cmdline `uboot_message=2018.05-00024-gc128a2c-dirty(07/31/2025-19:46:51)`)
- Rebooted: `ro.boot.slot_suffix=_b`, `Projector.20250731.195040`, kernel `5.4.99-00047`. boot_completed after 89 s. Launcher: MagcubicOS.
- **Snapshot merge completed** (54 s, 1.1 GB COW). The update is permanent; the slot a dynamic partitions are reclaimed.
- **Persisted across the switch** (they live in /data): Guard (re-tightened mmcblk0 at boot), the disabled packages, WebView 158.
- **Rollback path:** OTA v0 (Feb system) is being rebuilt with `custom-july.zip`, so it keeps the July bootloader and our env/Reserve0.

## OTA v2: July + Magisk (building 2026-11-30)
- boot = the July stock boot patched **on-device** with official **Magisk v31.1**. APK from GitHub topjohnwu/Magisk, sha256 `89cefac0…`, signer CN=John Wu, cert sha256 `b4cb83b4…`. Ran Magisk's `boot_patch.sh` with KEEPVERITY=true and KEEPFORCEENCRYPT=true; it detected pre-init partition `metadata`. Kernel unchanged; only Magisk's ramdisk entries were added. File: WSL `~/ota-work/apctv/boot_july_magisk31.img` (sha256 `c85fd612…`).
- Everything else is identical to v1c (July system, July bootloader re-burn, our env/Reserve0). Signed with the AOSP testkey. It goes to **slot a** (the A/B ping-pong).
- **Install plan:**
  1. Apply v2 via Guard and reboot to slot a.
  2. `adb install Magisk-v31.1.apk`.
  3. Install the module: in the Magisk app use Modules → Install from storage, or `su -c magisk --install-module <zip>`. The first `su` shows a Magisk prompt on screen; approve it with the remote.
  4. Reboot and verify (`logcat -s HY450Hardening`, `ls -l /system/bin/wifi`, `getprop init.svc.qw`, `unzip -l /system/etc/security/otacerts.zip`).
  5. Re-sign v0 with our key.

## ✅ OTA v2 INSTALLED 2026-11-30 ~17:00 (slot a) + hardening module active [C]
- v2 applied OK (custom step wrote env_a/Reserve0_a and re-burned the July bootloader). Rebooted to **slot a**, booted in 52 s, `magiskd` running.
- **Magisk setup:**
  - The app showed "Requires additional setup". The user pressed OK and it rebooted; `su` then appeared at `/vendor/xbin/su`.
  - **ADB `su` is refused instantly** (`su: request rejected (2000)`, no prompt). This TV build of Magisk shows no ADB / auto-response options.
  - Workaround: install modules through the **Magisk app** (Modules → + → picker → Downloads → zip). The app has root without prompting.
  - **Correction:** `adb shell input tap` does NOT select files in the DocumentsUI picker on this TV build. For v1.0 the **user** picked the file with the remote. For v1.1, `input keyevent KEYCODE_DPAD_DOWN` ×3 + `KEYCODE_DPAD_CENTER` selected it, and DPAD_RIGHT + CENTER confirmed OK. Taps do work for navigation: menu, Downloads root, view toggle.
- **Hardening module v1.0 verified after reboot:**
  - `/system/bin/wifi` is a 0755 stub ("disabled by HY450 hardening")
  - `qw` stopped
  - mmcblk0 660
  - otacerts = `hy450-ota.x509.pem` only
  - hosts blocklist active (store-api.aodintech.com → localhost)
  - the 5 product apps are hidden
  - `logcat -s HY450Hardening` shows the line.
- **StoreOS survived:** it had self-installed an update in /data/app (v2610101043). Removed it with `pm uninstall com.htc.storeos`, so the package is fully gone.
- **The dropper's download** `/sdcard/Download/10731d58-…des.apk` (13:32 day 1) = **StoreOS self-update v2610101043** (versionCode 46). It's signed with the public platform key; perms include REQUEST_INSTALL/DELETE_PACKAGES and WRITE_SECURE_SETTINGS; endpoints `ota-api/store-api/faq.aodintech.com`. Quarantined at `quarantine/dropper-download-1332.apk.bin` (sha256 `c80febff…`) and deleted from the device.
- **Module v1.1 built (not yet installed):** adds ota-api, pb-api, faq and www.aodintech.com to hosts (hosts entries don't cover subdomains).
- **v0 rollback** is being re-signed with **our key** (the device now accepts only our key). From now on, every OTA build must use `--key mods/keys/hy450-ota.pk8`.
