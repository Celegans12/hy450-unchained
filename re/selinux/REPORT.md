# SELinux: path from permissive to enforcing (offline study, 2026-12-02)
Status: plan + draft rules only, nothing installed/tested. Tags [C]=data/policy, [I]=inferred.
Inputs: device-audit/research-20261202/avc-{dmesg,logcat}.txt (1 permissive boot, ~9 min), device-audit/selinux-check.txt,
July policy (WSL ~/ota-work/tree/july/{system/system,vendor,product}/etc/selinux).
Tools here: cilq.py (CIL queries: allow/rules/attrs/members/denials/batch incl. `who T C P`/validate), propctx.py,
simulate.py, sepolicy.rule.draft, scripts 01-13, raw output in out/. Run from PowerShell:
  wsl python3 <project>/re/selinux/cilq.py validate <project>/re/selinux/sepolicy.rule.draft

## Facts
- 47 distinct denial pairs / 86 tuples; none allowed by the July CIL -> live policy = files [C] (out/02_denials.txt).
- No vendor dontaudit beyond noatsecure + bootctl metadata search; no permissive domains [C].
- Logs are unique accesses of a 9-min window; volume, keystone, BT/voice remote, casting, HDMI, USB, OTA, sleep not exercised.
- Earlier boot had hal_audio_default->vendor_data_file:file x2 and ->device:chr_file x3 (perms not recorded) - recapture.
- /oem vfat with context=oemfs (fstab) [C]; stock policy lets hal_audio_default r/w/create vendor_data_file and read oemfs [C].
- Magisk 31.1 loads sepolicy.rule at boot only via the preinit dir (util_functions.sh:570) [C]; magiskpolicy supports
  allow/deny/dontaudit/type/typeattribute/permissive/genfscon, --live --apply, --print-rules [C help text].
- Android 11 property service = SELinux-only check -> while permissive any app may set any non-ro property and ctl.* [I strong].

## 1. Classification
(a) harmless/wanted: init+vendor_init setattr /oem (chmod 777); add_name/create on sysfs/proc (panic, alignment, tvfe,
comp_algorithm, policy, export, prefetch_cluster, tvserver dump); netd globalAlert; audio HAL tcp_socket :14035 (wanted);
shell entrypoint appsdisable (start_disable=1) / start_app.sh (/oem/spec.ini absent) + dac_override; hotack.update.running;
vendor.audio.btsco.pcm_support; storaged debugfs_mmc; migrate_legacy_obb_data; bootctl gsi; shell(su) postinstall getattr;
untrusted_app cache_file lnk / proc_uptime; gmscore->memtrack; katniss vendor_default_prop read; vendor_init /data/audio_d getattr.
(b) breaks: multi_ir /oem keylayout (IR remote); lmkd /oem whitelist; tvserver /oem PQ lookups + config_prop + updatecustompq;
CEC HAL /oem; kernel /oem/gsensor_data; audio HAL remote.txt symlink (voice remote), /dev watch, default_prop read, volume save
(pending); composer system_prop read + finish_burn_hdcpkey + wfdsink.enable.hdcp; sensors HAL sys.sensors + sysfs_sound;
system_server /sys/class/prj gpios+fan2power (lamp/fan), hctosys (wrong rtc genfscon), a2dp.sink; system_app vafocus
CameraGpio + hotack.vaf.runend (autofocus/keystone), toofifi serialno + code_prj, usbcast /dev/bus/usb, Guard mmcblk0 stat.
Guard's other actions are already allowed [C].

## 2. Draft rule: sepolicy.rule.draft (validated). simulate.py: only (a) + ungranted prop sets remain.
Risks: system_prop set (commented, medium), default_prop set (commented, high), device chr_file (commented),
tvserver vendor_default_prop set (granted, low), relabel side effects. Nothing for untrusted_app/priv_app.

## 3. Not fixable by allow rules
chcon in module: vendor_data_file on /data/vendor/hy450(+audio_config.ini) before bind; hy450_sysfs_prj on /sys/class/prj/*;
hy450_sysfs_ro on code_prj; sysfs_rtc on 7090000.rtc/rtc/rtc0/hctosys (post-fs-data + 60 s re-check; rule must be live first).
hidraw has no label -> label on connect. Property contexts not changeable from Magisk -> resetprop static values or OTA
vendor_property_contexts. /oem single label. Late setenforce keeps permissive-era fds/sockets. Check magisk --preinit-device.

## 4. Rollout
Stage 0 capture (all features, avc dumps, ls -Z, getprops, preinit device, setprop test, magiskpolicy --apply dry run);
Stage 1 rules live in permissive + chcon, iterate; Stage 2 manual 10-min enforcing window with auto-revert, restart
audio HAL/multi_ir/sensors; Stage 3 service.sh enforce_late + PID watchdog; Stage 4 post-fs-data enforce_early (before
zygote) + boot counter + 180 s timer; Stage 5 cmdline: not recommended. Watch: system_server PID, init exits, tombstones,
picture, sound+volume, IR, fan + lamp after screensaver, autofocus, Guard. setenforce 0 before OTAs.

## 5. Value
Adds: property/ctl.* lockdown (high), blanket node/sysfs coverage (medium-high), app sandbox (medium), confinement of
vendor system_app apps. Not: root vendor daemons, Mali bugs, su apps, physical access. priv_app can open dtv_device even
when enforcing -> keep lock_nodes.
