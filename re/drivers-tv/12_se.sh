#!/bin/bash
C=~/ota-work/julyx/vendor/etc/selinux/vendor_sepolicy.cil
P=~/ota-work/julyx/vendor/etc/selinux/plat_pub_versioned.cil
grep -n 'cedar_device\|audio_device' $C | grep allow | head -30
echo "== appdomain/untrusted with cedar"; grep -n 'cedar_device' $P | head
echo "== file_contexts for sound/fb/dma_buf"
F=$(find ~/ota-work/julyx/vendor/etc/selinux -name '*file_contexts'); grep -n 'snd\|fb\|dma_buf\|tvtop\|vf_test\|mipsloader' $F | head
