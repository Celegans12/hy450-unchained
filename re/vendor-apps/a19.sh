#!/bin/bash
cd ~/ota-work/vapps/apk/tpjz_allwinner/lib/arm
strings -n 5 libduRYXtp.so | grep -iE "motor|/sys/|/dev/|video|tty|focus" | head -20
cd <project>/re/vendor-apps/src/vafocus
grep -n "motor_ctrl\|\"[0-9]\{3,4\}\"\|/sys/\|/dev/tty" *.java | head -20
