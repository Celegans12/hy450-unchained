python3 -c "import elftools; print('elftools ok')"
which pahole gdb-multiarch gdb
V=~/ota-work/apctv/vmx/vmlinux
arm-linux-gnueabi-objdump -d --start-address=0xc05d86d4 --stop-address=0xc05d871c $V
arm-linux-gnueabi-objdump -d --start-address=0xc05d8be4 --stop-address=0xc05d8d04 $V
