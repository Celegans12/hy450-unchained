#!/bin/bash
# List (no download of images) the GitHub trees/releases that may hold a 64-bit Allwinner Mali-G31 blob.
api(){ curl -fsSL -H 'Accept: application/vnd.github+json' "https://api.github.com/$1"; }
for r in YAJATapps/android_vendor_allwinner_apollo-p2 YAJATapps/android_device_allwinner_apollo-p2 well83/t95-h616-android12; do
  echo "=== $r"
  B=$(api repos/$r | python3 -c 'import json,sys;d=json.load(sys.stdin);print(d["default_branch"], d.get("pushed_at"), d.get("size"))')
  echo "branch/pushed/sizeKB: $B"; br=${B%% *}
  api "repos/$r/git/trees/$br?recursive=1" | python3 -c '
import json,sys
d=json.load(sys.stdin); t=d.get("tree",[])
print("entries", len(t), "truncated", d.get("truncated"))
for e in t:
  p=e["path"]
  if any(k in p.lower() for k in ("mali","gralloc","libgles","egl/","vulkan","hwcomposer","kbase","gpu")):
    print(e.get("size",""), p)' | head -40
  api "repos/$r/releases?per_page=5" | python3 -c '
import json,sys
for r in json.load(sys.stdin):
  print("REL", r["tag_name"], r["published_at"])
  for a in r["assets"]: print("   ", a["size"], a["name"], a["browser_download_url"])' 2>/dev/null | head -30
done
