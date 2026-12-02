set -e
mkdir -p ~/ota-tools && cd ~/ota-tools
for r in platform/external/bsdiff platform/external/puffin platform/system/update_engine platform/external/libdivsufsort; do
  n=${r##*/}
  [ -d "$n/.git" ] || git clone -q --depth 1 -b android11-release "https://android.googlesource.com/$r" "$n"
  echo "ok $n $(git -C $n log -1 --format=%cd --date=short)"
done
ls ~/ota-tools
ls puffin; ls puffin/src | head -50
