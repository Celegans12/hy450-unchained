#!/system/bin/sh
# Stock (root): switch the picture mode through tvserver's debug hook and show what the firmware got (2026-12-11).
#   sh stock_pqmode.sh <standard|game|computer|...>
S=vendor.aw.homlet.tvsystem.tvserver@1.0::ITvServer/default
d() { timeout 10 lshal debug $S -t pqcontrol -a debugpicturemode -p "$1" 2>&1 | grep -v "^get \|^size of"; }
d "switchmode,$1"
sleep 1
d getpicturemodeofmips
