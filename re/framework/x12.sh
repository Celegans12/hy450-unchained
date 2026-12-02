#!/bin/bash
# Receivers in PWM: handler bodies + protected-broadcast check
S=~/ota-work/julyx/fwjadx/services/sources
P=$S/com/android/server/policy/PhoneWindowManager.java
IMG=~/ota-work/apctv/lp/system_a.img
echo "### unknow_source_whitelist.ini"; debugfs -R "cat /system/etc/unknow_source_whitelist.ini" $IMG 2>/dev/null; echo
grep -rln "unknow_source_whitelist" ~/ota-work/julyx/fwjadx ~/ota-work/jadx/new 2>/dev/null
for r in mReplaceFileReceiver mKeystoneReceiver mFanPowerReceiver mBtspeakerReceiver mProjectiveModeKeystoneReceiver mExceptionReceiver; do
  l=$(grep -n "BroadcastReceiver $r = " $P | cut -d: -f1)
  echo "=========== $r @ $l"; sed -n "$l,$((l+45))p" $P | cut -c1-220
done
echo "### protected-broadcast in framework-res manifest (strings)"
M=~/ota-work/julyx/fres/AndroidManifest.xml
python3 - "$M" <<'PY'
import sys,re
d=open(sys.argv[1],'rb').read()
# AXML string pool UTF-16
s=set(re.findall(rb'((?:[\x20-\x7e]\x00){6,})',d))
names=sorted(x.decode('utf-16le') for x in s)
for n in names:
    if re.search(r'htc|hotack|hotel|keystone|projective|fan|switch_bt|exception|softwinner|aw\.|replace',n,re.I): print(n)
PY
