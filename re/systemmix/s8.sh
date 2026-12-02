cd ~/ota-work/tree/july/system/system
O=<project>/re/systemmix
arm-linux-gnueabi-objdump -d -j .plt lib/libsystemmixservice.so | head -30
python3 $O/annotate.py lib/libsystemmixservice.so $O/libsystemmixservice.dis 0x6e10
P=$(arm-linux-gnueabi-readelf -S lib/libsystemmix_jni.so | awk '/ .plt /{print $5}')
python3 $O/annotate.py lib/libsystemmix_jni.so $O/libsystemmix_jni.dis 0x$P
P=$(arm-linux-gnueabi-readelf -S lib/libadmanager_jni.so | awk '/ .plt /{print $5}')
python3 $O/annotate.py lib/libadmanager_jni.so $O/libadmanager_jni.dis 0x$P
P=$(arm-linux-gnueabi-readelf -S bin/systemmixservice | awk '/ .plt /{print $5}')
python3 $O/annotate.py bin/systemmixservice $O/systemmixservice.dis 0x$P
