#!/bin/bash
# Extract native binaries of interest from July system_a.img (read-only, debugfs)
IMG=~/ota-work/apctv/lp/system_a.img
O=~/ota-work/julyx/native
mkdir -p $O
R=<project>/re/framework
debugfs -R "ls -l /system/apex" $IMG 2>/dev/null > $R/x2_apex.txt
debugfs -R "ls -l /system/lib" $IMG 2>/dev/null > $R/x2_syslib.txt
debugfs -R "ls -l /system/bin" $IMG 2>/dev/null > $R/x2_sysbin.txt
debugfs -R "ls -l /system/xbin" $IMG 2>/dev/null > $R/x2_sysxbin.txt
for f in bin/init bin/surfaceflinger lib/libgui.so lib/libsurfaceflinger.so lib/libhwui.so lib/libstagefright.so lib/libstagefright_foundation.so lib/libbinder.so lib/libandroid_runtime.so lib/libbluetooth.so lib/libskia.so lib/libwebp.so lib/libandroidfw.so lib/libinput.so lib/libmedia.so lib/libutils.so lib/libsensorservice.so lib/libaudioflinger.so lib/libcameraservice.so lib/libmediaplayerservice.so lib/libstagefright_omx.so lib/libbluetooth_jni.so bin/app_process32 lib/libcutils.so lib/libjpeg.so lib/libpng.so lib/libsqlite.so lib/libmtp.so lib/libnfc-nci.so etc/init/hw/init.rc lib/libselinux.so lib/libinputflinger.so lib/libui.so bin/servicemanager bin/vold bin/installd bin/netd lib/libpdfium.so lib/libexpat.so lib/libz.so lib/libxml2.so lib/libssl.so lib/libcrypto.so lib/libmediandk.so lib/libsonivox.so lib/libmedia_jni.so bin/mediaserver lib/libvorbisidec.so lib/libFLAC.so lib/libaudioutils.so lib/libdng_sdk.so lib/libpiex.so lib/libheif.so lib/libimg_utils.so lib/libjni_pacprocessor.so lib/libpac.so lib/libv8.so; do
  b=$(echo $f | tr / _)
  debugfs -R "dump /system/$f $O/$b" $IMG 2>/dev/null
done
# apexes
for a in com.android.adbd com.android.media com.android.media.swcodec com.android.conscrypt com.android.os.statsd com.android.runtime com.android.art.release com.android.resolv com.android.wifi com.android.cellbroadcast com.android.tethering com.android.extservices com.android.permission com.android.mediaprovider com.android.neuralnetworks com.android.sdkext com.android.tzdata com.android.ipsec com.android.vndk.current; do
  for ext in apex capex; do debugfs -R "dump /system/apex/$a.$ext $O/$a.$ext" $IMG 2>/dev/null; done
done
find $O -size 0 -delete
ls -la $O
