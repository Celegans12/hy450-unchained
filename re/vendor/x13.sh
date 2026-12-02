W=~/ota-work/julyx; cd $W
for j in com.softwinner.tv softwinner.audio; do [ -d jadx/$j ] || ~/ota-tools/jadx/bin/jadx -q -d jadx/$j fw/framework/$j.jar >/dev/null 2>&1; done
find jadx -name "*.java" | sed 's|.*/sources/||' | head -80
grep -rl -E "vendor.display.config|IDisplayConfig|tvserver" ~/ota-work/jadx/new/services/sources | head
