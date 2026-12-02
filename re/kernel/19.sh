cd ~/ota-work/kre
V=~/ota-work/apctv/vmx/vmlinux
echo "== modules.load (vendor)"; cat vmods/modules.load; echo "== vendor_boot modules.load"; cat ~/ota-work/fanmod/vb/x/lib/modules/modules.load
echo "== hidtvreg mmap/ioctl"
arm-linux-gnueabi-objdump -dr --no-show-raw-insn vmods/hidtvreg_dev.ko | sed -n '/<hidtvreg_mmap>:/,/<hidtvreg_init>:/p' | head -150
echo "== sunxi_memremap_ioctl"
arm-linux-gnueabi-objdump -d -l --no-show-raw-insn --start-address=0xc0571964 --stop-address=0xc0571b80 $V | sed 's#/home/hotack.*linux-5.4/##' | head -170
