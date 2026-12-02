#!/bin/bash
for f in $(find ~/ota-work/kre ~/ota-work/kernel-old -maxdepth 2 -type f -size +5M 2>/dev/null | head -5); do
  echo "== $f"; strings -a "$f" | grep -E "/oem|gsensor_data|magic\.bin" | head -10
done
