D=~/fwdl/hy300pro_h713_apctv
mkdir -p "$D"; cd "$D"
megadl --no-progress --path "$D" "https://mega.nz/file/F8JkGJSL#wPGbYxh63vvwreJ4hrfCFpvz_T9kbWKegaHAvUKN56U" > megadl.log 2>&1 || { tail -5 megadl.log; exit 1; }
ls -la "$D"
