X=~/fwdl/hy350max_h713_apctv/x
ls -la "$X"
IMG=$(ls "$X"/*.img | head -1)
python3 -I <project>/device-audit/awimg_list.py "$IMG" | head -70
