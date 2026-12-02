D=~/fwdl/h713_20250922; mkdir -p "$D"; cd "$D"
megadl --no-progress --path "$D" "https://mega.nz/folder/KFtFWbwT#s2TJpd2azGQAFPdfPRfhSA" > megadl.log 2>&1; echo "exit $?"; tail -3 megadl.log
ls -laR "$D" | head -20
