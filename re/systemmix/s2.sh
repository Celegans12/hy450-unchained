T=~/ota-work/tree/july
cd $T/system/system/lib
echo "== libsystemmixservice needed/exports"
arm-linux-gnueabi-readelf -d libsystemmixservice.so | grep NEEDED
arm-linux-gnueabi-nm -D --defined-only -C libsystemmixservice.so
echo "== strings svc"
strings -n 4 libsystemmixservice.so
echo "== strings bin"
strings -n 4 ../bin/systemmixservice
echo "== jni"
arm-linux-gnueabi-readelf -d libsystemmix_jni.so | grep NEEDED
arm-linux-gnueabi-nm -D --defined-only -C libsystemmix_jni.so
strings -n 4 libsystemmix_jni.so
echo "== admanager"
arm-linux-gnueabi-readelf -d libadmanager_jni.so | grep NEEDED
strings -n 4 libadmanager_jni.so | grep -i -E 'mix|Java_|/|com\.|admanager' | head -80
echo "== sepolicy"
grep -n -i systemmix $T/system/system/system_ext/etc/selinux/system_ext_service_contexts $T/vendor/etc/selinux/vendor_file_contexts
grep -n -i systemmix $T/vendor/etc/selinux/vendor_sepolicy.cil
md5sum libsystemmixservice.so libsystemmix_jni.so ../bin/systemmixservice libadmanager_jni.so
