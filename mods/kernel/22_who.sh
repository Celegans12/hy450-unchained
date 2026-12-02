. <project>/mods/kernel/env.sh
B=~/ota-work/fanmod/vb/x/lib/modules
for x in sunxi-ve:2b6c google-ve:c14; do
  f=$B/${x%%:*}.ko; a=$((16#${x##*:}))
  ${CROSS_COMPILE}nm -n $f | awk -v a=$a '$2 ~ /[tT]/ { v=strtonum("0x"$1); if (v<=a) fn=$3 } END {print "'${x%%:*}' literal in", fn}'
  ${CROSS_COMPILE}objdump -dr $f | awk '/^[0-9a-f]+ </{fn=$2} {print fn"\t"$0}' | grep -E "cdev_init|f_op|misc_register" | head -4
done
