#!/system/bin/sh
# Apply the limits now (same as the module does at boot), then check video still works.
cp /data/local/tmp/hy450fix.limits /data/adb/hy450/hy450fix.limits; chmod 600 /data/adb/hy450/hy450fix.limits
while read -r l; do case "$l" in ''|\#*) ;; *) echo "$l" > /proc/hy450fix ;; esac; done < /data/adb/hy450/hy450fix.limits
head -1 /proc/hy450fix; grep "^target cedar " /proc/hy450fix
input keyevent KEYCODE_WAKEUP; sleep 1
echo "== HEVC playback with enforcement"; logcat -c
am start -a android.intent.action.VIEW -d file:///sdcard/Movies/bbb_hevc.mp4 -t video/mp4 -p com.softwinner.TvdVideo 2>&1 | tail -1
sleep 15; logcat -d | grep -cE "H265DecoderInit"; input keyevent KEYCODE_HOME; sleep 2
echo "== H.264 encode with enforcement"; screenrecord --time-limit 4 /sdcard/Movies/enc.mp4; ls -l /sdcard/Movies/enc.mp4
rm -f /sdcard/Movies/enc.mp4 /sdcard/Movies/bbb_hevc.mp4
echo "== denials (should be none)"; grep DENIED /proc/hy450fix; dmesg | grep "hy450fix: denied" | tail -3
grep "^cedar mmap" /proc/hy450fix
