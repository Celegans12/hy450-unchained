#!/system/bin/sh
# Device (root): replace the bind-mounted test composer with /data/local/tmp/hd/hwc3.new (2026-12-11).
# Framework stopped around it, audio HAL restarted before the framework, as hd_on_device.sh.
B=/apex/com.android.hardware.graphics.composer/bin/hw/android.hardware.composer.hwc3-service.drm
N=/data/local/tmp/hd/hwc3.new; H=/data/local/tmp/hd/hwc3
[ -f $N ] || { echo "no $N"; exit 1; }
stop
grep -q "bin/hw/android.hardware.composer.hwc3-service.drm" /proc/mounts && umount -l $B
stop vendor.hwcomposer-3
mv -f $N $H; chmod 755 $H; chcon $(stat -c %C $B) $H
mount --bind $H $B
start vendor.hwcomposer-3
stop vendor.audio-rpi; stop vendor.audio-effect-rpi
start vendor.audio-effect-rpi; start vendor.audio-rpi
sleep 2
start
echo "swapped: $(sha256sum $B | cut -c1-16) mounts=$(grep -c hwc3 /proc/mounts)"
