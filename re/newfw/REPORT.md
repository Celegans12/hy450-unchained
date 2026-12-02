# Vendor layer: ours (Jul 2025, H713, Android 11) vs Jan 2026 and Apr 2026 (H726, Android 14)

Offline comparison, 2026-12-01. Scripts are numbered 01–20. Raw output is in `out/`. Work trees are `~/fwdl/hy350max_20260113/work` and `~/fwdl/hy450max_mf/work`. [C] = confirmed, [I] = inferred.

## Images compared
- **AndroidPCtv copy of HY350 Max:** the official Jan-2026 build. Only Vboot and Vinit_boot differ: init_boot is Magisk-patched.
- **HY450 Max Projector_20260425:** init_boot is Magisk-patched. Everything else is byte-identical to Jan 2026, except:
  - 4 APKs changed: MagcubicOS 1.0.15, tpjz 5.34, HiFileManager 1.0.13, Music 3.0.4
  - 2 TSE tables changed: ProjectID_0x0030 and 0x0033
  - props still say `deviceName=HY350Max`

## Comparison
| Item | Ours (Jul 2025) | Jan 2026 / Apr 2026 |
|---|---|---|
| StoreOS (system uid) | v31, HTTP | v37, HTTPS; silent install and /channel/check still present |
| HtcOtaUpdate | triplesai:8080, 139.199.190.220 | same, plus https ota-api.aodintech |
| UpdateService_L010 | present | **removed** |
| ExpandSDK (adware) | present | **removed** |
| EventUploadService | present | **removed** |
| CloseDialog | 2507180944 | 2512271425, still has DeepSeek with a hard-coded key |
| hyk_test | 2.4.0 | 2.6.5, plus a **new** hyk_pcba (about 35 privileged permissions, 24 exported components) |
| toofifi | 3.3.0.17 | 3.3.0.25. **LAN remote control is unchanged and unauthenticated.** The updater is now HTTPS, still MD5-only and still installs silently. |
| /system/bin/wifi setuid su | present | **removed** (no setuid files at all) |
| qw / systemmixservice / dbgserver | present | present |
| hotel_server trigger | present | init trigger removed (the script still ships) |
| replace_file.sh (USB → /oem as root) | present | present |
| set_fan_power / hotack.adb.root | present | present |
| PrjScreen whitelists | /system .ini files | no /system .ini, but /oem/etc is still read. Adds PermissionsReview_whitelist.ini. |
| preinstall | runs once | **runs every boot** from /sdcard/preinstall |
| mmcblk0 | 0666 | 0666 |
| SELinux cmdline | permissive | permissive |

## New in 2026
- **`runin.rc`:** root `runin.sh` runs at every boot and **`eval`s the `loop=` lines from `/sdcard/runin_config`**. Writing to /sdcard therefore gives root-shell command execution.
- **preinstall** runs on every boot.
- **`ytb.rc`:** a root copy plus `chmod 777` into YouTube's prefs.
- **`fifo_server.rc`:** `chmod 0666 /dev/sid_efuse`.
- **Other new rc files:** dragonservice, monkey_service, sysinfod (su), init.console.
- **New apps:** YTAccessibility (accessibility service with INJECT_EVENTS); Music with Baidu Mobstat; TvSettings; AwTvFactoryMenu.
- **Spoofed ADT-3 identity.**

## Portability
- **Nothing in the vendor layer is worth porting.** The newer APKs depend on H726 hardware.
- **Not portable:** configs (camprjspe, panel_config, PQ/TSE in the new `dp/tse` layout), kernel, HALs, sepolicy.
- **Takeaways:**
  - The vendor removed the adware, telemetry, fake updater, setuid su and hotel trigger. That confirms our module's choices.
  - Add `/sdcard/runin_config` and `/sdcard/preinstall` to the Guard watch list.
