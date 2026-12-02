#!/bin/bash
# Open-source kbase trees: release name + JM UK version + newest kernel API hints (raw header fetches only).
api(){ curl -fsSL -H 'Accept: application/vnd.github+json' "https://api.github.com/$1"; }
raw(){ curl -fsSL "https://raw.githubusercontent.com/$1"; }
uk(){ # repo branch path-to-bifrost
  local R=$1 B=$2 P=$3
  local rel=$(raw "$R/$B/$P/Kbuild" 2>/dev/null | grep -m1 -E 'MALI_RELEASE_NAME ?\?=' | sed 's/.*= *//')
  local h=$(raw "$R/$B/$P/jm/mali_kbase_jm_ioctl.h" 2>/dev/null || raw "$R/$B/$P/include/uapi/gpu/arm/bifrost/jm/mali_kbase_jm_ioctl.h" 2>/dev/null)
  [ -z "$h" ] && h=$(raw "$R/$B/include/uapi/gpu/arm/bifrost/jm/mali_kbase_jm_ioctl.h" 2>/dev/null)
  local mj=$(echo "$h" | grep -m1 -E 'define BASE_UK_VERSION_MAJOR' | awk '{print $3}'); local mn=$(echo "$h" | grep -m1 -E 'define BASE_UK_VERSION_MINOR' | awk '{print $3}')
  echo "$R@$B  $P  release=$rel  JM UK=$mj.$mn"
}
echo "== rockchip-linux/kernel branches"; api "repos/rockchip-linux/kernel/branches?per_page=100" | python3 -c 'import json,sys;print(" ".join(b["name"] for b in json.load(sys.stdin)))'
for b in develop-5.10 develop-6.1 develop-6.6 develop-6.12; do uk rockchip-linux/kernel $b drivers/gpu/arm/bifrost; done
echo "== LineageOS Amlogic gpu-modules (bifrost trees)"
api "repos/LineageOS/android_kernel_amlogic_gpu-modules/branches?per_page=50" | python3 -c 'import json,sys;print(" ".join(b["name"] for b in json.load(sys.stdin)))'
B=$(api repos/LineageOS/android_kernel_amlogic_gpu-modules | python3 -c 'import json,sys;print(json.load(sys.stdin)["default_branch"])')
api "repos/LineageOS/android_kernel_amlogic_gpu-modules/git/trees/$B?recursive=1" | python3 -c '
import json,sys
for e in json.load(sys.stdin).get("tree",[]):
  p=e["path"]
  if p.endswith("mali_kbase_jm_ioctl.h") or (p.count("/")<=3 and p.endswith("/Kbuild") and "bifrost" in p): print(p)' | head -30 > /tmp/amlk.txt; cat /tmp/amlk.txt
for p in $(grep jm_ioctl /tmp/amlk.txt); do h=$(raw "LineageOS/android_kernel_amlogic_gpu-modules/$B/$p"); echo "$p  UK=$(echo "$h" | awk '/define BASE_UK_VERSION_MAJOR/{a=$3} /define BASE_UK_VERSION_MINOR/{b=$3} END{print a"."b}')"; done
