V=~/ota-work/apctv/vmx/vmlinux
O=<project>/re/kernel
arm-linux-gnueabi-objdump -d -l --no-show-raw-insn --start-address=0xc05d4900 --stop-address=0xc05db600 $V | sed 's#/home/hotack/hotack_workspace/Allwiner/H713_SDK_V1.3_NEW/longan/kernel/linux-5.4/##' > $O/dis_prj_motor_mips.txt
wc -l $O/dis_prj_motor_mips.txt
