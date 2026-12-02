#!/bin/bash
# Compare toofifi LAN control + updater between July (casting jadx) and Jan-2026 jadx.
JN=$HOME/fwdl/hy350max_20260113/work/jadx/HanYingH713TVApp_HY/sources
JL=$(ls -d $HOME/ota-work/casting/jadx/HanYing*/sources | head -1)
for S in $JL $JN; do
  echo "######## $S"
  echo "-- ports"; grep -rnoE '\b(7889|6889|10008|10012|10013|8680|62110)\b' $S --include=*.java | grep -v '/androidx/' | awk -F: '{print $1":"$3}' | sed "s|$S/||" | sort | uniq | head -20
  echo "-- CheckUpdate / updater URL"; grep -rnE 'CheckUpdate|MPAPI|app_download_url|req_mac' $S --include=*.java | sed "s|$S/||" | cut -c1-220 | head -12
  echo "-- sendKeySync / injection"; grep -rnlE 'sendKeySync|sendPointerSync|injectInputEvent|sendStringSync' $S --include=*.java | sed "s|$S/||" | head
  echo "-- flavour flags"; grep -rnE 'supportRemotePoweroff|autoProjectionPermission|airplayPincodeType' $S --include=*.java | sed "s|$S/||" | cut -c1-200 | head -8
  echo "-- PIN/auth hints near cmd dispatch"; grep -rnE 'case 195|case 196|case 197|case 38:|case 180' $S --include=*.java | sed "s|$S/||" | cut -c1-160 | head -12
done
