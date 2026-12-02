#!/bin/bash
for V in ~/ota-work/apctv/vmlinux ~/ota-work/apctv/vmx/vmlinux; do
  echo "== $V"; file "$V"; readelf -S -W "$V" 2>&1 | grep -E "debug|symtab|strtab|\.text|Section Headers" | head -20
done
ls -la ~/ota-work/apctv | head -30
