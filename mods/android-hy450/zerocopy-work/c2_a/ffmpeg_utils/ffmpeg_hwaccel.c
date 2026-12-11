#define DEBUG_HWACCEL 0
#define LOG_TAG "HWACCEL"
#include <cutils/log.h>
#include <cutils/properties.h>

#include <fcntl.h>
#include <pthread.h>
#include <stdio.h>
#include <string.h>
#include <sys/ioctl.h>
#include <unistd.h>
#include <linux/videodev2.h>

#include "ffmpeg_hwaccel.h"
#include "libavutil/opt.h"

// HY450: does any V4L2 memory-to-memory device take this coded format on its OUTPUT queue? Used for AV1,
// which only the H713's AV1 core (hantro) decodes; cedrus answers no. Opens /dev/video0..63 directly (no
// directory listing, so the codec service needs nothing beyond the video_device access cedrus already uses).
static int v4l2_m2m_has_output_format(uint32_t pixelformat) {
    int found = 0;
    for (int n = 0; n < 64 && !found; n++) {
        char path[32];
        struct v4l2_capability cap;
        int fd;
        snprintf(path, sizeof(path), "/dev/video%d", n);
        fd = open(path, O_RDWR | O_NONBLOCK | O_CLOEXEC);
        if (fd < 0)
            continue;
        memset(&cap, 0, sizeof(cap));
        if (ioctl(fd, VIDIOC_QUERYCAP, &cap) == 0) {
            uint32_t caps = (cap.capabilities & V4L2_CAP_DEVICE_CAPS) ? cap.device_caps : cap.capabilities;
            uint32_t type = (caps & V4L2_CAP_VIDEO_M2M_MPLANE) ? V4L2_BUF_TYPE_VIDEO_OUTPUT_MPLANE :
                            (caps & V4L2_CAP_VIDEO_M2M) ? V4L2_BUF_TYPE_VIDEO_OUTPUT : 0;
            for (uint32_t i = 0; type && !found; i++) {
                struct v4l2_fmtdesc fmt;
                memset(&fmt, 0, sizeof(fmt));
                fmt.index = i;
                fmt.type = type;
                if (ioctl(fd, VIDIOC_ENUM_FMT, &fmt) < 0)
                    break;
                found = fmt.pixelformat == pixelformat;
            }
        }
        close(fd);
    }
    return found;
}

static pthread_once_t av1_hw_once = PTHREAD_ONCE_INIT;
static int av1_hw_present;

static void av1_hw_probe(void) {
    av1_hw_present = v4l2_m2m_has_output_format(V4L2_PIX_FMT_AV1_FRAME);
    ALOGI("V4L2 AV1 decoder %s", av1_hw_present ? "present" : "absent");
}

const AVCodec *ffmpeg_hwaccel_find_decoder(AVCodecContext *avctx) {
    if (avctx->codec_id == AV_CODEC_ID_AV1 &&
        property_get_bool("persist.vendor.ffmpeg_codec2.v4l2.request", 0) &&
        property_get_bool("persist.vendor.ffmpeg_codec2.v4l2.av1", 1)) {
        // The H713 core decodes AV1 profile 0 (Main) at 8 and 10 bit, but the v4l2request hwcontext has no
        // transfer format for its 10-bit output (P010 with LSB-aligned samples), and ffmpeg's own "av1"
        // decoder has no software path. So an av1C (ISO-BMFF/Matroska CodecPrivate: marker 1, version 1)
        // that says profile != 0 or high_bitdepth keeps the stream on libdav1d. Without an av1C (raw OBUs
        // or no csd) the stream is taken as 8-bit Main, which is what YouTube serves to SDR displays.
        const uint8_t *x = avctx->extradata;
        int hw_ok = 1;
        if (x && avctx->extradata_size >= 4 && x[0] == 0x81) {
            int profile = x[1] >> 5;
            int high_bitdepth = (x[2] >> 6) & 1;
            if (profile != 0 || high_bitdepth) {
                ALOGI("AV1 profile %d high_bitdepth %d: software (dav1d)", profile, high_bitdepth);
                hw_ok = 0;
            }
        }
        pthread_once(&av1_hw_once, av1_hw_probe);
        if (hw_ok && av1_hw_present) {
            const AVCodec *c = avcodec_find_decoder_by_name("av1");
            if (c)
                return c;
        }
    }
    return avcodec_find_decoder(avctx->codec_id);
}

int ffmpeg_hwaccel_init(AVCodecContext *avctx) {
    // HY450: the V4L2 stateless (request API) decoders of the FFmpeg v4l2request hwaccel (LibreELEC series)
    // for every codec the Cedrus VPU takes: persist.vendor.ffmpeg_codec2.v4l2.request=true. The old switch
    // (persist.vendor.ffmpeg_codec2.v4l2.h265, the Raspberry Pi HEVC decoder) still enables HEVC alone.
    int request = property_get_bool("persist.vendor.ffmpeg_codec2.v4l2.request", 0);
    switch (avctx->codec_id) {
    case AV_CODEC_ID_H264:
    case AV_CODEC_ID_MPEG2VIDEO:
    case AV_CODEC_ID_VP8:
    case AV_CODEC_ID_VP9:
        if (!request)
            return 0;
        break;
    case AV_CODEC_ID_AV1:
        // Only ffmpeg's own "av1" decoder takes a hwaccel (libdav1d has none); ffmpeg_hwaccel_find_decoder()
        // chose it only when the V4L2 AV1 hardware is there and the stream fits it.
        if (!request || !avctx->codec || strcmp(avctx->codec->name, "av1") != 0)
            return 0;
        break;
    case AV_CODEC_ID_HEVC:
        if (!request && !property_get_bool("persist.vendor.ffmpeg_codec2.v4l2.h265", 0))
            return 0;
        break;
    default:
        return 0;
    }

    // Find codec information. At this point, AVCodecContext.codec may not be
    // set yet, so retrieve our own version using AVCodecContext.codec_id.
    // HY450: prefer the decoder the component chose (for AV1 that is "av1", not the first-listed libdav1d).
    const AVCodec* codec = avctx->codec ? avctx->codec : avcodec_find_decoder(avctx->codec_id);
    if (!codec) {
        ALOGE("ffmpeg_hwaccel_init: codec not found = %d", avctx->codec_id);
        return 0;
    }

    // Find a working HW configuration for this codec.
    for (int i = 0;; i++) {
        const AVCodecHWConfig* config = avcodec_get_hw_config(codec, i);
        if (!config) {
            // No more HW configs available.
            break;
        }

        // Try to initialize HW device.
        if (av_hwdevice_ctx_create(&avctx->hw_device_ctx, config->device_type, NULL, NULL, 0) < 0) {
            // Initialization failed, skip this HW config.
            ALOGD_IF(DEBUG_HWACCEL, "ffmpeg_hwaccel_init: failed to initialize HW device %s",
                     av_hwdevice_get_type_name(config->device_type));
            continue;
        }

        // Use refcounted frames.
        av_opt_set_int(avctx, "refcounted_frames", 1, 0);
        // Don't use multithreading.
        avctx->thread_count = 1;

        // HW device created, stop here.
        ALOGD("ffmpeg_hwaccel_init: %p [%s], hw device = %s", avctx, codec->name,
              av_hwdevice_get_type_name(config->device_type));
        break;
    }

    if (!avctx->hw_device_ctx) {
        ALOGD("ffmpeg_hwaccel_init: no HW accel found for codec = %s", codec->name);
    }

    return 0;
}

void ffmpeg_hwaccel_deinit(AVCodecContext *avctx __unused) {
}

int ffmpeg_hwaccel_get_frame(AVCodecContext *avctx, AVFrame *frame) {
    if (!frame->hw_frames_ctx) {
        // Frame is not hw-accel
        return 0;
    }

    AVFrame* output;
    int err;

    output = av_frame_alloc();
    if (!output) {
        return AVERROR(ENOMEM);
    }

    // Map the decoded frame for reading (zero-copy: the component's swscale reads the decoder's NV12 buffer
    // directly and writes the output block). The transfer path below copied every frame into a freshly
    // allocated buffer first: one extra 1080p copy plus page faults and zeroing per frame, about half of the
    // service's CPU during 1080p VP9 (simpleperf on the HY450, 2026-12-07). The mapping keeps a reference to
    // the decoder frame until the next frame replaces it. Fall back to the copy when mapping is not offered.
    output->format = AV_PIX_FMT_NONE;
    err = av_hwframe_map(output, frame, AV_HWFRAME_MAP_READ);
    if (err < 0) {
        av_frame_unref(output);
        // Let the hwcontext pick its first transfer format (the decoder output, e.g. NV12 from Cedrus): the
        // v4l2request hwcontext copies without converting, and the component converts to YUV420P with swscale.
        err = av_hwframe_transfer_data(output, frame, 0);
    }
    if (err < 0) {
        ALOGE("ffmpeg_hwaccel_get_frame failed to transfer data: %s (%08x)",
              av_err2str(err), err);
        goto fail;
    }

    err = av_frame_copy_props(output, frame);
    if (err < 0) {
        ALOGE("ffmpeg_hwaccel_get_frame failed to copy frame properties: %s (%08x)",
              av_err2str(err), err);
        goto fail;
    }

    av_frame_unref(frame);
    av_frame_move_ref(frame, output);
    av_frame_free(&output);

    return 0;

fail:
    av_frame_free(&output);
    return err;
}
