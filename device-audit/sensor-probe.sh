echo "== sensorservice: sensors + active connections"
dumpsys sensorservice 2>/dev/null | sed -n '1,/Previous Registrations/p' | grep -vE '^\s*$' | head -60
echo "== input devices"
for i in /sys/class/input/input*; do n=$(cat $i/name 2>/dev/null); echo "$(basename $i): $n"; done
for i in /sys/class/input/input*; do case "$(cat $i/name 2>/dev/null)" in *[Aa]cc*|*stk*|*sc7a*|*gsensor*|*prj*) echo "-- $i ($(cat $i/name))"; ls -l $i/ | grep -vE 'power|subsystem|uevent|capabilities|id$'; for f in enable delay poll_delay odr rate sampling_frequency; do [ -e $i/$f ] && echo "   $f=$(cat $i/$f 2>&1)"; [ -e $i/device/$f ] && echo "   device/$f=$(cat $i/device/$f 2>&1)"; done;; esac; done
echo "== prj343x platform device"; ls -l /sys/devices/platform/prj343x/ 2>&1 | head -30
for f in /sys/devices/platform/prj343x/*; do [ -f "$f" ] && [ -r "$f" ] && echo "   $(basename $f) [$(stat -c %a $f)] = $(head -c 150 $f 2>&1 | tr '\n' ' ')"; done
echo "== sensor-related props"; getprop | grep -iE 'sensor|anti_shake|tpryauto|gsensor|vafocus|obstacle' | head -20
