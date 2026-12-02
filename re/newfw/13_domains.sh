#!/bin/bash
# Host/URL strings in vendor APKs (dex + native libs), per firmware tree. Usage: 13_domains.sh <treeroot> <label>
R=$1; LB=$2; O=<project>/re/newfw/out/domains_$LB; mkdir -p $O; T=$(mktemp -d)
find $R -name '*.apk' | grep -E '/(HanYing|AirPlay|FtAirPlay|FtDlna|USBCast|iOSUsb|StoreOs|HtcOta|UpdateService|ExpandSDK|EventUpload|CloseDialog|HYK_|MagcubicOS|LuminaOS|ScreenSav|ScreenCast|htc_cast|HTC_|ClearMemory|HTCBluetooth|tpjz|HiFileManager|YTAccess|Htc|htc)' | while read a; do
  n=$(basename $a .apk); rm -rf $T/x; mkdir $T/x; unzip -q -o "$a" 'classes*.dex' 'lib/*' 'assets/*' -d $T/x 2>/dev/null
  find $T/x -type f -exec strings -n 6 {} + 2>/dev/null | grep -oE '(https?|wss?)://[A-Za-z0-9._-]+(:[0-9]+)?|[A-Za-z0-9-]+\.(aodintech|triplesai|mphotool|leiniao|pixelpioneerss|ipdatacloud|myqcloud|hotack|htcsys|toofifi|feitu|qcloud|aliyuncs|amazonaws|deepseek|tencent|qq|baidu|umeng|bugly|xiaomi|hiyunos|hpplay|lebo)\.(com|cn|net|io)|([0-9]{1,3}\.){3}[0-9]{1,3}:[0-9]{2,5}' | grep -vE 'schemas|w3\.org|apache\.org|android\.com|google|xmlpull|127\.0\.0\.1|0\.0\.0\.0|example' | sort -u > $O/$n.txt
done
rm -rf $T
cat $O/*.txt | sed -E 's#^(https?|wss?)://##' | sort | uniq -c | sort -rn > $O/_all.txt
