pkill -f "megadl.*KFtFWbwT" && echo "stopped megadl"
D=~/fwdl/h713_20250922_gd; mkdir -p "$D"; cd "$D"
curl -sL -o fw.bin -w 'http %{http_code} size %{size_download}\n' "https://drive.usercontent.google.com/download?id=1KFWosNHZJ6bA0OB-PppuodimJLZgTaeS&export=download&confirm=t"
ls -la; file fw.bin; head -c 8 fw.bin | xxd | head -1
