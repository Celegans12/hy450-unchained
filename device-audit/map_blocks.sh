#!/bin/bash
# Map modified source blocks to file paths in each old ext4 image (read-only debugfs).
set -e
O=<project>/ota
for p in system vendor product; do
  img=$O/old/${p}_a.img
  echo "== $p: $(debugfs -R stats $img 2>/dev/null | grep -E 'Block size|Filesystem volume name' | tr '\n' ' ')"
  debugfs -c -f $O/analysis/$p.icheck $img 2>/dev/null | awk '$2 ~ /^[0-9]+$/ {print $2}' | sort -un > /tmp/$p.inodes
  echo "   inodes touched: $(wc -l < /tmp/$p.inodes)"
  { printf 'ncheck '; tr '\n' ' ' < /tmp/$p.inodes; echo; } > /tmp/$p.ncheck
  debugfs -c -f /tmp/$p.ncheck $img 2>/dev/null | awk 'NR>1 && $1 ~ /^[0-9]+$/ {print $2}' | sort -u > $O/analysis/$p.changed-files.txt
  echo "   files: $(wc -l < $O/analysis/$p.changed-files.txt)"
done
