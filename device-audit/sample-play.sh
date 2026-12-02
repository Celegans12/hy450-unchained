#!/system/bin/sh
# Play the HEVC and VP9 sample clips in TvdVideo, report decoder and hy450fix log. Deletes the clips.
input keyevent KEYCODE_WAKEUP; sleep 2
for f in bbb_hevc.mp4 bbb_vp9.webm; do
  logcat -c
  case $f in *.webm) t=video/webm;; *) t=video/mp4;; esac
  am start -a android.intent.action.VIEW -d file:///sdcard/Movies/$f -t $t -p com.softwinner.TvdVideo 2>&1 | tail -1
  sleep 20
  echo "== $f decoder:"; logcat -d | grep -oE "makeComponentInstance\([^)]*\)|OMX\.[A-Za-z0-9_.]+decoder[A-Za-z0-9_.]*|c2\.[a-z0-9.]+" | sort -u | head -5
  logcat -d | grep -iE "error|fail" | grep -iE "omx|codec|cedar|vdecoder|vp9|hevc" | tail -3
  input keyevent KEYCODE_HOME; sleep 3
done
rm -f /sdcard/Movies/bbb_hevc.mp4 /sdcard/Movies/bbb_vp9.webm
echo "== hy450fix log"
grep -E "^cedar_go|^cedar mmap|^hidtvreg|^demux|^memremap" /proc/hy450fix
grep -c "^cedar_go" /proc/hy450fix
echo "temp=$(cat /sys/class/thermal/thermal_zone0/temp)"
