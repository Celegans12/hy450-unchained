P=$(pidof android.hardware.audio.service)
echo "pid $P"
for lib in $(awk '{print $6}' /proc/$P/maps | grep -E '\.so$' | sort -u | grep -E '^/vendor|^/odm'); do
  s=$(strings -n 3 $lib | grep -cE '^ ?>>> ?$|^>>> $')
  l=$(strings -n 4 $lib | grep -ciE 'listen|accept|bind')
  [ "$s" != "0" ] && echo "PROMPT in $lib (listen-ish strings: $l)"
done
echo "== threads of the audio service"; ls /proc/$P/task | while read t; do echo "$t $(cat /proc/$P/task/$t/comm)"; done | head -40
