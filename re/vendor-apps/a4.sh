#!/bin/bash
W=~/ota-work/vapps; O=<project>/re/vendor-apps
AAPT=$(command -v aapt || command -v aapt2 || ls ~/ota-tools/*/aapt* 2>/dev/null | head -1); echo "aapt=$AAPT"
: > $O/manifests.txt
for a in $W/apk/*/*.apk; do
  echo "######## $(basename $a)" >> $O/manifests.txt
  aapt dump badging $a 2>/dev/null | grep -E "^package|sdkVersion|uses-permission:" | head -40 >> $O/manifests.txt
  aapt dump xmltree $a AndroidManifest.xml 2>/dev/null | grep -E "E: (activity|service|receiver|provider|action|activity-alias)|sharedUserId|exported|android:name|permission" | sed 's/(0x[0-9a-f]*)//' >> $O/manifests.txt
done
wc -l $O/manifests.txt
