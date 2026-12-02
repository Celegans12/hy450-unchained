#!/bin/bash
# HY450 board facts from the stock device tree and vendor files (read-only).
D=~/ota-work/dt/sunxi.dts
node() { awk -v pat="$1" '$0 ~ pat && /\{$/ {f=1} f{print} f && /^\t\t};/ {exit}' $D | grep -v "^\s*$" | head -${2:-40}; }
echo "== tvtop";        node "tvtop@" 60 | grep -iE "panel|bl_en|gpio|status|power"
echo "== motor";        node "motor" 25
echo "== stk / accel";  grep -n -B2 -A8 "stk,stk83xx\|stk8ba" $D | head -30
echo "== kxtj3/lsm";    grep -n -E "kxtj3|kxttj3|lsm6ds" $D | head
echo "== hdmirx / port map"; grep -n -iE "hdmi.*port|port_map|portmap|hdmirx" $D | head -20
echo "== ir / power key / standby"; grep -n -iE "cir_param|ir_power_key|power-gpio|power_key|standby_param|led_red|led_blue|led" $D | head -20
echo "== wlan"; grep -n -iE "wlan|wifi|rfkill|aic" $D | head -15
echo "== pwm nodes"; grep -n -E "pwm[0-9]+@|pwm@" $D | head -20
echo "== display firmware files"
for d in ~/ota-work/tree/july/vendor/etc/display ~/ota-work/tree/july/vendor/etc/display/mips; do ls -la $d 2>/dev/null; done
find ~/ota-work/tree/july/vendor -iname "display*.bin" -o -iname "panel_config.ini" 2>/dev/null | head
