T=~/ota-work/tree/july
cd $T
echo "== files"
find . -iname '*systemmix*' 2>/dev/null
ls -la system/system/bin/systemmixservice
echo "== rc"; cat system/system/etc/init/systemmix.rc
echo "== needed"
arm-linux-gnueabi-readelf -d system/system/bin/systemmixservice | grep -E 'NEEDED|RUNPATH'
file system/system/bin/systemmixservice
echo "== grep refs"
grep -rl -a -i 'systemmix' system vendor product 2>/dev/null | head -50
