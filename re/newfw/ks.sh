cd ~/fwdl/mf_apps/x
cat module.prop; echo; echo ====README; cat LEIA-ME.md; echo ====service; cat service.sh; echo ====pfd; cat post-fs-data.sh; echo ====common; cat common.sh; echo ====action; cat action.sh; echo ====keystone; head -c 3000 system/bin/keystone
echo; echo ====hy320_color; python3 -I -c "import zipfile; z=zipfile.ZipFile('Apps/hy320_color_control.zip'); [print(i.filename,i.file_size) for i in z.infolist()]"
echo ====HY320 header; head -c 64 "$HOME/fwdl/mf_hy320/x/Custom Firmware HY320/HY320_user_public_Root_By_Marcal.img" | xxd | head -4
