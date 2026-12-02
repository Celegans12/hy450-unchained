#!/bin/bash
# Find <linux/...> includes used by kbase that neither our 6.18 tree nor the work copy has; fetch them from the
# Rockchip tree via the sparse checkout, copy into work/include.
set -e
B=~/build/h713/kbase-g29p1; K=$(ls -d ~/build/h713/mainline/build/linux-6.18.38-* | head -1)
cd $B/work
need=$(grep -rhoE '#include <linux/[a-z0-9_/]+\.h>' drivers | sed -E 's/#include <(.*)>/\1/' | sort -u | while read h; do
  [ -f $K/include/$h ] || [ -f include/$h ] || echo $h; done)
echo "missing: $need"
cd $B/rk
for h in $need; do git sparse-checkout add --no-cone /include/$h 2>/dev/null || true; done
git sparse-checkout add --no-cone '/include/linux/*bifrost*' '/include/linux/mali*' '/include/soc/rockchip/*' 2>/dev/null || true
for h in $need; do [ -f include/$h ] && { mkdir -p $B/work/include/$(dirname $h); cp include/$h $B/work/include/$h; echo "got $h"; } || echo "NOT IN ROCKCHIP TREE: $h"; done
ls include/linux | head -40
