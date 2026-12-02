#!/bin/bash
# Retry a TPU allocation with nothing else running; give up after 180 s per type. Stops whatever it gets.
C=~/.local/bin/colab
for t in v6e1 v5e1; do
  echo "################ $t ($(date +%T))"
  if timeout 180 $C new -s tpu-$t --tpu $t 2>&1 | tail -3; then :; fi
  if $C sessions 2>&1 | grep -q "tpu-$t"; then
    printf '%s\n' '%%bash' 'nproc; free -g | head -2; df -h / | tail -1; lscpu | grep -E "Model name|Thread|Core"; ls /dev | grep -iE "accel|vfio" | head -3' | $C exec -s tpu-$t 2>&1 | tail -10
    $C usage 2>&1 | grep rate
    $C stop -s tpu-$t 2>&1 | tail -1
  else
    echo "no $t allocated within 180 s"
  fi
done
pkill -f "colab new" 2>/dev/null
echo "== final"; $C sessions 2>&1; $C usage 2>&1 | grep -E 'rate|balance'
