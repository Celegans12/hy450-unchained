#!/bin/bash
# adbd: find what hotack.adb.root does (r2 xrefs)
A=~/ota-work/julyx/apex/com.android.adbd/bin/adbd
r2 -q -e bin.relocs.apply=true -e scr.color=0 -c '
aaa;
f~hotack;
iz~hotack.adb.root,ro.adb.secure,service.adb.root,ro.debuggable,ro.secure,auth_required;
' $A 2>/dev/null
for s in hotack.adb.root ro.adb.secure service.adb.root ro.debuggable; do
 echo "===== xref $s"
 addr=$(r2 -q -c "iz~ $s\$" $A 2>/dev/null | awk '{print $3}' | head -1)
 echo addr=$addr
 r2 -q -e scr.color=0 -c "aaa; axt @ $addr" $A 2>/dev/null
done
