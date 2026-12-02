cd ~/ota-work/vapps/jadx/MagcubicOS
grep -rniE "abnormal|data acqui|数据获取|获取数据|获取异常|数据异常" resources/res/values*/strings.xml 2>/dev/null | head -10
n=$(grep -rhoiE 'name="[a-z_0-9]+">[^<]*(abnormal|acquisition)[^<]*<' resources/res/values/strings.xml | head -3); echo "$n"
for id in $(grep -rhoiE 'name="[a-z_0-9]+">[^<]*(abnormal|acquisition)' resources/res/values/strings.xml | sed -E 's/name="([a-z_0-9]+)".*/\1/'); do
  echo "== uses of $id"; grep -rn "R.string.$id\b" sources | head -5
done
grep -rn "youtube" sources --include=*.java | grep -iE "package|tv|intent|launch|com.google" | head -15
