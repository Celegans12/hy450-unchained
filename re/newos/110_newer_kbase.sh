#!/bin/bash
# Which kbase releases newer than r47p0 are publicly available as source?
echo "== Google Nest mali-driver mirror: bifrost + valhall dirs"
for d in bifrost valhall; do
  echo "-- $d"; curl -fsSL "https://nest-open-source.googlesource.com/manifest_repos/mali-driver/+/refs/heads/main/$d/?format=TEXT" 2>/dev/null | base64 -d 2>/dev/null | awk '{print $NF}' | tr '\n' ' '; echo
done
curl -fsSL "https://nest-open-source.googlesource.com/manifest_repos/mali-driver/+log/refs/heads/main?format=JSON" | tail -c +5 | python3 -c '
import json,sys
d=json.load(sys.stdin)
for c in d["log"][:8]: print(c["committer"]["time"][:16], c["message"].splitlines()[0][:90])'
echo "== Rockchip kernel bifrost release per branch + last commit date touching it"
api(){ curl -fsSL -H 'Accept: application/vnd.github+json' "https://api.github.com/$1"; }
for b in develop-6.12 develop-6.6 develop-6.1; do
  rel=$(curl -fsSL "https://raw.githubusercontent.com/rockchip-linux/kernel/$b/drivers/gpu/arm/bifrost/Kbuild" | grep -m1 MALI_RELEASE_NAME | sed 's/.*= *//')
  api "repos/rockchip-linux/kernel/commits?sha=$b&path=drivers/gpu/arm/bifrost&per_page=4" | python3 -c '
import json,sys
for c in json.load(sys.stdin): print("   ", c["commit"]["committer"]["date"][:10], c["commit"]["message"].splitlines()[0][:80])' | sed "1i $b $rel"
done
echo "== LineageOS amlogic gpu-modules newest bifrost"; api "repos/LineageOS/android_kernel_amlogic_gpu-modules/contents/bifrost?ref=lineage-24.0" | python3 -c 'import json,sys;print([x["name"] for x in json.load(sys.stdin)])'
