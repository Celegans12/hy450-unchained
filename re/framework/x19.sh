#!/bin/bash
D=~/ota-work/julyx/fwjadx
cd $D
for p in persist.sys.dalvik.jvmtiagent persist.sys.fakestorage persist.sys.romsize persist.sys.AliveAppName persist.sys.LastAppTime persist.sys.key_customer1_package persist.sys.initPackage persist.sys.cts persist.sys.enable.bootup persist.sys.settings_package persist.sys.power_package persist.sys.manualkeystone_package persist.sys.adoptable persist.sys.device_type persist.sys.HOSTPER persist.sys.config_update persist.sys.Channel persist.sys.boot.first persist.timeout.set persist.sys.screentimeout persist.sys.filemanager_package persist.sys.wifi_class sys.faketouch persist.screenoff.enable persist.sys.zoom.value persist.sys.camchk; do
 echo "=== $p"; grep -rn "\"$p\"" services/sources framework/sources | head -3 | sed 's#.*/sources/##' | cut -c1-230
done
