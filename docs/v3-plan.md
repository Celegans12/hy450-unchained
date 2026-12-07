# v3 plan (proposal, 2026-12-01)

Research: GitHub, forums (XDA/4PDA via snippets only; Reddit unreadable) and on-device checks (`device-audit/perf-baseline-july.txt`, `v3-checks.txt`, `thermal-probe.txt`, `fan-probe.txt`).
**Most of v3 needs no OTA**: module v2 + Guard update + settings. An OTA is only needed if boot/kernel changes.

## On-device facts that drive the plan [C]
- **No port-1234 root console** on our July build, and no `hotacksu`.
- **Listening on all interfaces:**
  - casting stack, uid 10048 (mphotool airplay/dlna shared uid): 7000, 7002, 7102, 9528, 55556, 35233
  - system uid: 7889, 7890, 8890, 10008, 10012, 10013, 62110 (likely toofifi/AirPlay)
  - 14035 (uid 1041)
  - adb 5555
- **Still enabled:**
  - vendor updaters/tools: **com.softwinner.update** (3rd updater), **com.htc.hyk_test** (factory test, exported screens, factory-reset broadcast)
  - casting suite: com.android.toofifi, com.toofifi.lineserver, mphotool airplay/dlna/usbcastserver, com.htc.samescreen
  - **com.google.android.katniss** (voice, ~50 MB), **com.htc.screensaver** (vendor screensaver), com.softwinner.TvdVideo, com.android.nfx (Netflix D-pad helper)
  - Not present: com.android.ytb, com.huawei.connection (seen in PSS earlier, now gone).
- **RAM:** 2 GB, `ro.config.low_ram=true`, zram 1.5 GB lzo-rle. Casting suite ≈90 MB PSS, katniss ≈50 MB, launcher ≈74 MB.
- **CPU** idles at 1.2 GHz on all cores, 68–69 °C; throttling actually starts at 105 °C (80 °C trip unbound). The fan has no software control (see hardware.md).
- **Accessibility services** are currently empty. The OEM "accessibility killer" focus hook reported on H726/HY450 Max is still to be tested on ours.

## Candidate items
### A. Security leftovers
1. Hide `com.softwinner.update` and `com.htc.hyk_test` (module `.replace`).
2. **Casting decision:** hide the whole vendor casting suite (closes most open ports, saves ~90 MB, removes the mphotool self-updater), optionally replacing it with an **open-source AirPlay receiver** (jqssun/android-airplay-server or CastBay on F-Droid, UxPlay-based, GPL).
3. Keylayout overlay to **unmap the one-press factory-reset key (321)** and the PRJ_TEST keys.
4. A Guard toggle "network ADB off" for when we're not modding (port 5555).
### B. Performance (measure before/after: free RAM, launcher jank via `dumpsys gfxinfo`, temps)
5. Disable katniss (if voice search isn't used) and the vendor screensaver (use the Android default).
6. Animation scales 0.5×, `read_ahead_kb` 512, zram lz4 if the kernel offers it.
7. **CPU governor check:** all cores sit at 1.2 GHz at idle. If the governor pins high, switching to schedutil could cut idle heat (experiment).
8. Consider `ro.config.low_ram=false`: Android Go mode disables some features (risky; test only).
### C. Functionality
9. **Projection control panel in Guard:**
   - manual 4-corner keystone with the remote, save/restore profiles, backup before experiments
   - ceiling/rear modes, focus calibration shortcut
   - Based on documented interfaces: `persist.display.keystone_*`, SurfaceFlinger transact 1050 (IDisplayConfig has no keystone on our build), `com.softwinner.tv` API (visorcraft HY450-Control).
10. **Remote remap** via keylayout overlay: e.g. the cast buttons → HDMI input / Settings. Find codes with `getevent -lt`.
11. Optional launcher: **Projectivy**. Keep MagcubicOS installed (keystone UI lives there). Test for the accessibility-killing hook first.
12. **Streaming:** Widevine is **L3** on all tested units (Netflix/Prime ≈480–540p). There's no software fix; use a certified HDMI stick for premium streaming. SmartTube/TizenTube for YouTube.
13. Check that **audio survives suspend/resume** (an audio HAL crash is reported on similar units).
### D. Thermal (software)
14. Investigate pwm-fan (why no hwmon). If controllable: temperature → fan curve wired as a thermal cooling device. Otherwise hardware (hardware.md).

## Avoid
- Android 14 "HY450 Max"/H726 tools and firmware: different board.
- Third-party custom ROMs (androidpctv/Marcal, bendezr).
- Tools that rely on loopback adb or SELinux permissive: port their logic into our platform-signed Guard instead.
- Disabling `com.hysd.vafocus` or the launcher without a replacement keystone UI.
- Any env/bootloader edits outside the vendor's custom step.

## Sources (2026)
- well0nez/magcubic-root
- maximilian-sh/hy350max-badbox-removal
- XxAMGxX/magcubic-h726-limpieza
- visorcraft/root-debloat-hy450-max-h713-toolkit, visorcraft/HY450-Control
- det-peralta/hy300-projector-settings
- tthumbra/hy300-keystone
- battleof3/magcubic-h726-cleanup
- shaaz1000/fastprojector
- nedimdmir/projection
- bendezr/magcubic-l018-firmware
- jqssun/android-airplay-server, f-droid CastBay
- YuujiLab/HY300-H713-Research
- lineage-on-magcubic/device_magcubic_l018
- laurentwillen HY450C review
- 4PDA topic 1102310 (snippets)

## Firmware v3: hard steps (started 2026-12-01)
Order, each step gated on the one before:
1. **Kernel build kit** (offline). Goal: our own `.ko` files that load on the stock 5.4.99 kernel without a new kernel.
   - [C] The July vmlinux (`~/ota-work/apctv/vmx/vmlinux`, `#539 Jul 31 2025`) is unstripped with DWARF, and has CONFIG_IKHEADERS built in. `mods/kernel/01_kheaders.sh` extracts the exact build headers (incl. `include/generated/autoconf.h`, `utsrelease.h` = `5.4.99-00047-g6e7b40416978-dirty`, Allwinner config headers) to `~/kbuild/stock/kheaders`, and all 10,290 export CRCs to `~/kbuild/stock/crcs.txt`.
   - **Kit built and checked [C] (2026-12-01).** `mods/kernel/`: `env.sh`, `05_kit.sh` (assembles `~/kbuild/kdir`), `08_check.sh <module dir>` (builds and compares).
     - Vanilla linux-5.4.99 kbuild scripts + the stock headers overlaid + `.config` = `july.config` + `Module.symvers` regenerated from the stock CRCs. Kconfig is bypassed (pre-made `auto.conf`), so the vendor's autoconf.h is never rewritten.
     - Compiler: Arm GNU Toolchain 10.3-2021.07 (arm-none-linux-gnueabihf). The vendor's Linaro GCC 5.3-2016.05 is no longer downloadable (releases.linaro.org now redirects). The calling convention is the same, so module ABI does not depend on it.
     - The vendor's per-task stack-canary gcc plugin is rebuilt and used. Out-of-tree builds skip `stack_protector_prepare`, so `08_check.sh` passes `tso=1 offset=24` (stock asm-offsets) itself.
     - Host tools without sudo: flex, bison, m4, libgmp/mpc/mpfr/elf/ssl headers unpacked from `apt-get download` into `~/kbuild/tools/root`.
     - **Smoke test `mods/kernel/hello`:** vermagic identical to stock `mali_kbase.ko`, `struct module` size identical (0x280), 4/4 import CRCs match, no `__stack_chk_guard` refs. Not yet loaded on the device (projector offline).
   - **Hooking available in the stock kernel [C, july.config + exports]:** `CONFIG_DYNAMIC_FTRACE_WITH_REGS=y`, with `register_ftrace_function`/`ftrace_set_filter_ip` exported, so a module can redirect a buggy function to a fixed copy (ftrace live patch). No kprobes, no `kallsyms_lookup_name` export. ARM32 has no KASLR, so vmlinux addresses come from our unstripped vmlinux; vendor-module functions via `find_module` + the module's own kallsyms. Simpler fixes can just remove or re-mode the sysfs attribute (`sysfs_remove_file_ns`, `kernfs_find_and_get_ns` are exported).
2. **Hot-fix module `hy450fix.ko` v0.1 — written and built, not yet loaded [C offline] (2026-12-01).** Source `mods/kernel/hy450fix/hy450fix.c`, binaries in `mods/kernel/out/`, device steps in `mods/kernel/device-test.sh` (`hello`, `fix`, `status`).
   - **Why not ftrace redirection:** on this ARM32 kernel the `__gnu_mcount_nc` call sits *after* the function's own `push {…, lr}` (e.g. `fan_id_write`, `speedlevel_write`), so redirecting via `regs->ARM_pc` would leave that frame on the stack. Instead the module swaps function pointers the kernel already calls through, only in writable memory.
   - **prj fixes (always on):** `bl_duty` read/write → -ENODEV unless a backlight exists and the index is valid (the stock DT has none, so the reboot-on-read bug is gone); `blid`/`fanid` writes range-checked; `speedlevel` write checks the fan index; unparsable input refused (`fan2power=0` is allowed again since 2026-12-02: it is the vendor screen-off path) (vendor code used an uninitialised stack value).
   - **Device guard (audit by default):** hidtvreg, cpu_comm, demux, mcu_comm, bufmem, sunxi_memremap are patched in place (their tables are in writable memory). cedar_dev and cedar_go tables are read-only, so the char device is pointed at a guarded copy (covers new opens). Every distinct mmap/ioctl (device, cmd or pgoff+length, uid, process) is listed in `/proc/hy450fix` (0600). Limits: `echo "limit cedar 0x… [lo hi]" > /proc/hy450fix`, then `echo "enforce 1"`.
   - **Load safety:** refuses unless `uname -r`/version is exactly `5.4.99-00047-g6e7b40416978-dirty` `#539 … Jul 31 19:47:29 CST 2025`, and checks every prj attribute name and function address and the memremap ioctl pointer before touching anything. No unload (reboot reverts).
   - **Verified offline:** 37/37 import CRCs match, vermagic and `struct module` size match stock, the stack canary code matches the vendor pattern, memremap table base 0xc1465eb0 matches the vmlinux layout.
   - **Independent review (2026-12-01):** nothing that can oops or hang, nothing that breaks legit callers in audit mode. Fixed after review: input check now matches the vendor parser exactly (base 10, no trimming); write barrier before the prj pointer swaps; audit records aggregated per device+process (pgoff range, max length) so the 256-entry table doesn't fill; limits read and written under the lock. Checked [C]: sunxi-ve and google-ve reference their fops only in probe (`cdev_init`), so the guarded copy cannot break fd identity checks.
   - **Next:** load by hand (`device-test.sh hello`, then `fix`), use the projector normally (video, HDMI, keystone, casting) and read `/proc/hy450fix` to set the limits. Then load from the Magisk module's post-fs-data.
3. **Patched Mali kbase** (r38p2 + 4 CVE fixes + FMODE_UNSIGNED_OFFSET + rebuilt sunxi glue). Must load before SurfaceFlinger, so it needs an early hook (Magisk `overlay.d` init rc in init_boot, or vendor image in our OTA). Test plan: insmod by hand from adb with SurfaceFlinger stopped first, reboot reverts.
4. **OTA-level changes** (our signed OTA, slot B via update_engine only): vendor_boot cmdline (drop `selinux=permissive`, add `init_on_free=1`), dtbo (thermal trip, GPU dvfs; the 1392 MHz cap was dropped: 1392 is not offered on this unit), env bootdelay.

## Module v1.3 — built, not installed (2026-12-01)
`mods/hardening-module/HY450-Hardening-v1.3.zip` (build.sh). Install with Magisk when the projector is back; v1.2 is replaced in place.
- **Always on:**
  - **Root triggers:** post-fs-data resets `persist.sys.{hotelserver_run,replace_start,license_file,cp_oem_config,install_start}`, `persist.vendor.dbgserver` and `hotack.adb.root`, and stops dbgserver. `hotel_server.sh` and `replace_file.sh` are no-ops.
  - **Whitelists:** the four `/system/etc/*.ini` files are trimmed to the apps actually installed (katniss, plus TvdVideo for grants). They used to name uninstalled packages (dangbei, bestv, hisilicon…), so anyone could squat those names to get every permission.
  - **Factory keys:** 74 factory/test key mappings are commented out of six keylayouts: PRJ_FACTORY_RESET, PRJ_CLR_DATA, PRJ_*TEST*, FACAPI_CVTE_AGING and HISENSE_FAC_*. All other lines are byte-identical to stock (checked).
  - **Firewall in:** own chains HY450_IN/HY450_OUT. Inbound drop for 14035 and the toofifi remote control (TCP 7889 7890 8890 10008–10013, UDP 6777–6999, 10014–10016).
  - **Firewall out:** reject tcp/8680 (the mphotool plain-HTTP APK updater, so server.mphotool.com can stay resolvable for casting licences), 139.199.190.220 and the community IoC IPs.
  - **Hosts:** event-api.aodintech, euads-o.api.leiniao, leiniao.com, develop.waxrain.com, plus community IoC domains.
  - **Thermal:** passive trip 1 (power_allocator control target) lowered from 105 to 90 °C, re-asserted every 60 s. **No CPU cap by default** (corrected 2026-12-02: 1512 MHz has a defined 1.10 V here and 1392 MHz doesn't exist). Optional `cpu_cap` flag file with a kHz value.
  - **Apps:** `pm disable` of com.htc.hyk_test, com.softwinner.update and the toofifi UpgradeService.
  - **Watch:** logs a warning if /oem override files or /sdcard/runin_config appear.
  - fan2power is never read or written by the scripts. (hy450fix no longer refuses "0": the screen-off screensaver needs it, and the driver pauses the watchdog while the line is off; corrected 2026-12-02.)
- **Opt-in flags** (`/data/adb/hy450/<name>`, README written there on install): `casting_remote`, `adb_lan_off`, `no_thermal`, `lock_nodes` (physical-memory nodes; first run `device-test.sh fds` to see who holds them), `hy450fix` (loads the bundled hot-fix module, limits from `hy450fix.limits`), `privacy`.

## Step 3: patched Mali kbase r38p2 — built, not loaded (2026-12-01)
- **Source:** Google Nest mirror `bifrost/r38p2` (`~/kbuild/src/mali-r38p2`). Build: `mods/kernel/30_mali.sh sunxi` + `31_malicheck.sh`. Output `mods/kernel/out/mali_kbase_r38.ko` (stripped, 706 KB, sha256 bab407a4…; stock 515 KB). Bundled in module v1.3, used only with the `mali_r38` flag.
- **Kernel ABI [C]:** builds against the stock headers without changes. All 299 imports exist in the stock kernel with matching CRCs; vermagic identical.
- **Old blob compatibility [C, source]:** handshake negotiates down to 11.17; every ioctl the r20p0 blob uses is handled (incl. `JIT_INIT_11_5`, job-submit stride 48) **except nr 9 (legacy HWCNT_ENABLE)**, removed upstream. It is only used for hardware-counter profiling [I]. FMODE_UNSIGNED_OFFSET (32-bit fix) is already in this tree.
- **Nest tree caveats:** the `platform/devicetree` folder is Amlogic code (meson clocks/registers) and is NOT used. Two Amlogic fault counters in the core are defined as plain ints by our platform file.
- **Our Allwinner glue** `mods/kernel/mali/overlay-r38p2/.../platform/sunxi/`, rebuilt from the stock module's disassembly:
  - clk_parent/clk_mali rate set, bus clock (DT clock 2) on, reset deasserted, `clk_set_parent(mali, parent)`;
  - runtime PM with 100 ms autosuspend (genpd pd_gpu), power on/off semantics as stock;
  - fixed clock, no devfreq, regulator untouched (stock: fixed 0.96 V vdd-sys);
  - **GPU clock defaults to 700 MHz** = measured stock clock on this unit (bin 0x000a0040; 600 is not a valid OPP for this bin). Module param `gpu_mhz` (must be in the DT table, else 600);
  - left out: protected-mode register (no L1 DRM), the vendor debugfs frequency writer (not OPP-validated), scenectrl.
  - **Independent review (2026-12-01), fixes applied:**
    - forced GPU re-init after system suspend (the vendor glue skipped it; genpd cuts pd_gpu while runtime PM still says active);
    - a failed runtime get now drops its usage count and asks for a re-init, instead of returning a negative value that r38p2 can't handle;
    - init now fails cleanly when the reset control or bus clock is missing, instead of touching a GPU held in reset;
    - `gpu_mhz` above 600 is only accepted when the DT OPP table lists it; without a table the clock stays at 600.
    - Kept as stock: the rate is set before the reparent. Confirm the logged `mali … Hz` value on first load.
- **CVE status in Nest r38p2 [C, source comparison with r43p0, background agent + spot checks]:**
  - **Already fixed** in this tree: 2022-38181 (all four NO_USER_FREE guards), 2022-46395 (user-buffer pin/map/unmap paths match r43), 2023-4211 (process_mm pinned at context creation).
  - **2023-26083 open by default:** the timeline stream is readable by any app (`kbase_unprivileged_global_profiling = 1`). Patch `mali/patches-r38p2/0001`: default 0, as r43p0. Root can re-enable for profiling via `/sys/module/mali_kbase/parameters/kbase_unprivileged_global_profiling`.
  - Hardening patch `0002` (from r43p0): JIT soft jobs refused from a process other than the context's creator.
  - Not ported on purpose: r43p0 removes `JIT_INIT_10_2/11_5`, which would break the r20p0 blob.
- **Loading:** module v1.3 post-fs-data swaps it in when `/data/adb/hy450/mali_r38` exists (content = MHz). If two boots in a row don't reach boot_completed, it automatically keeps the stock driver. One-off manual test without the flag: `device-test.sh mali [MHz]` (stops the UI, swaps, restarts; a reboot returns to stock).

## Guard 2.0 — built, not installed (2026-12-01)
`mods/guard/HY450-Guard.apk` (versionCode 3, platform-signed).
- **Power key menu (default on):** sets `persist.sys.power_package/power_class` to `org.hy450.guard/.PowerActivity` when they hold the disabled vendor closedialog values. The menu offers Shut down / Restart / **Lamp off** / Cancel. Lamp off starts the screensaver (IDreamManager.dream); with `persist.screenoff.enable=1` the vendor framework then cuts the lamp+fan line and any key restores it. No "sleep": that is the vendor deep standby (drops network, sometimes cold-boots). Switching it off restores the vendor values.
- **Security health check (read-only):** armed root-trigger props, running qw/dbgserver, planted /oem overrides, `/sdcard/runin_config`, `/sdcard/preinstall`, known-bad packages, non-system apps from unexpected installers, accessibility services other than NFX, and the loaded GPU driver version.
- **Not yet in Guard (need device verification first):** keystone via SF 1050 (SF persists it itself, see re/guard2 analysis 2026-12-02), lip-sync (setParameters spk_delay), PQ/picture modes (tvserver 102-109), HDMI auto-switch (TIF_HOTPLUG_CHANGE).

## Step 4: OTA v3 — built and self-verified, not installed (2026-12-01)
`mods/firmware/build-v3.sh` → `~/ota-work/ota-v3/update.zip` (688 MB).
- **Contents:** = OTA v2 (July stock, Magisk v31.1 boot, July bootloader + custom.zip, our env/Reserve0) **plus a new vendor_boot**. `mods/firmware/v3-vendor-boot.py` edits only the 2048-byte header cmdline (100 bytes changed, proven):
  - ~~drops `androidboot.selinux=permissive`~~ **keeps it (2026-12-02): the device really runs permissive and vendor services rely on it (device-audit/selinux-check.txt); dropping it would break sound/picture/boot.** Rebuilt;
  - adds `init_on_free=1`. The stock kernel has the `early_init_on_free` handler [C, vmlinux symbols].
- **Signed with our key** (hy450-ota.pk8), which the v1.2+ module put in otacerts. paycheck passes with `hy450-ota.pub.pem`. Applied on the PC, all 13 partitions are identical to their sources.
- **Why so little:** CPU cap and thermal trip are done at runtime by module v1.3, and the GPU driver swap works from post-fs-data. Changing the vendor or dtbo images would need re-signing or verity changes for no extra gain. Env bootdelay only helps with a UART, which we don't have.
- **Install path:** Guard (update_engine) to slot B only. **Do it after** module v1.3 and the hot-fix module are tested, so a boot problem has one cause. The `init_on_free` cost should be measured (perf-baseline) before and after.

## Device test order (when the projector is back)
Each step is undone by a reboot or by removing a flag file. Stop at the first problem.
1. Install **module v1.3** + **Guard 2.0**, reboot. Check: picture, sound, remote (all normal keys), Wi-Fi, casting (AirPlay/DLNA), `logcat -s HY450Hardening`, power-key short press opens the Guard menu, Guard health check.
2. `device-test.sh hello`, then `device-test.sh fix` (hot-fix module, audit). Use the projector normally (video app, HDMI in, keystone, casting) and run `device-test.sh status` + `fds`.
3. From that data, write `hy450fix.limits` and decide `lock_nodes`. Create `/data/adb/hy450/hy450fix` so it loads at every boot.
4. `device-test.sh mali` (default 700 MHz = stock, measured 2026-12-02). Run a GL app/game and a video. If fine, create `/data/adb/hy450/mali_r38`.
5. perf-baseline (RAM, temps, gfxinfo), then install **OTA v3** via Guard to slot B, and measure again (init_on_free cost).

## Pre-install research for v1.3 + Guard 2.0 (2026-12-02) [C, device-audit/v13-precheck.txt, oem-*.txt]
- Magisk 31.1, `resetprop` present; /system/vendor and /system/product are symlinks, so the vendor keylayout overlay mounts.
- **The remote is a Bluetooth LE remote** (1d5a:c081, keylayout in /oem, no factory keys). The IR keylayout edits can't affect it. hyk_test gets *disabled* (not hidden), which the community found keeps BT-remote reconnect working.
- Overlaid files all exist. Root-trigger props are unset except `persist.appupdate.enable=1` (now reset). dbgserver exists (disabled). systemmix is running (open item).
- Whitelist trim keeps katniss and TvdVideo, both installed.
- **Firewall ports match exactly** what toofifi listens on (TCP 7889/7890/8890/10008/10012/10013, UDP 6777–6999 and 10014/10016). AirPlay (7000/7002/7102/9528/55556), DLNA (1900/41185), Huawei Cast (62110/5684), mDNS, adb are untouched. Rules are iptables-legacy; toofifi's tcp6 sockets also get IPv4 traffic, which the IPv4 rules filter.
- Thermal trip 1 is root-writable. Zone policy power_allocator (sustainable power 552).
- Guard upgrade: same platform signature, versionCode 2 → 3.
- **Power key [C, PhoneWindowManager]:** short press starts `power_package/power_class` explicitly from system_server (same uid as Guard, so a non-exported activity is fine). **A second short press while that activity is on top calls `PowerManager.shutdown()`**, i.e. press power twice to switch off. Long press 3 s still powers off. With empty props, AOSP behaviour = deep-standby sleep.
- **Screensaver = fan off too:** CPU climbed 60 → 76.6 °C during screen-off while running light checks. Fine for idle; avoid heavy work in screen-off mode.
- **Fixed after this research:** Guard health and module watcher no longer flag the vendor's own customer.prop (they check its contents); new opt-in `oem_ro`; OTA v3 keeps SELinux permissive.
- **Device use during real activity [C, device-audit/nodes-watch.txt, 2026-12-02]** (driven over ADB: wake, 8 s `screenrecord` = HW encoder, playback in TvdVideo = HW decoder, MagcubicOS keystone screen, vendor live-TV app for HDMI without a cable). Phone casting was not tested, and HDMI with a live signal neither.
  - Only two holders ever appeared: **tvserver (root)** → cpu_comm, mcu_comm; **mediaserver (uid media, groups incl. camera/graphics)** → cedar_dev during encode/decode. hidtvreg, demux, sunxi_memremap, sunxi_smc and cedar_go were never opened.
  - **So `lock_nodes` (system:media / media:camera 0660) keeps every observed user working**: root ignores file modes, and mediaserver is the cedar owner (media). Remaining risk: HDMI with a real signal and casting. Both go through root tvserver / mediaserver [I], so retest when HDMI is connected.
  - **Tested 2026-12-05: HDMI with a real signal was broken by `lock_nodes`** (black picture, `sunxi_memremap open fail, errno:13` in the app-uid TV input service). Fixed in module v1.3.1 (security.md). Casting still untested.
- **Heat:** during this test the CPU reached 79.7–86.9 °C, starting from about 76 °C after the screensaver period (fan off). With the screen and fan back on it settled at 75–78 °C. Thermal trip 1 at 90 °C (v1.3) still leaves headroom; the power_allocator governor manages from 80 °C.

## Installed 2026-12-02: module v1.3 + Guard 2.0, with `lock_nodes` + `oem_ro` [C, device-audit/v13-verify.txt]
- Module v1.3 (zip sha256 242ac0a3…) via `magisk --install-module`; Guard 2.0 via `adb install -r` (same platform signature). Flags: `/data/adb/hy450/{lock_nodes,oem_ro}` (dir 0700, files 0600). Reboot OK, ADB over Wi-Fi OK.
- Verified after reboot:
  - module log "applied v1.3": mmcblk0 660, qw and dbgserver stopped, firewall on, casting remote blocked, trip1 90 °C, no CPU cap, nodes 660, hy450fix off;
  - `persist.appupdate.enable=0`; hotel_server.sh/replace_file.sh are `exit 0`; the four whitelists trimmed; 34 hosts entries; 17 factory keys commented out in sunxi-ir.kl;
  - **/oem mounted `ro`** (a write test fails);
  - **memory nodes** hidtvreg/sunxi_memremap/cpu_comm/demux/mcu_comm `system:media 0660`, cedar_dev/cedar_go `media:camera 0660`, sunxi_smc `media:media 0660`; tvserver still holds cpu_comm/mcu_comm;
  - hyk_test and com.softwinner.update disabled; toofifi UpgradeService disabled;
  - `persist.sys.power_package/class` = org.hy450.guard / .PowerActivity;
  - accelerometer about 31 IRQ/s.
- **Firewall from the PC:** TCP 7889/8890/10013 unreachable; AirPlay 7000/7102 and ADB 5555 reachable.
- **Bug found and fixed during install:** the first boot's IPv4 chain was missing the loopback exception and **port 7889**, because iptables calls failed while netd held the xtables lock. All calls now use `-w`; `fw_ok` checks the key rules after setup and every 60 s and rebuilds the chains if any is missing.
- **Still to check by the user:** picture/sound/remote normal; power key short press opens the Guard menu (second press = shut down); "Lamp off" in the menu; casting via AirPlay/DLNA; HDMI with a real source; MagcubicOS keystone/settings still work with /oem read-only.

## hy450fix.ko loaded on the device (2026-12-02) [C, device-audit/hy450fix-audit-1.txt]
- **First load failed safely:** "uses symbol kern_path from namespace VFS_internal_I_am_really_a_filesystem_and_am_NOT_a_driver, but does not import it". The stock ACK 5.4 kernel namespaces 15 VFS internals and 25 usb-storage symbols. Fixes:
  - `mods/kernel/33_namespaces.py` now builds Module.symvers with real export types and namespaces, parsed from the vmlinux ksymtab (ARM32 = absolute pointers, not PREL32); `05_kit.sh` uses it;
  - `MODULE_IMPORT_NS(VFS_internal…)` added to hy450fix;
  - `34_nscheck.sh` lists namespaced imports. Mali r38p2 uses none, so its binary is unchanged (113b90ef…).
- **hello.ko** loaded and unloaded cleanly: the first self-built module running on the stock kernel.
- **hy450fix.ko (sha256 5c307f93…)** loaded: prj fixes on; driver reports 0 backlights, 1 fan pwm. hidtvreg/cpu_comm/demux/mcu_comm/memremap guarded in place, cedar/cedar_go guarded via cdev copy, bufmem absent.
- **bl_duty read now returns ENODEV instead of rebooting the device.** Writes to bl_duty, blid 5, fanid 7 and fanid "x" are refused; the device keeps running.
- **Audit of normal use** (H.264 screenrecord + TvdVideo playback, keystone screen, live-TV app):
  - cedar mmap only `pgoff 0, len 0x1000`, by mediacodec (uid 1046, encoder) and mediaserver (uid 1013, decoder);
  - cedar ioctls 0x101–0x107, 0x206/0x207, 0x310/0x311, 0x502/0x503/0x506;
  - mcu_comm ioctl 0xc0845f01 by tvserver (root);
  - no use of hidtvreg, demux, sunxi_memremap or cedar_go. Video works with `lock_nodes` on.
- **Now loads at every boot in audit mode** (`/data/adb/hy450/hy450fix`). `hy450fix.limits` holds `limit cedar 0x1000 0 0` (the exact fix for the "user length" cedar bug) but **no `enforce 1` yet**: VP9/AV1 (cedar_go, e.g. YouTube) and HEVC still need to be observed. After that, add the cedar_go limit and `enforce 1`.

## Decoder limit verified and enforced; Mali r38p2 running live (2026-12-02) [C]
- **Video decoders** (device-audit/yt-play.txt, sample-play.txt, vlc-check.txt, enforce-test.txt):
  - YouTube (TV app) picks `OMX.allwinner.video.decoder.avc` (H.264) on this unit.
  - Test clips (test-videos.co.uk Big Buck Bunny 1080p, HEVC mp4 + VP9 webm) played in **VLC** (the user watched) through `OMX.allwinner.video.decoder.hevc` / `.vp9`, i.e. the main VE (`cedar_dev`).
  - **cedar_go was never opened** (YouTube, H.264, HEVC, VP9); only `hy450fix` itself opens it once at load to find its cdev.
  - Every cedar mmap in every test: pgoff 0, len 0x1000, by mediaserver (1013), mediacodec/omx (1046), encoder included.
  - **`limit cedar 0x1000 0 0` + `enforce 1` is on and saved** in /data/adb/hy450/hy450fix.limits (applied at every boot). HEVC/VP9 hardware playback and H.264 encoding work with it; denials = 0. cedar_go stays audit-only.
  - The stock TvdVideo app showed "not supported" because an adb `file://` VIEW intent arrives as `video path000= null`, not because of our changes. The device has no file manager; the user installed VLC.
- **Mali r38p2 live swap** (`device-audit/gpu-swap.sh` + `.log`, run detached with an auto-reboot safety net):
  - stopped zygote/SF and `vendor.hwcomposer-2-2` (the composer holds /dev/mali0 too), refcount 0, `rmmod` stock, `insmod` r38p2;
  - UI back in **11 s**; `Kernel DDK version r38p2-01eac0` (UK 11.38), "sunxi gpu: 700 MHz (mali 696000000 Hz)", GPU 0x3 arch 7.0.9 r0p0;
  - SurfaceFlinger: `GLES: ARM, Mali-G31, OpenGL ES 3.2 v1.r20p0-01rel0`, **i.e. the stock r20p0 userspace blob works on our r38p2 kernel driver**; 0 GPU faults.
  - Harmless: removing the **stock** driver prints 4 WARNs from genpd `pm_clk_destroy` ("gpu already unprepared", "pll-gpu already disabled/unprepared"), a vendor double-release. It happens once per unload (also at boot if `mali_r38` is enabled).
  - One duplicate-OPP notice at probe (700 MHz listed twice in the DT table), harmless.
  - **Not persistent:** a reboot returns to stock until `/data/adb/hy450/mali_r38` is created.
- **Enabled at boot (2026-12-02):** `/data/adb/hy450/mali_r38` (empty = 700 MHz). The bundled driver equals the tested build (113b90ef…). After reboot (boot_completed in about 56 s): `Kernel DDK version r38p2-01eac0` at 5.8 s, 696 MHz, SF GLES Mali-G31 r20p0 blob, no GPU faults, fallback counter cleared by service.sh. hy450fix loaded with enforce=1, /oem ro. [device-audit/mali-boot-verify.txt]
- To go back to the stock GPU driver: delete `/data/adb/hy450/mali_r38` and reboot. Automatic: two boots in a row that don't reach boot_completed keep the stock driver.

## OTA v3 pre-install check and baseline (2026-12-02) [C, device-audit/ota-bench-before.txt, ota-v3-precheck.txt]
- **Baseline before OTA v3** (no init_on_free; v1.3 + hy450fix enforce + Mali r38p2 active; `ota-bench.sh before`):
  - CPU control (sha256 of 256 MB): 1.23–1.25 s;
  - memchurn 64 MB × 40 alloc/touch/free: 5.52–5.59 s (≈461 MB/s);
  - cold start VLC 1199/589/583 ms, Play Store 1791/977/1021 ms, YouTube TV 1282/1148/1203 ms;
  - boot_progress_enable_screen at 21.6 s; MemAvailable about 1.28 GB after boot.
- **Inputs vs the live device:** boot_a = boot_july_magisk31 (c85fd612…); vendor_boot_a = stock; dtbo, bootloader_a, env_a/env_b = OTA inputs. Reserve0_a differs from the 30 Nov backup only in the FAT directory timestamps of panel_config.ini (2 ranges, 9 bytes), so the content is identical and no user settings would revert.
- **Key:** no /system/etc/update_engine/update-payload-key; update_engine uses otacerts.zip = only hy450-ota (via the module). OTA v3 is signed with it; a wrong key fails before any write.
- **Non-A/B step:** custom.zip re-burns the identical July boot0/U-Boot; this path ran cleanly for v1c and v2 (30 Nov).

## OTA v3 installed (2026-12-02) — now on slot B [C, device-audit/ota-v3-verify.txt, ota-bench-after.txt]
- Applied via Guard (`am broadcast -n org.hy450.guard/.OtaReceiver -a org.hy450.guard.APPLY_OTA --es zip /data/local/tmp/update.zip`, zip sha256 6a3d84f4…). update_engine: 100 %, filesystem verify OK, CustomInstallRunner burnPartition ×2 "succeed", `COMPLETE errorCode=0` (about 3.5 min). The early `Opening block device /data/ota_package/custom.zip: No such file` error is benign: the file is created right after.
- Booted **slot _b** in 68 s: `init_on_free=1` on the cmdline, `androidboot.selinux=permissive` kept, U-Boot 2018.05-00024 (July). Magisk 31.1, module v1.3, Guard 2.0, hy450fix (enforce), Mali r38p2, firewall: all carried over.
- **init_on_free confirmed in the kernel** by `mods/kernel/initcheck` (reads the static keys, then refuses to load): `init_on_alloc=0 init_on_free=1`.
- **Cost = none measurable** (before → after): sha256 control 1.23–1.25 → 1.24–1.32 s; memchurn 461 → 469 MB/s; VLC cold 1199/589/583 → 1183/575/563 ms; Play Store 1791/977/1021 → 1714/1024/1007 ms; YouTube 1282/1148/1203 → 1403/1232/1172 ms; boot_progress_enable_screen 21.6 → 20.6 s. Reason: with init_on_free, 5.4 skips the alloc-time zeroing (`free_pages_prezeroed()`), so zeroing moves from allocation to free rather than doubling.
- **First boot after the OTA: `/oem` stayed read-write.** The remount failed with EBUSY (also a per-mount ro bind), with no visible holder (no fds, no maps, drop_caches didn't help); init also re-created `/oem/hdcp_flag` that boot (persist.sys.finish_burn_hdcpkey=1). On the next normal boot the post-fs-data remount worked. The module now writes `/data/adb/hy450/boot.log` (logd isn't up at post-fs-data) and service.sh retries the remount at boot and every 60 s. A live test while /oem was still rw left an empty `/oem/etc/init` and test files; they were removed immediately.
- Slot A still holds the previous build (identical except the vendor_boot cmdline) as the A/B fallback.

## Follow-up round (2026-12-02)
- **Front-panel / factory IR keys: nothing left to do [C].** Input devices → keylayouts (dumpsys input Event Hub): sunxi-ir-uinput → /vendor/usr/keylayout/sunxi-ir-uinput.kl, sunxi-ir → /vendor/…/sunxi-ir.kl (both cleaned by v1.3), **sunxi-keyboard (front panel) → /oem/usr/keylayout/Generic.kl** (no factory keys), HYSD-VATOUCH368 / audio jack / virtual → Generic.kl. `/oem/usr/keylayout/sunxi-keyboard.kl` (PRJ_STRESS/PIC/FACTORY_RESET/FACTORY_TEST) is not loaded by any device. `/oem/keylayout/customer_ir_3412.kl` is the multi_ir scancode table for the factory remote; its key names only reach Android through the cleaned sunxi-ir-uinput.kl.
- **Dynamic GPU clock: measured, not worth it [C].** With r38p2 + runtime PM (100 ms autosuspend), at the idle home screen the GPU was active 260 ms and suspended 30,272 ms in 30 s (<1 %); the power domain is off most of the time. DVFS would only lower the clock under load, where full speed is wanted, and PLL changes while running are a known hang cause on this SoC family (mainline H616 fix reparents during the change). Skipped. [device-audit/gpu-idle.sh]
- **AIC8800D80 April-2026 firmware: not deployed (decision).** The files are paired with a newer driver (fdrv 20250410-009 vs ours 20250225-004), and `fw_patch_table_8800d80_u02.bin` changed from 23,472 B to 1,280 B (format change likely), so our driver may misparse it. There is no changelog (benefit unknown), and a Wi-Fi failure would cut off ADB over Wi-Fi, our only access without a USB-A↔A cable; the BT remote could break too. Revisit only with a cable or a newer matching driver.
- **Screensaver cool-down (module, default on, `no_ss_cool` disables):** while `htc.screensave.running=1` (lamp and fan off), all CPU policies are capped at 672 MHz; on wake the cap returns to `cpu_cap` or cpuinfo_max. Polls the property every 3 s; thermal() leaves the cap alone while it runs.
- **Installed 2026-12-02 (module zip bea5ece7…):** systemmixservice stub (see security.md) and the screensaver cool-down. Test: `service call dreams 1` → htc.screensave.running=1, CPU max 672 MHz (cur 672 MHz); after KEYCODE_WAKEUP → running=0, max back to 1512 MHz; both logged by HY450Hardening.

## Guard 2.1 installed (2026-12-02) [C, device-audit/guard21-test.sh, sleep-test.sh]
`mods/guard/HY450-Guard.apk` versionCode 4 / 2.1 (platform-signed). Interfaces from re/guard2/REPORT.md.
- **Keystone screen** (KeystoneActivity): 8 corner insets in thousandths, ±5 per press, vendor limits (opposite corners ≤ 1000), 3 profiles, reset. Applies via SurfaceFlinger 1050 and writes `persist.sys.zoom.value` (base for vendor auto-keystone). **Verified:** 1050 with LTx = 0.01 → SurfaceFlinger itself sets `persist.display.keystone_ltx=10`; reset → 0. So manual keystone persists across reboots.
- **Picture and sound screen** (tvserver HIDL via reflection): mode list read from the device = standard, cinema, vivid, game, energy_saving, computer, hdr, custom (current: standard); brightness/contrast/saturation/sharpness 50; colour temp Standard; lip-sync `spk_delay` (0–500 ms, ±10) read back as 0. Factory/WB/env setters deliberately not exposed.
- **Sleep timer** (shutdown, not deep standby): button cycles off/30/60/90/120 min; registers SLEEP_WARN (T−60 s toast) and SLEEP_FIRE alarms; OFF removes both. Verified by tapping through uiautomator.
- **HDMI auto-switch** (AutoSwitchService, default OFF): TIF_HOTPLUG_CHANGE → after 3 s start AwLiveTv with input_source HDMIn; unplug while on AwLiveTv → home. Not yet tested (needs a source plugged in).
- **SELinux next step (needs the user at the projector):** Stage 0 capture = use every feature once (list in `device-audit/selinux-stage0.sh`), then run that script and pull `/data/local/tmp/stage0/`. Then Stage 1: apply `re/selinux/sepolicy.rule.draft` live while still permissive and iterate until only harmless denials remain; only then the time-limited enforcing window (Stage 2) and the boot-time stages.
