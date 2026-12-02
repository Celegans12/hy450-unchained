O=<project>/re/febjuly/out
echo FEB; strings ~/ota-work/kernel-old/Image | grep 'Linux version 5' | head -2
echo JULY; strings ~/ota-work/apctv/vmlinux | grep 'Linux version 5' | head -2
ls ~/ota-work/apctv/kernel ~/ota-work/kernel-old
grep -E 'STACKPROTECTOR|CC_VERSION|CONFIG_LOCALVERSION' ~/ota-work/kernel-old/kernel.config <project>/re/kernel/july.config
