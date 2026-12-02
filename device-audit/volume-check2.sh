#!/system/bin/sh
# Read-only: where does the audio HAL save/read volume?
ls -l /vendor/lib/hw/ | grep -i audio
for f in /vendor/lib/hw/audio.primary.*.so /vendor/lib/libaudio*.so /vendor/lib/*thal*.so; do
  [ -f "$f" ] || continue
  strings $f | grep -iE "audio_config|\.ini|/oem|/data/vendor|/data/|save_path_volume|Set_Volume|path_volume|persist\.|volume" | sort -u | head -40 | sed "s|^|$(basename $f): |"
done
echo "== /oem/audio_config.ini"; cat /oem/audio_config.ini
echo "== /data/vendor audio files"; ls -la /data/vendor/audio* /data/vendor/*audio* 2>/dev/null | head
logcat -d -b all 2>/dev/null | grep -iE "audio_hw|thal|audio_config" | grep -iE "fail|error|open|read-only|EROFS|save" | tail -15
