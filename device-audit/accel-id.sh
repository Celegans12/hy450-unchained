#!/system/bin/sh
# Read-only: accelerometer chip info from the vendor stk83xx driver and the kernel log.
for f in $(find /sys/devices -name chipinfo 2>/dev/null); do echo "$f"; cat "$f"; done
dmesg | grep -iE "stkAccel.*PID|cjs.*pid|stk8|chip" | head -8
