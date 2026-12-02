cd ~/ota-work
find . -maxdepth 4 -type d -name 'sources' 2>/dev/null | head -30
ls julyx/jadx 2>/dev/null | head
for v in old new july; do unzip -l tree/$v/system/system/framework/services.jar | tail -1; done
