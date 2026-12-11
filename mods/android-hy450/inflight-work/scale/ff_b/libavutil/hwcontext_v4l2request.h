/*
 * This file is part of FFmpeg.
 *
 * FFmpeg is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 2.1 of the License, or (at your option) any later version.
 *
 * FFmpeg is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public
 * License along with FFmpeg; if not, write to the Free Software
 * Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA 02110-1301 USA
 */

#ifndef AVUTIL_HWCONTEXT_V4L2REQUEST_H
#define AVUTIL_HWCONTEXT_V4L2REQUEST_H

#include <stdint.h>
#include <linux/videodev2.h>

/**
 * @file
 * An API-specific header for AV_HWDEVICE_TYPE_V4L2REQUEST.
 */

typedef struct AVV4L2RequestFramesContextInternal AVV4L2RequestFramesContextInternal;
struct AVFrame;

/**
 * HY450 external-buffer mode: one CAPTURE buffer supplied by the caller.
 */
typedef struct AVV4L2RequestExternalBuffer {
    /**
     * dma-buf fd of the buffer, owned by the caller and valid until the buffer is released.
     */
    int fd;

    /**
     * Identity of the memory behind fd (e.g. the dma-buf inode): the same id must mean the same memory.
     * A V4L2 CAPTURE slot stays bound to one id, so references (which V4L2 finds by slot) keep pointing
     * at the right memory.
     */
    uint64_t id;

    /**
     * Size of the dma-buf in bytes.
     */
    uint32_t size;

    /**
     * Caller's handle for this buffer, passed back to ext_release_buffer().
     */
    void *opaque;
} AVV4L2RequestExternalBuffer;

/**
 * V4L2 Request API device context, allocated as AVHWDeviceContext.hwctx (HY450: made public).
 *
 * HY450 external-buffer mode (zero-copy decode): when ext_probe_format, ext_get_buffer and
 * ext_release_buffer are set before the decoder creates its frames context, the CAPTURE queue uses
 * V4L2_MEMORY_DMABUF and every frame is decoded into a buffer the caller supplies (e.g. one the display can
 * scan out). Frames of such a context carry that buffer in frame->data[2], see
 * av_v4l2request_frame_external(). When the probe refuses or the driver cannot take the caller's layout,
 * the frames context uses its own MMAP buffers as before.
 */
typedef struct AVV4L2RequestDeviceContext {
    /**
     * Called once per frames context with the CAPTURE format the driver chose (V4L2 pixelformat, width and
     * height including the driver's alignment). Return 0 and the layout of the buffers ext_get_buffer() will
     * hand out (luma pitch in bytes, byte offset of the chroma plane, buffer size), or a negative value to
     * keep the frames context on MMAP buffers. Only single-plane NV12 is offered.
     */
    int (*ext_probe_format)(void *opaque, uint32_t pixelformat, uint32_t width, uint32_t height,
                            uint32_t *pitch, uint32_t *chroma_offset, uint32_t *size);

    /**
     * Fill buf with a buffer to decode the next frame into. Return 0 or a negative AVERROR.
     */
    int (*ext_get_buffer)(void *opaque, AVV4L2RequestExternalBuffer *buf);

    /**
     * Give a buffer back once no frame references it and the decoder no longer writes into it. May run on
     * any thread and after the codec context is closed, so it only gets the buffer's own opaque.
     */
    void (*ext_release_buffer)(void *buffer_opaque);

    void *ext_opaque;

    /**
     * HY450 frames in flight: when set (before the frames context is created), the decoder returns frames in
     * the caller's buffers without waiting for the hardware to finish them, so the next picture can be
     * queued while the previous one is still being decoded. The caller must then call
     * av_v4l2request_frame_wait() before the picture is read or handed on.
     */
    int ext_async;

    /**
     * HY450 scale-down: largest picture the caller wants (e.g. the display size), 0 = no limit. When a
     * stream's visible picture is larger and the driver can scale (cedrus on the H713: H.264, HEVC), the
     * decoder writes it scaled to fit inside max_width x max_height with the aspect kept, and the frames
     * context, the frames and their width/height are that size. Set before the frames context is created.
     */
    uint32_t max_width;
    uint32_t max_height;
} AVV4L2RequestDeviceContext;

/**
 * HY450 frames in flight: wait until the hardware has finished decoding the frame (a no-op for frames
 * that were already waited for, frames in decoder buffers, and frames of a decoder session that has
 * ended). Call it on the thread that drives the decoder. Returns 0, or a negative AVERROR when decoding
 * failed or timed out (the picture is then not valid).
 */
int av_v4l2request_frame_wait(const struct AVFrame *frame);

/**
 * HY450: the caller's buffer a V4L2 request frame (AV_PIX_FMT_DRM_PRIME) was decoded into, or NULL when it
 * lives in a buffer of the decoder (MMAP mode). data[0] = DRM descriptor, data[1] = CAPTURE slot,
 * data[2] = external buffer.
 */
#define av_v4l2request_frame_external(frame) ((AVV4L2RequestExternalBuffer *)(frame)->data[2])

/**
 * V4L2 Request API frames context.
 *
 * This struct is allocated as AVHWFramesContext.hwctx
 */
typedef struct AVV4L2RequestFramesContext {
    /**
     * Internal context for the initialized V4L2 stateless decoder/encoder session.
     */
    AVV4L2RequestFramesContextInternal *internal;

    /**
     * V4L2_PIX_FMT_* coded pixel format to set on the OUTPUT queue (decoders)
     * or the CAPTURE queue (encoders) during initialization.
     *
     * This field must be set by caller before av_hwframe_ctx_init() is called.
     */
    uint32_t pixelformat;

    /**
     * Optional bit depth of the frame pixel format, e.g. 8 or 10.
     *
     * This field should be set by caller before av_hwframe_ctx_init() is called,
     * the field will be updated to match the selected frame pixel format after
     * successful initialization.
     */
    uint32_t bit_depth;

    /**
     * Optional codec-specific extended controls to be set during initialization.
     *
     * These fields should be set by caller before av_hwframe_ctx_init() is called,
     * fields are reset to NULL and 0 after successful initialization.
     */
    struct v4l2_ext_control *init_controls;
    int nb_init_controls;

    /**
     * HY450 scale-down: visible picture size inside the coded size (avctx->width/height), what the
     * scaler reads. 0 = the coded size. Set by the decoder before initialization.
     */
    uint32_t visible_width;
    uint32_t visible_height;
} AVV4L2RequestFramesContext;

#endif /* AVUTIL_HWCONTEXT_V4L2REQUEST_H */
