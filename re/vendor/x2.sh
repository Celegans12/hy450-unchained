W=~/ota-work/julyx; cd $W
LP=~/ota-work/apctv/lp
mkdir -p sys
[ -d sys/etc ] || debugfs -R "rdump /system/etc sys" $LP/system_a.img >/dev/null 2>&1
debugfs -R "ls -l /system/bin" $LP/system_a.img 2>/dev/null > sysbin.txt
debugfs -R "ls -l /bin" $LP/vendor_a.img 2>/dev/null > vbin.txt
debugfs -R "ls -l /bin/hw" $LP/vendor_a.img 2>/dev/null >> vbin.txt
ls sys/etc/init sys/etc/init/hw vendor/etc/init/hw
ls ~/ota-work/vendorlibs/bin ~/ota-work/vendorlibs/bin/hw 2>/dev/null | tr '\n' ' '
echo; ls product/etc 2>/dev/null; ls product/etc/init 2>/dev/null
