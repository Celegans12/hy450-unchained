#!/bin/bash
curl -fsSL "https://android.googlesource.com/kernel/common/+refs?format=TEXT" | grep -oE 'refs/heads/android(17|18)[^ ]*' | sort -u | head -20
for b in android-mainline android17-6.18; do
  v=$(curl -fsSL "https://android.googlesource.com/kernel/common/+/refs/heads/$b/Makefile?format=TEXT" | base64 -d | head -6 | awk '/^VERSION/{a=$3} /^PATCHLEVEL/{b=$3} /^SUBLEVEL/{c=$3} /^EXTRAVERSION/{d=$3} END{print a"."b"."c d}')
  echo "$b -> $v"
done
cd ~/build/h713; grep -rniE '(linux|kernel|mainline)[ -]?(6\.19|6\.2[0-9]|7\.[0-9]+)\b' ROADMAP.md STATUS.md TODO.md README.md mainline/README.md docs/kernel-patches.md 2>/dev/null | cut -c1-200 | head -10
