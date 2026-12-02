#!/bin/bash
D=~/ota-work/dt/sunxi.dts
grep -n -iE "kxtj|lsm6|icm42|stk8|gsensor|prj343|compatible = \"allwinner,sunxi-(dump|bootevent|sysinfo)|rtc@|watchdog@|nsi|wakeup-source" $D | head -40
