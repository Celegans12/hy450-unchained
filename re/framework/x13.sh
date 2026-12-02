#!/bin/bash
# May vs July services diff, unknow_source whitelist + hotack.adb.root users
M=~/ota-work/jadx/new/services/sources; J=~/ota-work/julyx/fwjadx/services/sources
R=<project>/re/framework
diff -rq $M $J 2>/dev/null | sed "s#$M#MAY#;s#$J#JULY#" > $R/x13_may_july_diff.txt
wc -l $R/x13_may_july_diff.txt; head -30 $R/x13_may_july_diff.txt
echo "### search apps/rc for unknow_source_whitelist / hotack.adb.root / grant_permission"
T=~/ota-work/tree/old
ls $T/system | head
find $T $HOME/ota-work/julyx -name "*.rc" -o -name "*.sh" -o -name "*.prop" 2>/dev/null | xargs grep -l "hotack.adb.root\|unknow_source" 2>/dev/null
find $T -name "*.apk" -o -name "*.jar" 2>/dev/null | while read a; do
  if unzip -p "$a" 'classes*.dex' 2>/dev/null | grep -aqE "unknow_source_whitelist|hotack\.adb\.root"; then echo "HIT $a: $(unzip -p "$a" 'classes*.dex' | grep -aoE 'unknow_source_whitelist[a-z._/]*|hotack\.adb\.root' | sort -u | tr '\n' ' ')"; fi
done
grep -rl "hotack.adb.root" $T 2>/dev/null | head
