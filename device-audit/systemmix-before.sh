#!/system/bin/sh
# Read-only: is softwinner.systemmix used by anything on this device?
P=$(pidof systemmixservice)
echo "service: $(service check softwinner.systemmix)  init: $(getprop init.svc.systemmix)  pid: $P"
echo "== binder references to its node"
for f in /dev/binderfs/binder_logs/proc/$P /sys/kernel/debug/binder/proc/$P; do [ -f $f ] && { echo "($f)"; grep -E "^  node|proc [0-9]" $f | head -20; }; done
echo "== installed (/data) apps and /oem/preinstall referencing it"
for a in $(pm list packages -3 -f | sed 's/package://; s/=.*//') /oem/preinstall/*.apk; do
  [ -f "$a" ] || continue
  unzip -p "$a" 'classes*.dex' 2>/dev/null | grep -qaE "ISystemMixService|softwinner\.systemmix" && echo "!! $a references systemmix"
done
echo "checked $(pm list packages -3 | wc -l) third-party apps"
echo "== logs"; logcat -d | grep -iE "SystemMix|not published" | tail -5
echo "mediasw.stopscaner=[$(getprop mediasw.stopscaner)]"
