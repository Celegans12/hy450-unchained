W=~/ota-work/julyx; cd $W; LP=~/ota-work/apctv/lp
O=<project>/re/vendor
for f in iosimu nfsprobe decfps ld.mc sst_test_v2 bt_test wifi_test videotunnel-native; do debugfs -R "dump /system/bin/$f sbin/$f" $LP/system_a.img >/dev/null 2>&1; done
mkdir -p slib; for l in libsystemmixservice.so libgpioservice.so libisomountservice.so libsystemmix.so libisomountmanagerservice.so libgpio.so; do debugfs -R "dump /system/lib/$l slib/$l" $LP/system_a.img >/dev/null 2>&1; done
debugfs -R "ls /system/lib" $LP/system_a.img 2>/dev/null | tr -s ' ' '\n' | grep -i -E "systemmix|gpio|isomount|qw|iosimu|multi_ir|usbd" 
ls -la slib
for f in sbin/* vbin/*; do
  t=$(file -b $f | cut -c1-20)
  echo "=== $f [$t] NEEDED: $(readelf -d $f 2>/dev/null | grep NEEDED | sed 's/.*\[//;s/\]//' | tr '\n' ' ')"
  echo "  imports: $(nm -D --undefined-only $f 2>/dev/null | awk '{print $2}' | grep -w -E 'system|popen|execv|execve|execl|execvp|socket|bind|listen|accept|recvfrom|setuid|mount|__system_property_set' | sed 's/@.*//' | sort -u | tr '\n' ' ')"
done > $O/daemons_imports.txt
cat $O/daemons_imports.txt
grep -a -h "customer.prop" /dev/null $(debugfs -R "dump /system/bin/init $W/init.bin" $LP/system_a.img >/dev/null 2>&1; echo $W/init.bin) | head -3
strings -n6 $W/init.bin | grep -E "/oem|customer|prop$" | head
