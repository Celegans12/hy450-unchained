#!/system/bin/sh
# Live test: read-only bind of /oem over itself + writable audio_config.ini on top.
mount --bind /oem /oem && mount -o remount,bind,ro /oem && echo "ro-bind ok"
mount --bind /data/vendor/hy450/audio_config.ini /oem/audio_config.ini && echo "audio bind ok"
grep " /oem" /proc/mounts | cut -d' ' -f2,3,4 | cut -d, -f1
echo "== write test"; touch /oem/x 2>&1; rm -f /oem/x 2>/dev/null; mkdir /oem/etc/init 2>&1
echo "== audio file writable?"; touch /oem/audio_config.ini && echo "audio_config.ini writable"
echo "== as an app would see it (uid 10050)"; su 10050 -c 'touch /oem/y' 2>&1
