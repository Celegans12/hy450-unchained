for p in com.htc.htcotaupdate com.softwinner.update android.rockchip.update.service; do
  echo "===== $p ====="
  ls -laR /data/data/$p 2>/dev/null | head -40
  for f in /data/data/$p/shared_prefs/*.xml; do [ -f "$f" ] && { echo "--- $f"; cat "$f"; echo; }; done
done
echo "===== downloaded update files ====="
find /data /cache /sdcard /storage/emulated/0 -xdev \( -iname '*.zip' -o -iname '*.img' -o -iname '*ota*' -o -iname 'update*' \) -size +1M 2>/dev/null | head -20
echo "===== logcat mentions ====="
logcat -d 2>/dev/null | grep -iE 'htcotaupdate|ota.*(version|url|http)|triplesai|hanychx|aodintech|update.*json' | tail -30
