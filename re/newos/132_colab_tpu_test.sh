#!/bin/bash
# Check the host CPU/RAM/disk and unit price of the v6e-1 and v5e-1 TPU runtimes (CPU side only), stop each at once.
C=~/.local/bin/colab
for t in v6e1 v5e1; do
  echo "################ $t"
  $C new -s tpu-$t --tpu $t 2>&1 | tail -3
  $C status -s tpu-$t 2>&1 | tail -2
  printf '%s\n' '%%bash' 'nproc; free -g | head -2; df -h / | tail -1; lscpu | grep -E "Model name|Thread|Core|Socket"' | $C exec -s tpu-$t 2>&1 | tail -10
  $C usage 2>&1 | grep -E 'rate|balance'
  $C stop -s tpu-$t 2>&1 | tail -1
done
$C usage 2>&1 | grep rate
