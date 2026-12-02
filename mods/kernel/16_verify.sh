. <project>/mods/kernel/env.sh
KO=$KB/build/hy450fix/hy450fix.ko
${CROSS_COMPILE}objdump -d $KO | awk '/<st_write>:/,/^$/' | grep -nE 'bic|#24\]|stack_chk' | head -6
# offsetof(file_operations, unlocked_ioctl) from the vendor headers
cat > /tmp/off.c <<'C'
#include <linux/fs.h>
int off_ioctl = offsetof(struct file_operations, unlocked_ioctl);
int off_mmap = offsetof(struct file_operations, mmap);
int sz = sizeof(struct file_operations);
C
cd $KB/build/hy450fix && cp /tmp/off.c off.c && make -s -C $KDIR M=$PWD off.o KCFLAGS="-fplugin-arg-arm_ssp_per_task_plugin-tso=1 -fplugin-arg-arm_ssp_per_task_plugin-offset=24" 2>&1 | tail -3
${CROSS_COMPILE}objdump -s -j .data off.o | tail -2
