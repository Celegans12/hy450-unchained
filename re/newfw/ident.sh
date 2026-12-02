# usage: ident.sh <dir>   (unzips any zip, finds .img, prints version/chip/build)
D=~/fwdl/$1; cd "$D" || exit 1
for z in *.zip; do [ -f "$z" ] && python3 -I -c "import zipfile,sys; z=zipfile.ZipFile(sys.argv[1]); [print('  zip:',i.filename,i.file_size) for i in z.infolist()]; z.extractall('x')" "$z"; done
IMG=$(find . -iname '*.img' -size +100M | head -1); echo "IMG=$IMG"; [ -n "$IMG" ] || exit 0
O=$D/ex; mkdir -p $O
python3 -I <project>/device-audit/awimg_list.py "$IMG" "$O" sunxi_version.fex sunxi.fex super.fex >/dev/null
echo "-- version: $(strings $O/sunxi_version.fex | head -1)"
echo "-- chip: $(strings $O/sunxi.fex | grep -oE 'sun50iw1[0-9]' | sort -u | tr '\n' ' ')"
strings -n 12 $O/super.fex | grep -E '^ro\.(build\.(display\.id|version\.(release|security_patch))|board\.platform)=' | sort -u
