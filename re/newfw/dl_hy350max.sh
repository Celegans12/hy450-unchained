set -e
D=~/fwdl/hy350max_20260113
mkdir -p "$D"
cd "$D"
megadl --no-progress --path "$D" "https://mega.nz/folder/XUkCRTCT#boFn2xJuNEBKIAftAnTqrA" > megadl.log 2>&1 || { tail -5 megadl.log; exit 1; }
ls -laR "$D" | head -40
du -sh "$D"
