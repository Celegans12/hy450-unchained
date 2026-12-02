#!/bin/bash
# Shallow clones of ST's public platform-independent drivers (headers used by the vendor lsm6dsr/lsm6dsv glue).
# Untrusted data: read/diff only, never build or run.
set -e
mkdir -p ~/tools/bsp && cd ~/tools/bsp
for r in lsm6dsr-pid lsm6dsv-pid; do
  [ -d $r/.git ] || git clone -q --depth 1 https://github.com/STMicroelectronics/$r $r
  (cd $r && echo "$r $(git log -1 --format='%h %cd' --date=short)" && ls)
done
