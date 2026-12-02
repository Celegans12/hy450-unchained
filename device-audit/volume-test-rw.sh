#!/system/bin/sh
# A/B test: same volume steps with /oem temporarily writable, then back to read-only.
mount -o remount,rw /oem && echo "/oem now rw"
cp /oem/audio_config.ini /data/local/tmp/audio_config.oem.bak
sh /data/local/tmp/volume-test.sh
echo "== /oem copy after test:"; grep -E "^speaker_volume|^volume_index" /oem/audio_config.ini; ls -l /oem/audio_config.ini
mount -o remount,ro /oem && echo "/oem back to ro"; grep " /oem " /proc/mounts | cut -d' ' -f4 | cut -d, -f1
