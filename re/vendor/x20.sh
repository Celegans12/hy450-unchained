cd ~/ota-work/vendorlibs
r2 -q -e scr.color=0 -e asm.bytes=false -c 'aaa; axt 0x0001e79c; axt 0x1e7f0' bin/hw/tvserver 2>/dev/null | head
arm-linux-gnueabi-objdump -d --no-show-raw-insn bin/hw/tvserver | grep -E "bl.*1e79c" | head
