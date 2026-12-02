#!/system/bin/sh
# Guard 2.1 checks. Keystone: one corner 1 % for 3 s, then back to 0 (stock state).
echo "== keystone before: $(for k in lbx lby ltx lty rtx rty rbx rby; do echo -n "$k=$(getprop persist.display.keystone_$k) "; done)"
service call SurfaceFlinger 1050 f 0 f 0 f 0.01 f 0 f 0 f 0 f 0 f 0 >/dev/null; sleep 2
echo "after 1050 (ltx=0.01): ltx=$(getprop persist.display.keystone_ltx) lby=$(getprop persist.display.keystone_lby)"
sleep 2; service call SurfaceFlinger 1050 f 0 f 0 f 0 f 0 f 0 f 0 f 0 f 0 >/dev/null; sleep 2
echo "after reset: ltx=$(getprop persist.display.keystone_ltx)"
echo "== picture/sound screen"
input keyevent KEYCODE_WAKEUP
am start -n org.hy450.guard/.PictureSoundActivity >/dev/null 2>&1; sleep 4
uiautomator dump /sdcard/gui.xml >/dev/null 2>&1
grep -oE 'text="[^"]+"' /sdcard/gui.xml | sed 's/text=//' | tr '\n' ' ' | cut -c1-900; echo
logcat -d -s HY450Guard:E | tail -5
input keyevent KEYCODE_HOME; rm -f /sdcard/gui.xml
echo "== sleep timer"
am start -n org.hy450.guard/.MainActivity >/dev/null 2>&1; sleep 3
dumpsys alarm | grep -c "org.hy450.guard" | sed 's/^/guard alarms before: /'
input keyevent KEYCODE_HOME
