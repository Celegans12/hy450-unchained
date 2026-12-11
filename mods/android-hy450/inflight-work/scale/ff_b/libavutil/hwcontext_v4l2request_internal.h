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

#ifndef AVUTIL_HWCONTEXT_V4L2REQUEST_INTERNAL_H
#define AVUTIL_HWCONTEXT_V4L2REQUEST_INTERNAL_H

#include <pthread.h>

#include "buffer.h"
#include "hwcontext_v4l2request.h"

/**
 * @file
 * FFmpeg internal API-specific header for AV_HWDEVICE_TYPE_V4L2REQUEST.
 */

/**
 * Internal context for the initialized V4L2 stateless decoder/encoder session.
 */
struct AVV4L2RequestFramesContextInternal {
    /**
     * Media device file descriptor of the initialized session.
     */
    int media_fd;

    /**
     * Video device file descriptor of the initialized session.
     */
    int video_fd;

    /**
     * Details of the initialized CAPTURE and OUTPUT queues.
     */
    struct {
        /**
         * V4L2 buffer format.
         */
        struct v4l2_format format;

        /**
         * V4L2 buffer capabilities flags.
         */
        uint32_t capabilities;

        /**
        * Buffer pool of allocated V4L2 buffers.
        *
        * AVBufferRef.data points to a struct v4l2_buffer for the created buffer.
        */
        AVBufferPool *pool;

        /**
         * HY450: V4L2_MEMORY_MMAP, or V4L2_MEMORY_DMABUF for CAPTURE in external-buffer mode.
         */
        uint32_t memory;
    } capture, output;

    /**
     * HY450 external-buffer mode: CAPTURE slots (V4L2 buffer index = position) and the caller's memory
     * bound to each. A slot keeps its dma-buf attached after DQBUF, and V4L2 finds references by slot, so a
     * slot only changes memory when no frame uses it. ext_lock guards the table (frames are freed on any
     * thread).
     */
    int external;
    int nb_ext_slots;
    uint64_t ext_clock;
    pthread_mutex_t ext_lock;
    struct {
        uint64_t id;          ///< identity of the bound memory, 0 = never bound
        int fd;               ///< fd to queue (valid while live), -1 when idle
        int live;             ///< a frame uses the slot
        void *deferred;       ///< buffer whose frame is gone but which V4L2 still owned at that moment
        uint64_t last_use;
    } ext_slot[48];

    /**
     * HY450 frames in flight: ext_async copies the device context's switch for this session; ext_wait is
     * set by the decoder (hwaccel) while it owns the queues and waits on one CAPTURE slot. NULL once the
     * decoder session ended: it waited for every request then.
     */
    int ext_async;
    int (*ext_wait)(void *ctx, uint32_t index);
    void *ext_wait_ctx;
};

/**
 * HY450: dma-buf fd to queue on CAPTURE slot index in external-buffer mode, -1 otherwise.
 */
static inline int ff_v4l2request_capture_fd(AVV4L2RequestFramesContextInternal *fctxi, uint32_t index)
{
    if (!fctxi->external || index >= (uint32_t)fctxi->nb_ext_slots)
        return -1;
    return fctxi->ext_slot[index].fd;
}

#endif /* AVUTIL_HWCONTEXT_V4L2REQUEST_INTERNAL_H */
