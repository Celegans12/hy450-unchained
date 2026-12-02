#!/bin/bash
# Find the vmlinux of the running build and list embedded source paths of the vendor drivers.
echo "== candidate vmlinux files"
find ~/ota-work ~/kbuild -maxdepth 4 -type f \( -name 'vmlinux*' -o -name '*.elf' \) -size +5M 2>/dev/null | while read f; do
  echo "$f $(stat -c %s "$f") $(strings -n 20 "$f" | grep -m1 'Linux version')"; done
