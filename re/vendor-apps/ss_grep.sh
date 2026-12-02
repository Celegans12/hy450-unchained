cd ~/ota-work
grep -rln "screenoff" julyx/fwjadx vapps/jadx/ScreenSaverQZ 2>/dev/null | head
echo ===
grep -rn "screenoff\|screen_off\|ScreenOff" julyx/fwjadx --include=*.java 2>/dev/null | grep -v "SCREEN_OFF\b" | head -40
echo === saver
grep -rn "persist\.\|SystemProperties\|sendBroadcast\|/sys/\|PrjScreen\|tvserver\|setProperty\|goToSleep\|fan\|lamp\|backlight" vapps/jadx/ScreenSaverQZ/sources/com/htc 2>/dev/null | head -40
