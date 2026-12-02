#!/bin/bash
# Show the text header of the self-extracting scripts (read only, never executed).
cd ~/tools/dl/yukawa
for v in 20241217 20251218; do
  f=x-$v/extract-yukawa_devices-$v.sh
  echo "== $f"; grep -an -m3 -E '^(exit|__ARCHIVE|tail|sed -n|dd )' $f
  head -c 20000 $f | grep -av '^\s*#\?\s*$' | grep -aE 'tail|tar|dd |exit|ARCHIVE|lines|skip|offset' | head -20
done
