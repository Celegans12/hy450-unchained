cd ~/ota-work/vapps/jadx/MagcubicOS
timeout 30 grep -n "void requestChannelData" -A25 sources/com/htc/magcubicos/activity/MainActivity.java | grep -iE "http|url|api|toast|getString|onFail|error" | head -12
timeout 30 grep -rhoE '"https?://[^"]+"' sources/com/htc/magcubicos | sort -u | head -15
