cd ~/ota-work/vapps/jadx/MagcubicOS
sed -n 595,625p sources/com/htc/magcubicos/activity/MainActivity.java
echo ======; sed -n 290,330p sources/com/htc/magcubicos/adapter/ShortcutsMagcubicAdapter.java
grep -rn "static boolean startNewApp" -A25 sources/com/htc/magcubicos/utils/AppUtils.java | head -40
ls resources 2>/dev/null | head; find . -name strings.xml | head -3
