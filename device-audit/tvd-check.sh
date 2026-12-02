D=$(ls -d ~/ota-work/vapps/jadx/TvdVideo* 2>/dev/null | head -1); echo "jadx: $D"
[ -n "$D" ] || { find ~/ota-work -maxdepth 3 -iname '*tvdvideo*' | head; exit; }
timeout 30 grep -rn "path000" $D/sources | head -3
f=$(timeout 30 grep -rln "path000" $D/sources | head -1)
n=$(grep -n "path000" $f | head -1 | cut -d: -f1); sed -n "$((n-25)),$((n+20))p" $f
timeout 30 grep -rn "support" $D/resources/res/values/strings.xml 2>/dev/null | head
