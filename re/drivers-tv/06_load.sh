#!/bin/bash
cd ~/ota-work
echo "== who references modules.load / modprobe"
grep -rlas 'modules.load\|modprobe' julyx/vendor apctv/rd 2>/dev/null | head -20
grep -rn 'modprobe\|modules.load' --include=*.rc julyx apctv 2>/dev/null | head
echo "== ueventd candidates"
find . -name 'ueventd*.rc' 2>/dev/null | head
U=$(find . -path '*vendor*' -name 'ueventd.rc' 2>/dev/null | head -1); echo "using $U"
grep -n 'dma_buf\|vf_test\|ci\b\|bufmem\|ge2d\|fb0\|cedar\|sunxi_go\|snd\|mipsloader\|dtmb\|tvutils\|decd\|dec\b\|memremap\|hidtv\|cpu_comm\|mcu_comm\|demux' $U
echo "== vendor modules.load (vendorlibs)"; cat vendorlibs/lib/modules/modules.load | tr '\n' ' '; echo
echo "== vendor_boot modules.load"; cat fanmod/vb/x/lib/modules/modules.load | tr '\n' ' '; echo
echo "== tree/new modules.load"; cat tree/new/vendor/lib/modules/modules.load | tr '\n' ' '; echo
