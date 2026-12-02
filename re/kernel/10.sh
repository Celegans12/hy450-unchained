V=~/ota-work/apctv/vmx/vmlinux
gdb -q -batch -nx -ex "x/90s 0xc11631a0" $V 2>&1
