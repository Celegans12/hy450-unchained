echo "== flagged packages present/enabled?"
for p in com.softwinner.update com.android.nfx com.android.ytb com.huawei.connection com.android.toofifi com.toofifi.lineserver com.mphotool.airplay com.mphotool.dlna com.mphotool.usbcastserver com.htc.samescreen com.htc.hyk_test com.google.android.katniss com.htc.screensaver com.softwinner.TvdVideo com.htc.magcubicos com.hysd.vafocus com.htc.closedialog; do
  st=$(pm list packages -e | grep -c "^package:$p$"); dis=$(pm list packages -d | grep -c "^package:$p$")
  [ "$st$dis" = "00" ] && echo "  $p: not installed" || echo "  $p: enabled=$st disabled=$dis"
done
echo "== accessibility services enabled"; settings get secure enabled_accessibility_services; settings get secure accessibility_enabled
echo "== nfx/ytb style packages"; pm list packages | grep -iE 'nfx|ytb|netflix|youtube'
echo "== DRM"; dumpsys media.drm 2>/dev/null | head -15
echo "== listening ports -> owner uid"; awk 'NR>1 && $4=="0A"{print $2, $8}' /proc/net/tcp /proc/net/tcp6 | while read a u; do port=$((0x${a##*:})); echo "  port $port uid $u $(pm list packages --uid $u 2>/dev/null | head -1 | cut -d: -f2 | cut -d' ' -f1)"; done | sort -u
echo "== keylayouts in /oem"; ls /oem/usr/keylayout /oem/keylayout 2>/dev/null
echo "== suspend/standby props"; getprop | grep -iE 'standby|suspend|screenoff|enable.bootup' | head
