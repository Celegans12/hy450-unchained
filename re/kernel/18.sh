cd ~/ota-work/kre
V=~/ota-work/apctv/vmx/vmlinux
grep -l -a "sunxi_memremap" vmods/*.ko fanmod_vb 2>/dev/null; grep -c -a "sunxi_memremap" $V
grep -E "memremap|hidtvreg|sunxi_mem_|smc_|cpu_comm|mcu_comm" nm.txt | grep -iE " t | T " | grep -iE "ioctl|mmap|open|write|read" | head -40
echo == hidtvreg ko
arm-linux-gnueabi-nm vmods/hidtvreg_dev.ko | head -40
strings -n 5 vmods/hidtvreg_dev.ko | grep -vE "^\.|^__" | head -40
