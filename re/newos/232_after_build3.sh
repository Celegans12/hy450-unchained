#!/bin/bash
# After 228 (build 3): chain ramdisk (191, needs root) and the update payload (231). Run as root:
#   wsl -u root env HOME=~ bash 232_after_build3.sh     (waits for 228 to finish first)
N=<project>/re/newos
L=~/build/h713/after-build3-$(date +%Y%m%d-%H%M).log
{
while pgrep -f "^bash <project>/re/newos/[2]28_build3.sh" >/dev/null; do sleep 30; done
echo "== 228 done $(date)"; tail -25 $(ls -t ~/build/h713/build3-*.log | head -1)
sed -i 's/\r$//' $N/191_make_chain_image.sh $N/231_update_payload.sh
echo "== 191 $(date)"; HOME=~ bash $N/191_make_chain_image.sh 2>&1 | tail -25; echo "191 rc=${PIPESTATUS[0]}"
echo "== 231 $(date)"; LABEL=build3 bash $N/231_update_payload.sh 2>&1 | tail -30; echo "231 rc=${PIPESTATUS[0]}"
echo "== end $(date)"
} > $L 2>&1
