P="com.softwinner.agingdragonbox com.softwinner.dragonbox com.softwinnerdragon.att com.eshare.linedisplay.receiver com.htc.hyk_test com.hotack.hotackfeaturestest com.htc.eventuploadservice com.htc.storeos com.hotack.silentsdk com.hotack.writesn com.htc.htclauncherhighenglishd08 com.htc.publiclauncherv1 com.android.calculator2"
cd ~/ota-work
for img in apctv/lp/system_a.img apctv/lp/product_a.img apctv/lp/vendor_a.img; do
  for d in /app /priv-app /system/app /system/priv-app; do debugfs -R "ls -p $d" $img 2>/dev/null | awk -F/ 'NF>5{print $6}' | sed "s|^|$img:$d/|"; done
done > /tmp/apkdirs.txt
for p in $P; do
  hit=""
  for f in $(awk -F: '{print $1":"$2}' /tmp/apkdirs.txt); do :; done
  # search package names inside APK manifests is costly; use strings over images for the package name
  n=$(for img in apctv/lp/system_a.img apctv/lp/product_a.img apctv/lp/vendor_a.img; do grep -c -a -F "$p" $img; done | paste -sd+ | bc)
  echo "$p : hits=$n"
done
