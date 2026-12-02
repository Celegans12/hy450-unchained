#!/bin/bash
D=~/ota-work/dt/sunxi.dts
grep -n -i -E "leds|gpio-leds|pwr-r|status-g|led3|led4|backlight" $D | head
sed -n '/gpio_para {/,/};/p' $D | head -40
grep -n -B2 -A12 "mic\b\|dmic\|lineout\|spk_used" $D | grep -E "{|status|mic|lineout" | head
