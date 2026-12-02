#!/system/bin/sh
grep " /oem" /proc/mounts | cut -c1-90
logcat -d -s HY450Hardening:* | grep -iE "audio|oem"
sh /data/local/tmp/volume-test.sh
echo "== saved values"; grep -E "^speaker_volume" /oem/audio_config.ini /data/vendor/hy450/audio_config.ini
echo "== /oem write test"; touch /oem/x 2>&1; rm -f /oem/x 2>/dev/null
ls -la /data/vendor/hy450/ /data/vendor/tvconfig/ | grep -i audio
