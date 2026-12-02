#!/system/bin/sh
# Read-only: logs from the last TvdVideo HEVC attempt (logcat was cleared right before it).
logcat -d | grep -iE "tvdvideo|cedarc|awplayer|xplayer|MediaPlayer|NuPlayer|OMX|ACodec|MediaCodec|vdecoder|unsupport|not support|denied|EPERM|Permission|ion|cedar|hy450fix" | grep -vE "BufferQueue|Choreographer" | head -80
echo "== kernel"
dmesg | grep -iE "hy450fix|cedar|ve:|sunxi.ve|ion" | tail -15
echo "== device nodes"
ls -l /dev/cedar_dev /dev/cedar_go /dev/ion /dev/dma_heap 2>&1
grep "^target cedar" /proc/hy450fix; head -1 /proc/hy450fix
