echo "== banner (connect locally, send nothing, 2 s)"; (timeout 2 nc 127.0.0.1 14035 2>&1 | head -c 300 | od -c | head -5) || true
echo "== which audio libs mention a server/port"
for f in /vendor/lib/hw/audio*.so /vendor/lib/libaudio*.so /vendor/lib/hw/*audio*.so; do
  [ -f "$f" ] || continue
  hits=$(strings -n 5 $f | grep -iE '14035|listen|bind|socket|server|tcp|telnet|debug.*port|tool' | sort -u | head -8 | tr '\n' ';')
  [ -n "$hits" ] && echo "$(basename $f): $hits"
done
echo "== audio props"; getprop | grep -iE 'audio.*(debug|tool|tune|port)|tuning' | head
