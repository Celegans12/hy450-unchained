D=~/fwdl/hy350max_h713_apctv
mkdir -p "$D"; cd "$D"
megadl --no-progress --path "$D" "https://mega.nz/file/9tAkhbxR#Z2JltKk5SD1T-H1ADqdewl1Jm9QZ8I4pqnu-iN-Lihs" > megadl.log 2>&1 || { tail -5 megadl.log; exit 1; }
ls -la "$D"; du -sh "$D"
