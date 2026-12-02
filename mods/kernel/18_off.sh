. <project>/mods/kernel/env.sh
${CROSS_COMPILE}objdump -d $KB/build/hy450fix/hy450fix.ko | grep -nE 'c1465|0x5ed8|0x5eb0|c146' | head; ${CROSS_COMPILE}objdump -d $KB/build/hy450fix/hy450fix.ko | grep -E '^[0-9a-f]+ <' 
