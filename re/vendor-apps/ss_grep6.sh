cd ~/ota-work/julyx/fwjadx
sed -n '/public static void set_fan_power/,/^    }/p' framework/sources/android/os/PrjScreen.java
grep -n "LED_GPIO_PATH =\|LED_GPIO_PATH=" framework/sources/android/os/PrjScreen.java
