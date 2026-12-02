W=~/ota-work/julyx; cd $W; LP=~/ota-work/apctv/lp
O=<project>/re/vendor
for p in system vendor product; do debugfs -R "cat /$( [ $p = system ] && echo system/ )build.prop" $LP/${p}_a.img 2>/dev/null > $p.build.prop; done
grep -h -E "dbgserver|selinux|debuggable|adb|secure|keystone|tvserver|logpersist|crashdump|persist.debug" *.build.prop | head -30
echo "== dbgserver"; strings -n4 vbin/dbgserver | grep -i -E "port|%s|sh |cmd|bind|/dev|/data|tcp|udp|[0-9]{4,5}$" | head -40
echo "== qw"; strings -n5 sbin/qw | grep -i -E "socket|/dev/|/data|su|daemon|root|exec|koush|superuser|/system/bin" | sort -u | head -40
echo "== iosimu"; strings -n5 sbin/iosimu | grep -i -E "usage|usb|ios|/dev|socket|%s" | head -15
echo "== nfsprobe"; strings -n5 sbin/nfsprobe | head -5
echo "== kmsgd system"; strings -n4 sbin/kmsgd | grep -E "^(cat|rm|mv|sh|/system|logcat|echo|tar|gzip)" | head
echo "== wifi"; strings -n3 sbin/wifi | grep -E "^/|%|sh|usage" | head
