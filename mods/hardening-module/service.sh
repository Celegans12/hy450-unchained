#!/system/bin/sh
# HY450 hardening - late boot. Runs as root via Magisk.
# Optional features are switched by flag files in /data/adb/hy450/ (see README there):
#   casting_remote   keep the toofifi LAN remote-control ports open (default: firewalled)
#   adb_lan_off      firewall network ADB (tcp 5555)         (default: open, we use it)
#   no_thermal       leave the thermal trip at stock          (default: 90 C instead of 105 C)
#   cpu_cap          CPU frequency cap in kHz (file content)  (default: none)
#   lock_nodes       chmod the physical-memory device nodes  (default: off until tested)
#   hy450fix         load the hot-fix kernel module          (default: off until tested)
#   privacy          privacy settings (location/scans/assist off)  (default: off)
#   mali_r38         patched Mali r38p2 driver, swapped in post-fs-data (default: off)
#   oem_ro           mount /oem read-only in post-fs-data       (default: off until tested)
#   no_ss_cool       don't cap the CPU at 672 MHz while the screen-off screensaver runs
MODDIR=${0%/*}
CFG=/data/adb/hy450
LOG() { log -t HY450Hardening "$*"; }
on() { [ -f "$CFG/$1" ]; }

# --- 0. vendor qw daemon and systemmixservice: stop them first thing (binaries are also stubbed) ---
pidof qw >/dev/null 2>&1 && setprop ctl.stop qw
pidof systemmixservice >/dev/null 2>&1 && setprop ctl.stop systemmix

# --- 1. Find the STK8BA53 accelerometer sysfs dir (input number can vary) ---
stk_dir() {
  for i in /sys/class/input/input*; do
    [ "$(cat $i/name 2>/dev/null)" = "stk83xx" ] && [ -d "$i/stk83xx" ] && { echo "$i/stk83xx"; return; }
  done
}

# Fix the vendor IRQ-polarity bug: INT1 active-high (0x20=0x01) on a level-triggered pin fires
# ~760 IRQ/s at idle. Active-low (0x20=0x00) with data-ready kept on (0x17=0x10) gives 1 IRQ per
# sample (~31/s) and keeps keystone tilt data (prj343x/xyz_data) live.
fix_accel() {
  D=$(stk_dir); [ -n "$D" ] || return
  regs=$(cat $D/allreg 2>/dev/null | tr ',' '\n')
  r20=$(echo "$regs" | grep '0x20\]' | sed 's/.*=0x *//')
  r17=$(echo "$regs" | grep '0x17\]' | sed 's/.*=0x *//')
  [ "$r17" = "10" ] || echo "17 10" > $D/send
  [ "$r20" = "0" ] || { echo "20 0" > $D/send; LOG "accel INT polarity fixed (0x20 was 0x$r20)"; }
}

# --- 2. Firewall (own chains, rebuilt idempotently) ---
#   in : 14035 stub sound-trigger console; toofifi unauthenticated LAN remote control
#        (TCP 7889 7890 8890 10008-10013, UDP 6777-6999 incl. 6889, 10014-10016); optional 5555
#   out: mphotool plain-HTTP APK updater (tcp 8680), vendor OTA IP, community IoC IPs
OUT_IPS="139.199.190.220 79.127.216.89 107.151.220.86 207.166.169.133 38.55.17.113 43.173.127.241 43.135.136.224 43.159.148.198 43.130.60.175 45.43.57.99 165.154.135.52 152.32.240.141"
fw_setup() {
  for t in 'iptables -w' 'ip6tables -w'; do
    $t -N HY450_IN 2>/dev/null; $t -F HY450_IN
    $t -A HY450_IN -i lo -j RETURN
    $t -A HY450_IN -p tcp --dport 14035 -j DROP
    if ! on casting_remote; then
      for p in 7889 7890 8890 10008:10013; do $t -A HY450_IN -p tcp --dport $p -j DROP; done
      for p in 6777:6999 10014:10016; do $t -A HY450_IN -p udp --dport $p -j DROP; done
    fi
    on adb_lan_off && $t -A HY450_IN -p tcp --dport 5555 -j DROP
    $t -N HY450_OUT 2>/dev/null; $t -F HY450_OUT
    $t -A HY450_OUT -p tcp --dport 8680 -j REJECT
  done
  for ip in $OUT_IPS; do iptables -w -A HY450_OUT -d $ip -j REJECT; done
}
# All rules present? (a failed add, e.g. netd holding the xtables lock, makes this false)
fw_ok() {
  for t in 'iptables -w' 'ip6tables -w'; do
    $t -C HY450_IN -i lo -j RETURN 2>/dev/null || return 1
    $t -C HY450_IN -p tcp --dport 14035 -j DROP 2>/dev/null || return 1
    if ! on casting_remote; then
      $t -C HY450_IN -p tcp --dport 7889 -j DROP 2>/dev/null || return 1
      $t -C HY450_IN -p udp --dport 6777:6999 -j DROP 2>/dev/null || return 1
    fi
    $t -C HY450_OUT -p tcp --dport 8680 -j REJECT 2>/dev/null || return 1
  done
  return 0
}
fw_hook() {
  for t in 'iptables -w' 'ip6tables -w'; do
    $t -C INPUT -j HY450_IN 2>/dev/null || $t -I INPUT -j HY450_IN
    $t -C OUTPUT -j HY450_OUT 2>/dev/null || $t -I OUTPUT -j HY450_OUT
    # v1.2 put a bare 14035 rule straight into INPUT; it now lives in HY450_IN
    $t -D INPUT -p tcp --dport 14035 -j DROP 2>/dev/null
  done
}

# --- 3. Tighten world-writable vendor control nodes (0777/0666 -> system only) ---
# NOTE: never *read* /sys/class/prj/bl_duty without hy450fix loaded (reboots the device).
perms() {
  for f in /sys/class/prj/* /sys/devices/platform/prj343x/sensor_* /sys/devices/platform/prj343x/xyz_data; do
    [ -f "$f" ] || continue
    chown system:system "$f" 2>/dev/null; chmod 0660 "$f" 2>/dev/null
  done
  D=$(stk_dir)
  [ -n "$D" ] && for f in angle_report angle_set direction swipe_xy value sc7a20_reset; do
    [ -f "$D/$f" ] && { chown system:system "$D/$f"; chmod 0660 "$D/$f"; }
  done
}

# --- 4. Physical-memory device nodes (opt-in until checked on the device) ---
lock_nodes() {
  for n in hidtvreg sunxi_memremap cpu_comm demux mcu_comm; do
    [ -c /dev/$n ] && { chown system:media /dev/$n; chmod 0660 /dev/$n; }
  done
  # HDMI input needs sunxi_memremap in the vendor TV input service (package com.softwinner.vis, process
  # com.softwinner.awtvinputservice), an ordinary app uid outside the media group: with system:media 0660
  # it logs "sunxi_memremap open fail, errno:13" and the HDMI picture stays black (found 2026-12-05).
  # Make that one app the owner, so it and system/media can open the node and other apps still cannot.
  VIS=$(awk '$1=="com.softwinner.vis"{print $2}' /data/system/packages.list 2>/dev/null)
  case "$VIS" in
    1[0-9][0-9][0-9][0-9]) [ -c /dev/sunxi_memremap ] && chown $VIS:media /dev/sunxi_memremap ;;
  esac
  for n in cedar_dev cedar_go; do
    [ -c /dev/$n ] && { chown media:camera /dev/$n; chmod 0660 /dev/$n; }
  done
  [ -c /dev/sunxi_smc ] && { chown media:media /dev/sunxi_smc; chmod 0660 /dev/sunxi_smc; }
}

# --- 5. Thermal: optional CPU cap (cpu_cap), passive trip 105 -> 90 C ---
thermal() {
  # Optional CPU cap: /data/adb/hy450/cpu_cap holds a frequency in kHz that must be one of
  # scaling_available_frequencies (ours: 672000 792000 1008000 1104000 1200000 1320000 1416000
  # 1512000). Measured 2026-12-02: 1512 MHz runs at a defined 1.10 V on this unit, so no cap by
  # default; 1392 MHz does not exist here.
  CAP=$(tr -dc 0-9 < $CFG/cpu_cap 2>/dev/null)
  [ "$(getprop htc.screensave.running)" = "1" ] && on_ss_cool && CAP=""   # ss_cool owns it now
  [ -n "$CAP" ] && for p in /sys/devices/system/cpu/cpufreq/policy*; do
    grep -qw "$CAP" $p/scaling_available_frequencies 2>/dev/null || continue
    [ "$(cat $p/scaling_max_freq)" = "$CAP" ] || echo $CAP > $p/scaling_max_freq
  done
  # Passive trip 1 (power_allocator control temperature) 105 -> 90 C
  Z=/sys/class/thermal/thermal_zone0
  if [ "$(cat $Z/type)" = "cpu_thermal_zone" ] && [ "$(cat $Z/trip_point_1_type)" = "passive" ]; then
    [ "$(cat $Z/trip_point_1_temp)" = "90000" ] || echo 90000 > $Z/trip_point_1_temp
  fi
}

# --- 5b. Screensaver cool-down (default on; /data/adb/hy450/no_ss_cool disables) ---
# The screen-off screensaver (persist.screenoff.enable=1) switches the lamp AND the fan off
# (fan2power=0). Measured 2026-12-02: the CPU then creeps to 76-80 C. While
# htc.screensave.running=1, cap the CPU at its lowest step (672 MHz); restore on wake.
on_ss_cool() { [ ! -f "$CFG/no_ss_cool" ]; }
ss_cool_loop() {
  st=normal
  while true; do
    if [ "$(getprop htc.screensave.running)" = "1" ]; then
      if [ $st = normal ]; then
        for p in /sys/devices/system/cpu/cpufreq/policy*; do echo 672000 > $p/scaling_max_freq; done
        st=low; LOG "screensaver: CPU capped at 672 MHz (fan off)"
      fi
    elif [ $st = low ]; then
      R=$(tr -dc 0-9 < $CFG/cpu_cap 2>/dev/null)
      for p in /sys/devices/system/cpu/cpufreq/policy*; do
        grep -qw "$R" $p/scaling_available_frequencies 2>/dev/null || R=$(cat $p/cpuinfo_max_freq)
        echo $R > $p/scaling_max_freq
      done
      st=normal; LOG "screensaver ended: CPU max $R"
    fi
    sleep 3
  done
}

# --- 6. fan2power: not touched here; the vendor screen-off screensaver owns it (0 = lamp+fan off).
#        perms() makes it system-only.

# --- 7. Hot-fix kernel module (opt-in; limits from $CFG/hy450fix.limits, one command per line) ---
load_fix() {
  grep -q '^hy450fix ' /proc/modules && return
  insmod $MODDIR/hy450fix.ko || { LOG "hy450fix load failed"; return; }
  [ -f $CFG/hy450fix.limits ] && while read -r l; do
    case "$l" in ''|\#*) ;; *) echo "$l" > /proc/hy450fix ;; esac
  done < $CFG/hy450fix.limits
  LOG "hy450fix loaded: $(head -1 /proc/hy450fix)"
}

# --- 8. Apps: factory test app, 3rd vendor updater, toofifi self-updater service ---
apps() {
  for p in com.htc.hyk_test com.softwinner.update; do
    pm list packages -e 2>/dev/null | grep -qx "package:$p" && pm disable $p >/dev/null 2>&1 && LOG "disabled $p"
  done
  pm disable com.android.toofifi/com.android.toofifi.service.UpgradeService >/dev/null 2>&1
}

privacy() {
  settings put secure location_mode 0
  for k in wifi_scan_always_enabled ble_scan_always_enabled assisted_gps_enabled wifi_wakeup_enabled \
           network_recommendations_enabled send_action_app_error; do settings put global $k 0; done
  settings put secure assist_structure_enabled 0
  settings put secure assist_screenshot_enabled 0
}

# --- 9. Watch for planted vendor override files (report only; Guard shows these) ---
oem_watch() {
  # init loads /oem/customer.prop (vendor file, always present) and /oem/etc/init/*.rc as root.
  # /oem is FAT, world-writable. Warn on root-ADB lines and on any planted rc dir / override file.
  grep -qE "^(ro\.debuggable|ro\.secure|ro\.adb\.secure|service\.adb\.root|persist\.sys\.(hotelserver_run|replace_start|install_start))=" \
    /oem/customer.prop 2>/dev/null && LOG "WARNING: /oem/customer.prop contains root/backdoor properties"
  for f in /oem/etc/init /oem/etc/grant_permission_apps.ini /oem/etc/allow_skip_permissions_review.ini \
           /oem/etc/porvider_whitelist.ini /oem/etc/PermissionsReview_whitelist.ini /sdcard/runin_config; do
    [ -e "$f" ] && LOG "WARNING: override file present: $f"
  done
}

# /oem read-only retry: post-fs-data's remount can fail with EBUSY (seen on the first boot after
# OTA v3, cause unknown). Retry here and from the 60 s loop until it holds; results in boot.log.
oem_retry() {
  grep -q " /oem vfat rw" /proc/mounts || return 0
  sync
  if mount -o remount,ro /oem 2>/dev/null; then
    echo "$(date) service: /oem remounted read-only (retry, uptime $(cut -d' ' -f1 /proc/uptime))" >> $CFG/boot.log
    LOG "/oem remounted read-only (retry)"
  else
    [ -f $CFG/.oem_retry_logged ] || { echo "$(date) service: /oem still busy (uptime $(cut -d' ' -f1 /proc/uptime))" >> $CFG/boot.log; touch $CFG/.oem_retry_logged; }
  fi
}

mkdir -p $CFG; chmod 0700 $CFG; rm -f $CFG/.oem_retry_logged
sleep 20
chmod 0660 /dev/block/mmcblk0
setprop ctl.stop qw
setprop ctl.stop dbgserver
fix_accel; fw_setup; fw_ok || { sleep 2; fw_setup; }; fw_hook; perms
on no_thermal || thermal
on lock_nodes && lock_nodes
on hy450fix && load_fix
on oem_ro && oem_retry
until [ "$(getprop sys.boot_completed)" = "1" ]; do sleep 5; done
rm -f $CFG/mali_r38.tries   # boot completed: the GPU driver choice is good
apps
on privacy && privacy
oem_watch
on_ss_cool && ss_cool_loop &
LOG "applied v1.3: mmcblk0=$(stat -c %a /dev/block/mmcblk0) qw=$(getprop init.svc.qw) systemmix=$(getprop init.svc.systemmix) dbgserver=$(getprop init.svc.dbgserver) fw=$(iptables -w -C INPUT -j HY450_IN 2>/dev/null && echo on || echo off) casting_remote=$(on casting_remote && echo open || echo blocked) cpu_max=$(cat /sys/devices/system/cpu/cpufreq/policy0/scaling_max_freq) trip1=$(cat /sys/class/thermal/thermal_zone0/trip_point_1_temp) nodes=$(stat -c %a /dev/hidtvreg 2>/dev/null) hy450fix=$(grep -q '^hy450fix ' /proc/modules && echo loaded || echo off)"

# Re-assert every 60 s (driver resume / suspend or netd may reset things). Cheap: a few sysfs reads.
while true; do
  sleep 60
  pidof qw >/dev/null 2>&1 && setprop ctl.stop qw
  pidof systemmixservice >/dev/null 2>&1 && setprop ctl.stop systemmix
  case "$(getprop init.svc.dbgserver)" in running|restarting) setprop ctl.stop dbgserver;; esac
  fix_accel; fw_ok || { LOG "firewall incomplete, rebuilding"; fw_setup; }; fw_hook
  on oem_ro && oem_retry
  on no_thermal || thermal
done
