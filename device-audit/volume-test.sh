#!/system/bin/sh
# Volume down x2, up x2; show what the audio HAL applies and what it saved.
logcat -c
for k in VOLUME_DOWN VOLUME_DOWN VOLUME_UP VOLUME_UP; do input keyevent KEYCODE_$k; sleep 1; done
sleep 1
logcat -d | grep -E "speaker_volume=|Set_Volume index|save_path_volume|Thal_Sound_VOLUME failed" | sed 's/^.*D //' | head -20
grep -E "^speaker_volume|^volume_index" /data/vendor/tvconfig/audio_config.ini
ls -l /data/vendor/tvconfig/audio_config.ini
