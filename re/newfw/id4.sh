D=~/fwdl/hy350_h713_mf; cd $D; mkdir -p x
python3 -I -c "import zipfile,sys; z=zipfile.ZipFile(sys.argv[1]); [print(i.filename,i.file_size) for i in z.infolist()]; z.extractall('x')" "$(ls *.zip|head -1)"
IMG=$(find x -iname '*.img' | head -1); echo "IMG=$IMG"
[ -n "$IMG" ] || exit 0
O=$D/ex; mkdir -p $O
python3 -I <project>/device-audit/awimg_list.py "$IMG" "$O" sunxi_version.fex sunxi.fex super.fex >/dev/null
strings $O/sunxi_version.fex; strings $O/sunxi.fex | grep -iE 'sun50iw|h7[0-9][0-9]|tuna' | sort -u | head -4
strings -n 12 $O/super.fex | grep -E '^ro\.(build\.(display\.id|version\.(release|security_patch)|date)|board\.platform)=' | sort -u
