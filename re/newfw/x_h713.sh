set -e
D=~/fwdl/hy350max_h713_apctv; X=$D/x
which 7z >/dev/null 2>&1 || sudo -n true 2>/dev/null || true
mkdir -p "$X"
if command -v 7z >/dev/null; then 7z x -y -o"$X" "$D"/*.rar >/dev/null; elif command -v unrar >/dev/null; then unrar x -o+ "$D"/*.rar "$X"/ >/dev/null; else echo NO_EXTRACTOR; exit 2; fi
find "$X" -type f -printf '%s %p\n' | sort -n | tail -10
