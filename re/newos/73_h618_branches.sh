#!/bin/bash
# Branches of the apollo-p2 vendor repo; list GPU-related prebuilts on each (listing only).
api(){ curl -fsSL -H 'Accept: application/vnd.github+json' "https://api.github.com/$1"; }
R=YAJATapps/android_vendor_allwinner_apollo-p2
for b in $(api "repos/$R/branches?per_page=50" | python3 -c 'import json,sys;print(" ".join(x["name"] for x in json.load(sys.stdin)))'); do
  echo "=== $b"
  api "repos/$R/git/trees/$b?recursive=1" | python3 -c '
import json,sys
d=json.load(sys.stdin); t=d.get("tree",[])
print("entries", len(t))
for e in t:
  p=e["path"]
  if any(k in p.lower() for k in ("mali","gralloc","libgles","/egl/","vulkan","hwcomposer","libion","gpu")):
    print("  ", e.get("size",""), p)' | head -30
done
