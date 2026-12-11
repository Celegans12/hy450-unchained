/*
 * Copyright 2022 Michael Goffioul <michael.goffioul@gmail.com>
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *      http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

#ifndef C2_FFMPEG_COMPONENT_COMMON_H
#define C2_FFMPEG_COMPONENT_COMMON_H

#include <android-base/properties.h>
#include <system/graphics.h>
#include <media/stagefright/foundation/MediaDefs.h>
#include "ffmpeg_utils.h"

namespace android {

typedef struct {
    const char* name;
    const char* mediaType;
    enum AVCodecID codecID;
} C2FFMPEGComponentInfo;

// HY450 (2026-12-07): decoded video goes out in the flexible YUV format, which Arm gralloc allocates as NV12:
// a plain copy instead of a deinterleave, and NV12 is a format the H713 display planes can scan out (YV12 is
// not, so every YV12 frame was composed by the GPU). persist.vendor.ffmpeg_codec2.yv12=true restores YV12.
static inline int ffmpeg_codec2_output_hal_format() {
    return base::GetBoolProperty("persist.vendor.ffmpeg_codec2.yv12", false) ? HAL_PIXEL_FORMAT_YV12
                                                                         : HAL_PIXEL_FORMAT_YCBCR_420_888;
}

} // namespace android

#endif // C2_FFMPEG_COMPONENT_COMMON_H
