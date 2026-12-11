#!/bin/bash
# Find which soong ninja file holds the compile statement of hwcontext_v4l2request.c (read-only).
cd "$HOME/aosp17/out/soong" || exit 1
ls -la *.ninja | head -n 20
F=$(grep -l "hwcontext_v4l2request.c" ./*.ninja ./*/*.ninja 2>/dev/null | head -n 3)
echo "files: $F"
for f in $F; do
  L=$(grep -n -m 1 "hwcontext_v4l2request.c" "$f" | cut -d: -f1)
  echo "== $f line $L"
  sed -n "$((L-2)),$((L+10))p" "$f" | cut -c1-300
done
