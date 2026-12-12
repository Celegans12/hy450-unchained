. <project>/re/afbc/direct/env.sh
S=~/build/h713/mainline/patches/kernel
T=$W/chain; rm -rf $T; mkdir -p $T/drivers/staging/media/sunxi/cedrus
cp $W/cedrus-base/* $T/drivers/staging/media/sunxi/cedrus/
cd $T && patch -p1 -s < $S/0924-*.patch && patch -p1 -s < $S/0940-*.patch && echo applied
grep -q cedrus_mpeg4 drivers/staging/media/sunxi/cedrus/Makefile && echo "mpeg4 in makefile"
podman exec h713-build bash -c "make -C /work/mainline/build/$(basename $K) ARCH=arm64 LLVM=1 M=/work/afbc-direct/chain/drivers/staging/media/sunxi/cedrus CONFIG_VIDEO_SUNXI_CEDRUS=m modules" 2>&1 | grep -E "error|warning|LD \[M\]" | head
echo "0940-media-cedrus-h713-afbc-capture-format-for-8-bit-h265.patch" >> $S/series
echo "0941-drm-h713-afbd-afbc-frames-of-the-video-engine-on-the-video-plane.patch" >> $S/series
tail -3 $S/series
