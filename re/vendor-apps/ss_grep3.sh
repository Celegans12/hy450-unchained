cd ~/ota-work/julyx/fwjadx/services/sources/com/android/server
sed -n '1900,1975p' power/PowerManagerService.java
echo ==== PWM
grep -n "screenoff\|screen_saver\|screensaver\|ScreenSaver\|sys.screen\|lcd_\|panel_power\|prj_power\|setPanel\|BACKLIGHT" policy/PhoneWindowManager.java | head -30
