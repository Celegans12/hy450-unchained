#!/bin/bash
for t in "$HOME"/build/h713/mainline/build/linux-6.18.38-*/; do
  echo "$(basename "$t" | cut -c1-24) $(stat -c %y "$t/vmlinux" 2>/dev/null | cut -c1-19) $(grep -h UTS_VERSION "$t"/include/generated/utsversion.h "$t"/include/generated/compile.h 2>/dev/null | head -n 1)"
done
