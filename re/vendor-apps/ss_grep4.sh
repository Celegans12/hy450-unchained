cd ~/ota-work/julyx/fwjadx
F=$(grep -rl "class PrjScreen" . | head -1); echo $F
grep -n "led_power\|native\|static.*get_led\|loadLibrary" $F | head -20
echo ==== PWM 935-960
sed -n '935,960p' services/sources/com/android/server/policy/PhoneWindowManager.java
echo ==== PWM 4625-4645
sed -n '4625,4645p' services/sources/com/android/server/policy/PhoneWindowManager.java
echo ==== led_power callers
grep -rn "set_led_power" --include=*.java . | grep -v "native" | head -20
