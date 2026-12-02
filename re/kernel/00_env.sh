cd ~/ota-work
ls -la apctv/vmx/ apctv/ dt/ fanmod/vb/x/lib/modules/ kernel-old/ | head -80
file apctv/vmx/vmlinux
which pahole gdb-multiarch r2 arm-linux-gnueabi-objdump
for i in apctv/lp/vendor_a.img; do debugfs -R "ls -l /lib/modules" $i 2>/dev/null | head -100; done
