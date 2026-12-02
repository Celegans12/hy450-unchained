#!/bin/bash
# Framework vendor hooks + adbd hotack.adb.root, Jan vs July. Strings over dex (no execution).
J=~/fwdl/hy350max_20260113/work/tree; L=~/ota-work/tree/july
W=~/fwdl/hy350max_20260113/work/fw; mkdir -p $W/jan $W/jul
PAT='hotel_server|set_fan_power|replace_ok|grant_permission_apps|allow_skip_permissions_review|porvider_whitelist|provider_whitelist|unknow_source|storeos|hisilicon.explorer.fileprovider|AppAliveTime|fakestorage|romsize|persist.sys.cts|hotack|com.htc\.[a-z_]+|platinum.media|prjscreen|PrjScreen|_package|keystone|silent|writesn'
for v in jan jul; do
  if [ $v = jan ]; then R=$J/system_a/system; else R=$L/system/system; fi
  for jar in services framework; do
    rm -rf $W/$v/$jar; mkdir -p $W/$v/$jar; unzip -q -o $R/framework/$jar.jar '*.dex' -d $W/$v/$jar 2>/dev/null
    strings -n 6 $W/$v/$jar/*.dex | grep -oE "$PAT" | sort | uniq -c | sort -rn > $W/$v/$jar.hits
  done
done
for jar in services framework; do echo "==== $jar.jar hits  (jul | jan)"; diff -y -W 120 <(awk '{print $2}' $W/jul/$jar.hits | sort) <(awk '{print $2}' $W/jan/$jar.hits | sort); done
echo "==== ini files"; for t in $J $L; do find $t -iname '*whitelist*.ini' -o -iname 'grant_permission*' -o -iname 'allow_skip*' -o -iname '*unknow*' | sed "s|$HOME/||"; done
echo "==== adbd"; find $J -path '*adbd*' -maxdepth 5 | head; 
A=$(find $J/system_a/system/apex -name 'com.android.adbd*' | head -1); echo "apex: $A"
mkdir -p $W/adbd; cd $W/adbd; rm -rf *; unzip -q -o "$A" 2>/dev/null; ls
[ -f original_apex ] && { unzip -q -o original_apex -d orig; cd orig; }
P=$(ls apex_payload.img 2>/dev/null); file -b $P
if dump.erofs $P >/dev/null 2>&1; then fsck.erofs --extract=pl $P >/dev/null 2>&1; else mkdir -p pl; debugfs -R "rdump / pl" $P >/dev/null 2>&1; fi
find pl -name adbd; strings -n 6 $(find pl -name adbd -type f | head -1) | grep -iE 'hotack|adb.root|service.adb.root|ro.debuggable' 
echo "==== july adbd for reference"; strings -n 6 ~/ota-work/julyx/apex/*adbd*/bin/adbd 2>/dev/null | grep -iE 'hotack' ; ls ~/ota-work/julyx/apex
