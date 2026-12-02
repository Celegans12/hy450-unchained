set -e
W=~/ota-work/julyx; mkdir -p $W; cd $W
LP=~/ota-work/apctv/lp
for p in system vendor product; do
  mkdir -p $p
  [ -d $p/etc ] || debugfs -R "rdump /etc $p" $LP/${p}_a.img 2>/dev/null >/dev/null || true
done
# system image may have root layout system/
debugfs -R "ls -l /" $LP/system_a.img 2>/dev/null | head -50
debugfs -R "ls -l /system" $LP/system_a.img 2>/dev/null | head -5
ls vendor/etc | head -80
ls vendor/etc/init
