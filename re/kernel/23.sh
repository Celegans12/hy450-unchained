cd ~/ota-work/kre/vmods
for p in "cpu_comm_dev.ko cpu_comm_mmap" "bufmem_dev.ko bufmem_mmap" "ci_dev.ko ci_mmap" "demux_dev.ko demux_drv_mmap"; do set -- $p; echo "=== $2"; arm-linux-gnueabi-objdump -dr --no-show-raw-insn $1 | awk -v f="<$2>:" '$0 ~ f {p=1} p && /^$/ {exit} p' | head -60; done
strings -n 4 bufmem_dev.ko | grep -iE "bufmem|dev" | head; strings -n 4 ci_dev.ko | grep -iE "^ci|/dev|ci_" | head -5
