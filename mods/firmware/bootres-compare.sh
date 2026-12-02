export MTOOLS_SKIP_CHECK=1
X=<project>/vendor-fw/hy450-androidpctv/extracted
P=<project>/backup/partitions
ls -l $X/boot-resource.fex
echo "== ours"; mdir -/ -i $P/bootloader_a.img :: 2>&1 | grep -vE '^$|Volume|Directory' | head -30
echo "== july"; mdir -/ -i $X/boot-resource.fex :: 2>&1 | grep -vE '^$|Volume|Directory' | head -30
T=$(mktemp -d); mkdir $T/o $T/j
mcopy -n -s -i $P/bootloader_a.img ::/* $T/o/ 2>/dev/null; mcopy -n -s -i $X/boot-resource.fex ::/* $T/j/ 2>/dev/null
echo "== content diff"; diff -rq $T/o $T/j; rm -rf $T
