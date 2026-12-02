#!/bin/bash
# Current kernel.org releases; the H713 project's kernel base and any newer-kernel work; Android kernel branches.
curl -fsSL https://www.kernel.org/releases.json | python3 -c '
import json,sys
d=json.load(sys.stdin); print("latest_stable", d["latest_stable"]["version"])
for r in d["releases"]: print(" ", r["moniker"], r["version"], r["released"]["isodate"], "EOL" if r.get("iseol") else "")'
echo "== Android common kernel branches (android17*/android-mainline)"
curl -fsSL "https://android.googlesource.com/kernel/common/+refs?format=TEXT" 2>/dev/null | grep -oE 'refs/heads/android(1[6-9]|-mainline)[^ ]*' | sort -u | head -20
echo "== H713 project: kernel version + any newer-kernel mentions"
cd ~/build/h713; git fetch -q origin 2>/dev/null; git log -1 --format='%h %cd %s' --date=short origin/HEAD 2>/dev/null
grep -rhoE 'linux-[0-9]+\.[0-9]+(\.[0-9]+)?|v?6\.(19|2[0-9])|7\.[0-9]+' ROADMAP.md STATUS.md TODO.md mainline/README.md 2>/dev/null | sort | uniq -c | sort -rn | head -15
grep -nE '^(KERNEL_VERSION|LINUX_VERSION|KVER|kernel_version)|linux-6\.' mainline/build/build.sh | head -5
