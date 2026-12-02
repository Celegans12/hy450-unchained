#!/bin/bash
# Print the rpi5 device files we adapt for the HY450 (read-only)
cd ~/aosp17/device/brcm/rpi5 || exit 1
for f in "$@"; do echo "=== $f"; cat "$f"; done
