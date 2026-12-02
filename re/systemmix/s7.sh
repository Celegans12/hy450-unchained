cd ~/ota-work/tree/july/system/system
OUT=<project>/re/systemmix
arm-linux-gnueabi-objdump -d -C --start-address=0x4b98 --stop-address=0x6d74 lib/libsystemmixservice.so > $OUT/libsystemmixservice.dis
arm-linux-gnueabi-objdump -s -j .rodata lib/libsystemmixservice.so > $OUT/libsystemmixservice.rodata
arm-linux-gnueabi-objdump -s -j .data -j .data.rel.ro lib/libsystemmixservice.so > $OUT/libsystemmixservice.data
arm-linux-gnueabi-objdump -R lib/libsystemmixservice.so > $OUT/libsystemmixservice.relocs
arm-linux-gnueabi-objdump -d -C bin/systemmixservice > $OUT/systemmixservice.dis
arm-linux-gnueabi-objdump -s -j .rodata bin/systemmixservice >> $OUT/systemmixservice.dis
arm-linux-gnueabi-objdump -d -C lib/libsystemmix_jni.so > $OUT/libsystemmix_jni.dis
arm-linux-gnueabi-objdump -d -C lib/libadmanager_jni.so > $OUT/libadmanager_jni.dis
arm-linux-gnueabi-readelf -S lib/libsystemmixservice.so | grep -E 'rodata|text|data|plt'
wc -l $OUT/*.dis
cat etc/public.libraries.txt 2>/dev/null; ls etc/public.libraries* ../../vendor/etc/public.libraries* 2>/dev/null
grep -h -E 'systemmix|admanager' etc/public.libraries*.txt ../../vendor/etc/public.libraries.txt 2>/dev/null
