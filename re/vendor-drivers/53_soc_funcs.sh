#!/bin/bash
# List DWARF functions (incl. inlined-only) per source file: 53_soc_funcs.sh path/file.c [more]
V=~/ota-work/apctv/vmx/vmlinux
. <project>/mods/kernel/env.sh
for f in "$@"; do
  echo "=== $f"
  gdb -q -batch -nx -ex "set width 0" -ex "info functions ." $V 2>/dev/null \
   | awk -v f="/$f:" 'index($0,"File ")==1{on=index($0,f)>0;next} on' | sort -n
done
