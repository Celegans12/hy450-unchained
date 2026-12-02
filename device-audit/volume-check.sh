#!/system/bin/sh
# Read-only: why do volume steps not change the sound?
s() { echo; echo "===== $*"; }
s "audio HAL / tvserver processes: uid, groups, open devices"
for n in android.hardware.audio.service audioserver tvserver; do
  for p in $(pidof $n); do
    echo "$n pid=$p $(grep -E '^(Uid|Groups)' /proc/$p/status | tr '\t\n' '  ')"
    ls -l /proc/$p/fd 2>/dev/null | grep -oE '/dev/[^ ]+' | sort -u | tr '\n' ' '; echo
  done
done
s "node permissions now"; ls -l /dev/hidtvreg /dev/sunxi_memremap /dev/cpu_comm /dev/demux /dev/mcu_comm /dev/snd/* 2>&1 | head -20
s "audio volume model"
dumpsys audio | grep -iE "fixed|mUseFixedVolume|mFixedVolumeDevices|STREAM_MUSIC|Muted|Current:|Devices:|mHdmiCecSink|safe" | head -30
s "logcat: audio/volume/tvserver errors since boot"
logcat -d -b all 2>/dev/null | grep -iE "permission denied|EACCES|open.*fail|failed to open|cannot open" | grep -iE "dev/|hidtv|cpu_comm|mcu|demux|memremap|snd|audio|tvserver" | tail -25
s "logcat: volume handling in audio HAL / tvserver"
logcat -d -b all 2>/dev/null | grep -iE "setVolume|set_volume|master_volume|setMasterVolume|volume" | grep -viE "AudioService.*\bSTREAM_ALARM\b" | tail -30
s "hy450fix audit (hidtvreg / demux / memremap use?)"
grep -vE "^target|^#|^hy450fix" /proc/hy450fix | grep -vE "^cedar " | head -30
s "audio mixer controls"
tinymix 2>/dev/null | head -40 || ls /dev/snd
