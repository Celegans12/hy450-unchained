W=~/ota-work/julyx; cd $W
unzip -o -q fw/framework/framework-res.apk AndroidManifest.xml -d fres
~/ota-tools/jadx/bin/jadx 2>/dev/null >/dev/null
which aapt aapt2 2>/dev/null
aapt dump xmltree fw/framework/framework-res.apk AndroidManifest.xml 2>/dev/null | grep -B2 -E "hotack|com.htc|projective|switch_bt|set_fan|hotel|replace_ok" | grep -E "E: |A: android:name" | head -30
