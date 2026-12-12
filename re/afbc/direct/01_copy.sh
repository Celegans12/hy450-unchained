. <project>/re/afbc/direct/env.sh
mkdir -p $W/afbd; cd $W
cp $K/drivers/gpu/drm/tiny/sun50i-h713-afbd.c afbd/
grep -n "h713" $K/drivers/gpu/drm/tiny/Makefile
ls $K/drivers/gpu/drm/tiny/ | grep -i h713
wc -l afbd/*.c
