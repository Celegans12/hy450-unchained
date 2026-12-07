#!/bin/bash
# Keystone live test helper for the HY450 running our Android 17 (adb over Wi-Fi, root).
# Nothing here writes a partition: the patched SurfaceFlinger is bind-mounted from /data/local/tmp
# (in memory; a reboot or `restore-sf` undoes it), corners go through transaction 1050.
#
#   keystone-live.sh install-sf <path/to/system/bin/surfaceflinger>   bind-mount the patched binary, restart the framework
#   keystone-live.sh restore-sf                                        undo the bind mount, restart the framework
#   keystone-live.sh set LBx LBy LTx LTy RTx RTy RBx RBy               live corners (fractions, e.g. 0 0 0.1 0 0.1 0 0 0)
#   keystone-live.sh off | get                                         all zero / read back (transaction 1051)
#   keystone-live.sh pattern                                           open the keystone screen (needs the app)
#   keystone-live.sh comp                                              composition type per layer (CLIENT while keystone is on)
#   keystone-live.sh perf [seconds]                                    RenderEngine time per GPU-composed frame (atrace gfx)
#   keystone-live.sh accel [n]                                         raw accelerometer samples (axis-map measurement)
#
# ADB=... selects the adb binary/target, e.g. ADB="adb -s <projector-ip>:5555".
set -e
ADB=${ADB:-adb}
sh() { $ADB shell "$@"; }

case "$1" in
install-sf)
  [ -f "$2" ] || { echo "usage: $0 install-sf <surfaceflinger binary>"; exit 1; }
  $ADB root >/dev/null; sleep 1
  $ADB push "$2" /data/local/tmp/surfaceflinger.ks
  sh 'chmod 755 /data/local/tmp/surfaceflinger.ks &&
      chcon u:object_r:surfaceflinger_exec:s0 /data/local/tmp/surfaceflinger.ks &&
      (umount /system/bin/surfaceflinger 2>/dev/null; true) &&
      mount -o bind /data/local/tmp/surfaceflinger.ks /system/bin/surfaceflinger &&
      sha1sum /system/bin/surfaceflinger /data/local/tmp/surfaceflinger.ks && stop && start'
  echo "framework restarting; wait for sys.boot_completed / the launcher"
  ;;
restore-sf)
  sh 'umount /system/bin/surfaceflinger && stop && start'
  ;;
set)
  shift
  [ $# -eq 8 ] || { echo "usage: $0 set LBx LBy LTx LTy RTx RTy RBx RBy"; exit 1; }
  args=""; for v in "$@"; do args="$args f $v"; done
  sh "su 0 service call SurfaceFlinger 1050 $args"
  ;;
off)
  sh 'su 0 service call SurfaceFlinger 1050 f 0 f 0 f 0 f 0 f 0 f 0 f 0 f 0'
  ;;
get)
  # Parcel reply: 8 floats as hex words.
  sh 'su 0 service call SurfaceFlinger 1051'
  ;;
pattern)
  sh 'am start -n org.hy450.keystone/.KeystoneActivity'
  ;;
comp)
  sh 'dumpsys SurfaceFlinger' | grep -E "Composition type|composition type|Display .* HWC layers|keystoneInsets|^ *[A-Za-z].*#[0-9]+ *$" | head -40
  sh 'dumpsys SurfaceFlinger' | grep -iE -A2 "HWC layers" | head -30
  ;;
perf)
  t=${2:-10}
  echo "recording ${t}s of atrace gfx; keep the UI moving (DPAD through Settings) or play a video"
  sh "atrace -t $t gfx view > /data/local/tmp/ks.atrace"
  $ADB pull /data/local/tmp/ks.atrace /tmp/ks.atrace >/dev/null
  awk -f "$(dirname "$0")/ks_atrace.awk" /tmp/ks.atrace
  ;;
accel)
  n=${2:-5}
  sh "for d in /sys/bus/iio/devices/iio:device*; do echo \"\$d: \$(cat \$d/name)\"; done"
  for i in $(seq $n); do
    sh 'for d in /sys/bus/iio/devices/iio:device*; do [ -f $d/in_accel_x_raw ] && echo "x=$(cat $d/in_accel_x_raw) y=$(cat $d/in_accel_y_raw) z=$(cat $d/in_accel_z_raw)"; done'
    sleep 0.5
  done
  ;;
*)
  sed -n '2,15p' "$0"; exit 1
  ;;
esac
