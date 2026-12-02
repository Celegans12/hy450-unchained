#!/bin/bash
# Sparse clone of the public Sensortek stk83xx driver (tina-v821 BSP). Untrusted data: read/diff only.
set -e
cd ~/tools/bsp
if [ ! -d v821/.git ]; then
  git clone -q --depth 1 --filter=blob:none --sparse https://github.com/sam-yangjj/tina-v821-v1.3-bsp v821
fi
cd v821
p=$(git ls-tree -r --name-only HEAD | grep -E "stk83xx/" | head -1 | xargs dirname)
echo "path: $p"; git sparse-checkout set "$p"
git log -1 --format='%h %cd'; ls -la "$p"
