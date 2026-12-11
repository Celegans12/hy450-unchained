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

#ifndef C2_FFMPEG_VIDEO_DECODE_COMPONENT_H
#define C2_FFMPEG_VIDEO_DECODE_COMPONENT_H

#include <deque>
#include <utility>
#include <SimpleC2Component.h>
#include "C2FFMPEGCommon.h"
#include "C2FFMPEGVideoDecodeInterface.h"

struct AVV4L2RequestExternalBuffer;

namespace android {

typedef std::pair<uint64_t, uint64_t> PendingWork;

class C2FFMPEGVideoDecodeComponent : public SimpleC2Component {
public:
    explicit C2FFMPEGVideoDecodeComponent(
        const C2FFMPEGComponentInfo* componentInfo,
        const std::shared_ptr<C2FFMPEGVideoDecodeInterface>& intf);
    virtual ~C2FFMPEGVideoDecodeComponent();

protected:
    c2_status_t onInit() override;
    c2_status_t onStop() override;
    void onReset() override;
    void onRelease() override;
    c2_status_t onFlush_sm() override;
    void process(
        const std::unique_ptr<C2Work> &work,
        const std::shared_ptr<C2BlockPool> &pool) override;
    c2_status_t drain(
        uint32_t drainMode,
        const std::shared_ptr<C2BlockPool> &pool) override;

private:
    c2_status_t initDecoder();
    c2_status_t openDecoder();
    void deInitDecoder();
    c2_status_t processCodecConfig(C2ReadView* inBuffer);
    c2_status_t sendInputBuffer(C2ReadView* inBuffer, int64_t timestamp);
    c2_status_t receiveFrame(bool* hasPicture);
    c2_status_t getOutputBuffer(C2GraphicView* outBuffer);
    c2_status_t outputFrame(
        const std::unique_ptr<C2Work> &work,
        const std::shared_ptr<C2BlockPool> &pool);

    void pushPendingWork(const std::unique_ptr<C2Work>& work);
    void popPendingWork(const std::unique_ptr<C2Work>& work);
    void prunePendingWorksUntil(const std::unique_ptr<C2Work>& work);

    // HY450 V2 zero-copy decode: the V4L2 decoder writes straight into output-pool blocks
    void zcSetup();
    c2_status_t zcFetchBlock(uint32_t width, uint32_t height, std::shared_ptr<C2GraphicBlock>* block);
    int zcProbe(uint32_t width, uint32_t height, uint32_t* pitch, uint32_t* chromaOffset, uint32_t* size);
    int zcGetBuffer(AVV4L2RequestExternalBuffer* buf);
    static int zcProbeFormat(void* opaque, uint32_t pixelformat, uint32_t width, uint32_t height,
                             uint32_t* pitch, uint32_t* chromaOffset, uint32_t* size);
    static int zcGetBufferCb(void* opaque, AVV4L2RequestExternalBuffer* buf);
    static void zcReleaseBufferCb(void* bufferOpaque);

    // HY450 frames in flight: zero-copy frames are held back (unfinished) until later frames are queued
    c2_status_t zcQueueFrame(const std::unique_ptr<C2Work>& work, const std::shared_ptr<C2BlockPool>& pool);
    c2_status_t zcOutputHeld(const std::unique_ptr<C2Work>& work, const std::shared_ptr<C2BlockPool>& pool,
                             size_t keep);
    void zcDropHeld();

private:
    const C2FFMPEGComponentInfo* mInfo;
    std::shared_ptr<C2FFMPEGVideoDecodeInterface> mIntf;
    enum AVCodecID mCodecID;
    AVCodecContext* mCtx;
    struct SwsContext *mImgConvertCtx;
    AVFrame* mFrame;
    AVPacket* mPacket;
    bool mFFMPEGInitialized;
    bool mCodecAlreadyOpened;
    bool mExtradataReady;
    bool mEOSSignalled;
    std::deque<PendingWork> mPendingWorkQueue;

    // HY450 V2 zero-copy decode
    std::shared_ptr<C2BlockPool> mOutputPool;  // pool of the work being decoded (used by the decoder callbacks)
    bool mZcEnabled;      // callbacks installed on the V4L2 request device of this session
    bool mZcActive;       // the current frames context probed our blocks: allocate at mZcWidth x mZcHeight
    uint32_t mZcWidth;
    uint32_t mZcHeight;
    uint64_t mZcFrames;   // frames handed out without a copy
    uint64_t mZcCopies;   // frames of a zero-copy session that still needed a copy (shown twice)
    uint32_t mZcInflight; // frames held back so the engine has the next request queued (0 = wait per frame)
    std::deque<AVFrame*> mZcHeld;  // decoded frames, oldest first; the hardware may still be writing them
};

} // namespace android

#endif // C2_FFMPEG_VIDEO_DECODE_COMPONENT_H
