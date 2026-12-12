#!/bin/bash
# root step after 234: chain ramdisk (191) + update payload build3b (231). Waits for 234.
N=<project>/re/newos
L=~/build/h713/after-build3b-$(date +%Y%m%d-%H%M).log
{
while pgrep -f "^bash <project>/re/newos/[2]34_build3b.sh" >/dev/null; do sleep 30; done
echo "== 234 done $(date)"
sed -i 's/\r$//' $N/191_make_chain_image.sh $N/231_update_payload.sh
HOME=~ bash $N/191_make_chain_image.sh > /tmp/191b.log 2>&1; echo "191 rc=$?"
LABEL=${LABEL:-build3b} bash $N/231_update_payload.sh 2>&1 | tail -14; echo "231 rc=${PIPESTATUS[0]}"
echo "== all done $(date)"
} > $L 2>&1
