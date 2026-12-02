cd ~/ota-work/tree
O=<project>/re/febjuly/out
{
for f in system/system/etc/prop.default vendor/default.prop system/system/shortcuts.config system/system/etc/init/init.wireless.property.rc system/system/camprjspe.ini vendor/etc/tvconfig/audio_config.ini; do
 echo "######## MAY->JULY $f"; diff <(tr -d '\r' < new/$f) <(tr -d '\r' < july/$f)
done
echo "######## camprjspe old==new?"; cmp old/system/system/camprjspe.ini new/system/system/camprjspe.ini && echo same
} > $O/may_vs_july.diff 2>&1
cat $O/may_vs_july.diff | grep -v 'build\.\(date\|fingerprint\|version\|description\|display\|host\)' | head -120
