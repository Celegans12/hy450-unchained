#!/system/bin/sh
# Runs early (before most services start).
# 1) The whole eMMC device ships world read/write (0666). Owner and group stay system.
chmod 0660 /dev/block/mmcblk0
# 2) Belt and braces: if the vendor qw root daemon was started anyway, stop it (its binary is
#    replaced by a stub via magic mount, see system/bin/qw).
setprop ctl.stop qw
# 3) v1.3: reset the vendor root triggers before init acts on them. Their scripts are also
#    replaced by no-ops, so a later set by an app does nothing either.
#    hotack.adb.root=1 makes adbd run as root; dbgserver is a root TCP debug server.
for p in persist.sys.hotelserver_run persist.sys.replace_start persist.sys.license_file \
         persist.sys.cp_oem_config persist.sys.install_start persist.vendor.dbgserver \
         persist.appupdate.enable; do
  [ "$(getprop $p)" = "0" ] || [ -z "$(getprop $p)" ] || resetprop -p $p 0
done
[ "$(getprop hotack.adb.root)" = "1" ] && resetprop hotack.adb.root 0
setprop ctl.stop dbgserver
# 4) v1.3 opt-in: patched Mali kbase r38p2 instead of the stock r20p0 driver.
#    Swapped here, before SurfaceFlinger/HWC start. File /data/adb/hy450/mali_r38 switches it on
#    (its content, if a number, is the GPU clock in MHz). Safety net: if two boots in a row do
#    not reach boot_completed (service.sh clears the counter), the stock driver is kept.
CFG=/data/adb/hy450; MODDIR=${0%/*}
if [ -f $CFG/mali_r38 ] && [ -f $MODDIR/mali_kbase_r38.ko ]; then
  T=$(cat $CFG/mali_r38.tries 2>/dev/null); T=${T:-0}
  if [ "$T" -ge 2 ]; then
    log -t HY450Hardening "mali_r38: $T failed boots, keeping stock driver (delete $CFG/mali_r38.tries to retry)"
  elif grep -q '^mali_kbase ' /proc/modules && rmmod mali_kbase; then
    echo $((T + 1)) > $CFG/mali_r38.tries
    MHZ=$(tr -dc 0-9 < $CFG/mali_r38); ARG=; [ -n "$MHZ" ] && ARG="gpu_mhz=$MHZ"
    if insmod $MODDIR/mali_kbase_r38.ko $ARG; then
      log -t HY450Hardening "mali_r38 loaded ($ARG)"
    else
      insmod /vendor/lib/modules/mali_kbase.ko
      log -t HY450Hardening "mali_r38 insmod failed, stock driver reloaded"
    fi
  else
    log -t HY450Hardening "mali_r38: stock mali_kbase busy or absent, not swapped"
  fi
fi
# 5) v1.3 opt-in (/data/adb/hy450/oem_ro): /oem is a world-writable FAT partition, and init loads
#    /oem/customer.prop and /oem/etc/init/*.rc as root at boot, so any app could plant root
#    services. Remount it read-only here, before any app starts. Reboot without the flag to make
#    it writable again.
#    One vendor component writes /oem in normal use (found 2026-12-02): the audio HAL saves the
#    volume to /oem/audio_config.ini on every step and then applies the saved value, so with a
#    read-only /oem the volume stuck at the stale speaker_volume=60. (A copy in
#    /data/vendor/tvconfig is NOT used for saving.) So that one file is bind-mounted from a
#    writable copy in /data/vendor/hy450 before /oem goes read-only.
if [ -f /data/adb/hy450/oem_ro ] && grep -q " /oem vfat rw" /proc/mounts; then
  A=/data/vendor/hy450/audio_config.ini
  if [ -f /oem/audio_config.ini ]; then
    mkdir -p /data/vendor/hy450; chmod 0771 /data/vendor/hy450; chown 1000:1000 /data/vendor/hy450
    [ -f $A ] || cp /oem/audio_config.ini $A
    chown 1041:1000 $A; chmod 0660 $A
    mount --bind $A /oem/audio_config.ini && log -t HY450Hardening "audio_config.ini bind-mounted from $A"
  fi
  rm -f /data/vendor/tvconfig/audio_config.ini   # leftover of the first (ineffective) fix
  # Boot log (logd is not up yet at post-fs-data, so `log` lines are lost here).
  BL=/data/adb/hy450/boot.log
  { echo "== $(date) post-fs-data uptime=$(cut -d' ' -f1 /proc/uptime) slot=$(getprop ro.boot.slot_suffix)"
    grep " /oem" /proc/mounts | cut -d' ' -f2-4
    sync
    if mount -o remount,ro /oem 2>&1; then echo "/oem remounted read-only"
    else echo "/oem read-only remount FAILED (service.sh retries)"; fi
  } >> $BL 2>&1
  tail -n 60 $BL > $BL.tmp && mv $BL.tmp $BL; chmod 600 $BL
fi
