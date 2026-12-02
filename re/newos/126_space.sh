#!/bin/bash
# Space survey in WSL (read only).
cd ~
echo "== df"; df -h ~ | tail -1
echo "== top-level dirs in ~ (GB)"; du -s --block-size=1M .[!.]* * 2>/dev/null | sort -rn | head -20 | awk '{printf "%8.1f GB  %s\n", $1/1024, $2}'
for d in build build/h713 fwdl tools ota-work ota-tools kbuild .local/share/containers .cache; do
  [ -d "$d" ] || continue
  echo "== $d"; du -s --block-size=1M "$d"/* "$d"/.[!.]* 2>/dev/null | sort -rn | head -14 | awk '{printf "%8.1f GB  %s\n", $1/1024, $2}'
done
echo "== podman images"; podman images --format '{{.Repository}}:{{.Tag}} {{.Size}}' 2>/dev/null
echo "== h713 mainline build dirs"; du -s --block-size=1M ~/build/h713/mainline/build/* 2>/dev/null | sort -rn | head -10 | awk '{printf "%8.1f GB  %s\n", $1/1024, $2}'
