cd ~/ota-work/vapps/jadx/MagcubicOS
timeout 30 grep -n "startYoutube()" -A10 sources/com/htc/magcubicos/activity/MainActivity.java | head -40
ls -d resources/res/values* 2>/dev/null | head -3
for f in resources/res/values/strings.xml resources/res/values-en/strings.xml; do [ -f $f ] && timeout 20 grep -iE "abnormal|acqui" $f; done
