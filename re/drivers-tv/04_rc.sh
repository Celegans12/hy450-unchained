#!/bin/bash
J=~/ota-work/julyx/vendor
cd $J
echo "== files"; ls; ls etc/init 2>/dev/null | head -50
echo "== modules.load"; find . -name 'modules.load*' -exec sh -c 'echo {}; cat {}' \;
echo "== insmod/modprobe in rc"; grep -rn 'insmod\|modprobe\|load_modules\|exec.*\.ko' --include=*.rc . | head -60
echo "== ueventd lines"; find . -name 'ueventd*.rc' -exec grep -Hn 'hidtv\|memremap\|cpu_comm\|mcu_comm\|demux\|dtmb\|bufmem\|ci\b\|/dev/ci\|ge2d\|fb\|cedar\|sunxi_go\|dma_buf\|snd\|tvtop\|mips\|vs_io\|decd\|dec\b\|tvd\|tvcap\|tvutils\|iommu\|ion\|mem' {} \;
echo "== tv related rc writes"; grep -rn 'tvtop\|tvfe\|tvcap\|tvdisp\|dtmb\|demux\|cpu_comm\|hidtv\|ge2d\|vf_test\|dma_buf\|snd\|decd\|cedar\|ve_\|/sys/class/tv\|mipsloader\|loadmips\|tvserver' --include=*.rc . | head -80
