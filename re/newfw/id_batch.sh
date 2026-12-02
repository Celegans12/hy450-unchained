for d in mf_hy450 mf_hy310 mf_hy300pro_h713 mf_l018; do
  cd ~/fwdl/$d; ls -la *.zip | awk '{print $5, $9}'
  python3 -I -c "import zipfile,sys; z=zipfile.ZipFile(sys.argv[1]); z.extractall('x')" *.zip 2>&1 | tail -1
  IMG=$(find x -iname '*.img' -size +100M | head -1); echo "== $d: $IMG"
  [ -n "$IMG" ] && bash <project>/re/newfw/str_id.sh "$IMG"
done
