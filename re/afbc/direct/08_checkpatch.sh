. <project>/re/afbc/direct/env.sh
S=~/build/h713/mainline/patches/kernel
T=$(mktemp -d); mkdir -p $T/drivers/staging/media/sunxi/cedrus $T/drivers/gpu/drm/tiny
cp $W/cedrus-base/* $T/drivers/staging/media/sunxi/cedrus/ 2>/dev/null
cp $W/afbd-base/sun50i-h713-afbd.c $T/drivers/gpu/drm/tiny/
cd $T
echo "== 0940 on 0922+0923+0925:"; patch -p1 --dry-run -s < $R/0940-*.patch && echo clean
echo "== 0941 on running afbd:"; patch -p1 --dry-run -s < $R/0941-*.patch && echo clean
echo "== 0924 (MPEG-4) then 0940:"; patch -p1 -s < $S/0924-*.patch 2>&1 | tail -3; patch -p1 --dry-run < $R/0940-*.patch | grep -iE "fuzz|offset|FAILED|reject" ; echo done
echo "== 0930 then 0941:"; cp $W/afbd-base/sun50i-h713-afbd.c drivers/gpu/drm/tiny/; patch -p1 -s --dry-run < $S/0930-*.patch 2>&1 | tail -3; patch -p1 -s < $S/0930-*.patch >/dev/null 2>&1; patch -p1 --dry-run < $R/0941-*.patch | grep -iE "fuzz|offset|FAILED|reject"; echo done
rm -rf $T
