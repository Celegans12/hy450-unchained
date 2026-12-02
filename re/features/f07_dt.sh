#!/bin/bash
D=~/ota-work/dt/sunxi.dts
grep -n -E "^\s*[a-zA-Z0-9_,@-]+ \{|^\s*[a-z_-]+@[0-9a-f]+ \{" $D | grep -i -E "owa|spdif|cec|codec|usb|ehci|ohci|led|motor|prj|stk|gsensor|cir|standby|gmac|fan|camera|hdmi|i2s|daudio|sound|ahub|dmic|tv|keyboard|lradc|pwm|gpio|twi|i2c|addr|wlan|bt|rtc" | head -120
echo ----
grep -n -i -E "status = \"(okay|disabled)\"" $D | wc -l
