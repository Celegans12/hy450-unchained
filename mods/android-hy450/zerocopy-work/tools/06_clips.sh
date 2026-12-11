#!/bin/bash
# Test clips for the V2 zero-copy round (Git Bash on Windows, ffmpeg 8.1.1 from winget).
# 10 s 1080p30 testsrc2 + noise (moving detail, like the format survey), GOP 30 so the seek test lands on a
# keyframe at 1 s; HEVC 4K; two resolution-change clips (720p -> 1080p mid-stream).
set -e
cd "$(dirname "$0")/.."
mkdir -p clips && cd clips
SRC1080="testsrc2=size=1920x1080:rate=30,noise=alls=12:allf=t"
SRC720="testsrc2=size=1280x720:rate=30,noise=alls=12:allf=t"
SRC4K="testsrc2=size=3840x2160:rate=30,noise=alls=12:allf=t"
F="ffmpeg -hide_banner -loglevel error -y"

[ -f h264_1080p.mp4 ] || $F -f lavfi -i "$SRC1080" -t 10 -c:v libx264 -preset veryfast -profile:v high -b:v 10M -maxrate 12M -bufsize 20M -g 30 -pix_fmt yuv420p h264_1080p.mp4
[ -f hevc_1080p.mp4 ] || $F -f lavfi -i "$SRC1080" -t 10 -c:v libx265 -preset veryfast -x265-params keyint=30:log-level=error -pix_fmt yuv420p -tag:v hvc1 hevc_1080p.mp4
[ -f vp8_1080p.webm ] || $F -f lavfi -i "$SRC1080" -t 10 -c:v libvpx -deadline realtime -cpu-used 8 -b:v 6M -g 30 vp8_1080p.webm
[ -f vp9_1080p.webm ] || $F -f lavfi -i "$SRC1080" -t 10 -c:v libvpx-vp9 -deadline realtime -cpu-used 8 -row-mt 1 -b:v 6M -g 30 vp9_1080p.webm
[ -f av1_1080p.mp4 ] || $F -f lavfi -i "$SRC1080" -t 10 -c:v libsvtav1 -preset 10 -g 30 -pix_fmt yuv420p av1_1080p.mp4
[ -f hevc_2160p.mp4 ] || $F -f lavfi -i "$SRC4K" -t 10 -c:v libx265 -preset ultrafast -x265-params keyint=30:log-level=error -pix_fmt yuv420p -tag:v hvc1 hevc_2160p.mp4

# resolution change: H.264 in MPEG-TS (byte concatenation of two TS files), VP9 in WebM (concat demuxer)
if [ ! -f h264_reschange.ts ]; then
  $F -f lavfi -i "$SRC720" -t 3 -c:v libx264 -preset veryfast -b:v 8M -maxrate 10M -bufsize 16M -g 30 -pix_fmt yuv420p -f mpegts rc_a.ts
  $F -f lavfi -i "$SRC1080" -t 3 -c:v libx264 -preset veryfast -b:v 8M -maxrate 10M -bufsize 16M -g 30 -pix_fmt yuv420p -output_ts_offset 3 -f mpegts rc_b.ts
  cat rc_a.ts rc_b.ts > h264_reschange.ts && rm -f rc_a.ts rc_b.ts
fi
if [ ! -f vp9_reschange.webm ]; then
  $F -f lavfi -i "$SRC720" -t 3 -c:v libvpx-vp9 -deadline realtime -cpu-used 8 -b:v 4M -g 30 rc_a.webm
  $F -f lavfi -i "$SRC1080" -t 3 -c:v libvpx-vp9 -deadline realtime -cpu-used 8 -b:v 6M -g 30 rc_b.webm
  printf "file 'rc_a.webm'\nfile 'rc_b.webm'\n" > rc.txt
  $F -f concat -safe 0 -i rc.txt -c copy vp9_reschange.webm && rm -f rc_a.webm rc_b.webm rc.txt
fi
ls -la
