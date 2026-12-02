#!/system/bin/sh
# Tap Guard's sleep-timer button: off -> 30 (check alarm) -> 60 -> 90 -> 120 -> off.
input keyevent KEYCODE_WAKEUP
am start -n org.hy450.guard/.MainActivity >/dev/null 2>&1; sleep 4
uiautomator dump /sdcard/gui.xml >/dev/null 2>&1
B=$(grep -oE 'text="Sleep timer[^"]*"[^>]*bounds="\[[0-9]+,[0-9]+\]\[[0-9]+,[0-9]+\]"' /sdcard/gui.xml | grep -oE '\[[0-9]+,[0-9]+\]\[[0-9]+,[0-9]+\]')
X=$(echo $B | sed -E 's/\[([0-9]+),([0-9]+)\]\[([0-9]+),([0-9]+)\]/\1 \3/' | awk '{print int(($1+$2)/2)}')
Y=$(echo $B | sed -E 's/\[([0-9]+),([0-9]+)\]\[([0-9]+),([0-9]+)\]/\2 \4/' | awk '{print int(($1+$2)/2)}')
echo "button bounds $B -> tap $X,$Y"
tap() { input tap $X $Y; sleep 1; uiautomator dump /sdcard/gui.xml >/dev/null 2>&1; grep -oE 'text="Sleep timer[^"]*"' /sdcard/gui.xml; }
tap; dumpsys alarm | grep -E "org.hy450.guard.SLEEP" | head -2
tap; tap; tap; tap
dumpsys alarm | grep -c "org.hy450.guard.SLEEP" | sed 's/^/sleep alarms after cycling to OFF: /'
logcat -d -s HY450Guard:I | grep -i "sleep timer" | tail -5
input keyevent KEYCODE_HOME; rm -f /sdcard/gui.xml
