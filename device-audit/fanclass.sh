ls -la /sys/class/fans/ 2>&1
for d in /sys/class/fans/*; do
  echo "== $d -> $(readlink $d)"; ls -la $d/ 2>&1
  for f in $d/*; do [ -f "$f" ] && echo "   $(basename $f) [$(stat -c %a $f)] = $(cat $f 2>&1 | head -c 200 | tr '\n' ' ')"; done
done
ls -la /sys/class | grep -iE 'fan|pwm'
