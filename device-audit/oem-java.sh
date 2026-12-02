cd ~/ota-work
grep -rhoE '"/oem/[A-Za-z0-9_./-]*"' vapps/jadx julyx/fwjadx casting/jadx 2>/dev/null | sort | uniq -c | sort -rn | head -40
echo "== write-looking uses"
grep -rnE '"/oem/' vapps/jadx julyx/fwjadx casting/jadx 2>/dev/null | grep -iE "FileOutputStream|FileWriter|write|copy|createNewFile|mkdir|renameTo|delete" | sed 's|^\([^:]*\):[0-9]*:|\1: |' | cut -c1-220 | head -30
