#!/bin/bash
# HDMI direct path, live test on a running build-2d device (host side, over adb). Nothing here writes a partition:
# the composer is bind-mounted (gone at reboot), the app is installed as an update in /data (removed with off).
#   bash hd-live.sh push|on|off|status [adb-serial]      (default serial <projector-ip>:5555)
# on/off restart the composer with the framework stopped and the audio HAL restarted before audioserver comes back
# (the order of re/newos/193_restart_framework.sh), so SurfaceFlinger never sees its composer die under it.
set -e
CMD=${1:-status}
D=${2:-<projector-ip>:5555}
OUT=${OUT:-$HOME/aosp17/out/target/product/hy450m}
HWC=$OUT/apex/com.android.hardware.graphics.composer.drm_hwcomposer/bin/hw/android.hardware.composer.hwc3-service.drm
APK=$OUT/system/system_ext/priv-app/HY450Hdmi/HY450Hdmi.apk
A="adb -s $D"
sh_root() { $A shell "su 0 sh -c '$1'"; }

wait_boot() {
  sleep 5
  for i in $(seq 1 30); do
    adb connect $D >/dev/null 2>&1 || true
    [ "$($A shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ] && break
    sleep 4
  done
  $A shell 'echo boot_completed=$(getprop sys.boot_completed) audio_outputs=$(dumpsys media.audio_flinger | grep -c "Output thread")'
}

# stop framework, (un)bind the composer, restart it, audio HAL first, then the framework
restart_stack() {
  sh_root "stop
B=/apex/com.android.hardware.graphics.composer/bin/hw/android.hardware.composer.hwc3-service.drm
$1
stop vendor.hwcomposer-3; start vendor.hwcomposer-3
stop vendor.audio-rpi; stop vendor.audio-effect-rpi
start vendor.audio-effect-rpi; start vendor.audio-rpi
sleep 2
start"
  wait_boot
}

case $CMD in
push)
  sha256sum $HWC $APK
  $A shell mkdir -p /data/local/tmp/hd
  if $A shell "grep -q bin/hw/android.hardware.composer.hwc3-service.drm /proc/mounts"; then
    echo "a composer binary is bind-mounted: run off first"; exit 1
  fi
  $A push $HWC /data/local/tmp/hd/hwc3
  $A push $APK /data/local/tmp/hd/HY450Hdmi.apk
  ;;
on)
  restart_stack 'chmod 755 /data/local/tmp/hd/hwc3; chcon $(stat -c %C $B) /data/local/tmp/hd/hwc3; mount --bind /data/local/tmp/hd/hwc3 $B'
  $A shell pm install -r /data/local/tmp/hd/HY450Hdmi.apk
  $A shell 'cmd audio set-volume 3 1 >/dev/null 2>&1 || true'
  ;;
off)
  $A shell pm uninstall-system-updates org.hy450.hdmi || true
  restart_stack 'umount -l $B'
  ;;
status)
  $A shell 'grep hwc3 /proc/mounts; echo direct=$(getprop persist.sys.hy450.hdmi.direct) hdmi_ring=$(getprop vendor.hwc.hdmi_ring) overlay=$(getprop vendor.hwc.use_overlay_planes); pm path org.hy450.hdmi'
  sh_root 'dmesg | grep -i -E "afbd|hdmirx|descriptor|release:|V8:" | tail -20'
  $A logcat -d -s HY450Hdmi drmhwc | grep -i -E "direct|ring|refused" | tail -20
  ;;
*) echo "usage: $0 push|on|off|status [serial]"; exit 1 ;;
esac
