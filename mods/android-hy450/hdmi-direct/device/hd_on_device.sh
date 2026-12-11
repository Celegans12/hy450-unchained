#!/system/bin/sh
# Device side of hd-live.sh "on" (root, run from Windows adb because WSL has no adb, 2026-12-11):
# framework stopped -> bind-mount the new composer over the APEX binary -> restart composer -> audio HAL first
# -> framework start. Gone at reboot. Files pushed to /data/local/tmp/hd/ beforehand.
B=/apex/com.android.hardware.graphics.composer/bin/hw/android.hardware.composer.hwc3-service.drm
H=/data/local/tmp/hd/hwc3
grep -q "bin/hw/android.hardware.composer.hwc3-service.drm" /proc/mounts && { echo "already mounted - off first"; exit 1; }
[ -f $H ] || { echo "no $H"; exit 1; }
stop
chmod 755 $H
chcon $(stat -c %C $B) $H
mount --bind $H $B
stop vendor.hwcomposer-3; start vendor.hwcomposer-3
stop vendor.audio-rpi; stop vendor.audio-effect-rpi
start vendor.audio-effect-rpi; start vendor.audio-rpi
sleep 2
start
echo "restarted; mounted: $(grep -c hwc3 /proc/mounts)"
