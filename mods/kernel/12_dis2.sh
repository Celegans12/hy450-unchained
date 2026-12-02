. <project>/mods/kernel/env.sh
VM=~/ota-work/apctv/vmx/vmlinux
${CROSS_COMPILE}nm -n $VM | grep -A1 -E ' t (bl_id_read|fan2power[a-z_]*|gpios_[a-z_]*|fan_mode_write)$'
${CROSS_COMPILE}objdump -d --no-show-raw-insn --start-address=0xc05d869c --stop-address=0xc05d86d4 $VM | tail -n +7
