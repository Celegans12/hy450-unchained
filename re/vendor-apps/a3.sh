#!/bin/bash
set -u
W=~/ota-work/vapps; mkdir -p $W/apk $W/jadx; cd ~/ota-work/apctv/lp
for d in MagcubicOS tpjz_allwinner CloseDialog_QZ HanYingH713TVApp_HY HYK_TEST HTC_Wizard_QZ ClearMemory ScreenSaverQZ PackageOverride ExpandSDK HTCBluetoothRemoteControl BluetoothSpeaker; do
  debugfs -R "rdump /app/$d $W/apk" product_a.img 2>/dev/null
done
for d in AwSource AwLiveTv TvdVideo; do debugfs -R "rdump /system/app/$d $W/apk" system_a.img 2>/dev/null; done
for d in AwManager AwTvProvision VideoInputService; do debugfs -R "rdump /system/priv-app/$d $W/apk" system_a.img 2>/dev/null; done
debugfs -R "rdump /system/system_ext/priv-app/Settings $W/apk" system_a.img 2>/dev/null
debugfs -R "ls -p /system/preinstall" system_a.img 2>/dev/null
for f in shortcuts.config camprjspe.ini clear_white_list.ini; do debugfs -R "dump /system/$f $W/$f" system_a.img 2>/dev/null; done
find $W/apk -type f | xargs ls -la
