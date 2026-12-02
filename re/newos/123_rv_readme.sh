#!/bin/bash
# raspberry-vanilla android-17.0: repo list + local manifest README (read only).
api(){ curl -fsSL -H 'Accept: application/vnd.github+json' "https://api.github.com/$1"; }
api "orgs/raspberry-vanilla/repos?per_page=100&sort=pushed" | python3 -c '
import json,sys
for r in json.load(sys.stdin)[:15]: print(r["name"], r["pushed_at"][:10], r["default_branch"])'
for repo in android_local_manifest; do
  echo "=== $repo branches"; api "repos/raspberry-vanilla/$repo/branches?per_page=50" | python3 -c 'import json,sys;print(" ".join(b["name"] for b in json.load(sys.stdin)))'
  echo "=== README android-17.0"; curl -fsSL "https://raw.githubusercontent.com/raspberry-vanilla/$repo/android-17.0/README.md" | sed -n 1,80p
  echo "=== manifest files"; api "repos/raspberry-vanilla/$repo/contents?ref=android-17.0" | python3 -c 'import json,sys;[print(x["name"],x["size"]) for x in json.load(sys.stdin)]'
done
echo "=== host"; nproc; free -g | head -2; df -h ~ | tail -1; which repo git-lfs python3 2>&1 | tail -3; git --version
