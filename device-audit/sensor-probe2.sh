echo "== active sensor connections"
dumpsys sensorservice 2>/dev/null | sed -n '/Active sensors/,/Socket Buffer/p' | head -15
dumpsys sensorservice 2>/dev/null | grep -A12 -iE 'active connections|Connection Number' | head -30
echo "== stk83xx control attributes"
D=/sys/class/input/input3/stk83xx
ls -l $D/
for f in $D/*; do [ -f "$f" ] && [ -r "$f" ] && echo "   $(basename $f) [$(stat -c '%a %U:%G' $f)] = $(head -c 120 $f 2>&1 | tr '\n' ' ')"; done
echo "== i2c device 1-0018"; ls -l /sys/class/input/input3/device/ 2>&1 | head -30
