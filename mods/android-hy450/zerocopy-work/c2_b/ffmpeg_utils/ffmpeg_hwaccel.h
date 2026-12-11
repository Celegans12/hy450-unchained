#ifndef FFMPEG_HWACCEL_H
#define FFMPEG_HWACCEL_H

#ifdef __cplusplus
extern "C" {
#endif

#include "libavcodec/avcodec.h"

extern int  ffmpeg_hwaccel_init(AVCodecContext *avctx);
extern void ffmpeg_hwaccel_deinit(AVCodecContext *avctx);
extern int  ffmpeg_hwaccel_get_frame(AVCodecContext *avctx, AVFrame *frame);
// HY450: the decoder to open for avctx->codec_id (picks ffmpeg's own "av1" decoder when the V4L2 AV1
// hardware can take the stream, else what avcodec_find_decoder() returns, i.e. libdav1d for AV1).
extern const AVCodec *ffmpeg_hwaccel_find_decoder(AVCodecContext *avctx);

#ifdef __cplusplus
};
#endif

#endif
