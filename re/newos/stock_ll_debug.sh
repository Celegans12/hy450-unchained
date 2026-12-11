#!/system/bin/sh
# Stock (root): picture-mode details per mode on HDMI, and the firmware's current mode (2026-12-10). Read-only.
S=vendor.aw.homlet.tvsystem.tvserver@1.0::ITvServer/default
d() { timeout 10 lshal debug $S -t pqcontrol -a debugpicturemode -p "$1" 2>&1 | grep -v "^get "; }
echo "== getpicturemodeofmips"; d getpicturemodeofmips
logcat -c
for id in 0 2; do for m in standard game computer; do echo "== getinfo,$id,$m"; d "getinfo,$id,$m" | head -40; done; done
echo "== logcat (tvserver)"; logcat -d | grep -i -E "latency|picturemode|game|lowlat|pcmode" | tail -40
