cd ~/fwdl/mf_apps; mkdir -p x
for z in *.zip; do python3 -I -c "import zipfile,sys; z=zipfile.ZipFile(sys.argv[1]); [print(sys.argv[1],'->',i.filename,i.file_size) for i in z.infolist()]; z.extractall('x')" "$z"; done
cat ~/fwdl/mf_apps_autoupdate/auto_update.txt; echo
for a in $(find x -iname '*.apk'); do echo "== $a"; aapt dump badging "$a" 2>/dev/null | grep -E "^package|sdkVersion|^application-label:|uses-permission" | head -20; done
find x -type f ! -iname '*.apk' | head
