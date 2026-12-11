#!/bin/bash
# Is the other session's build 2c still running?
date
for f in "$HOME"/build/h713/build2c-*.log; do
  echo "== $f ($(stat -c %y "$f"))"
  tail -n 5 "$f"
done
echo "== build processes"
pgrep -fa 'soong_ui|ninja|kati' | head -n 5 || true
