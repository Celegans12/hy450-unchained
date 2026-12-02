#!/bin/bash
R=~/fwdl/repos/allwinner-h713-linux; cd $R
echo "== gpu.md"; sed -n '1,80p' docs/subsystems/gpu.md | cut -c1-400
echo "== video.md"; grep -nE "request|stateless|VA-API|v4l2|ffmpeg|drm_prime|dma.?buf|zero|copy|NV12|tiled|format" docs/subsystems/video.md | cut -c1-300 | head -30
echo "== warp"; sed -n '1,40p' docs/tools/h713-warp.md | cut -c1-400
