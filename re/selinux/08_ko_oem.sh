#!/bin/bash
cd ~/ota-work/tree/july/vendor/lib/modules
for f in *.ko; do s=$(strings -a $f | grep -E "^/oem|/oem/" ); [ -n "$s" ] && echo "$f: $s"; done
ls ~/ota-work/ 2>/dev/null | head -30
