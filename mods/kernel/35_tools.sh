#!/bin/bash
# Build small static ARM test tools into mods/kernel/out/.
. <project>/mods/kernel/env.sh
mkdir -p $KB/tools-out
for t in mmaptest memchurn; do
  ${CROSS_COMPILE}gcc -static -O2 -o $KB/tools-out/$t <project>/mods/kernel/tools/$t.c || exit 1
  file $KB/tools-out/$t | cut -c1-90
  cp $KB/tools-out/$t <project>/mods/kernel/out/$t
done
