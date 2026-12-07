/*
 * Copyright (C) 2026 hy450-unchained
 *
 * SPDX-License-Identifier: Apache-2.0
 *
 * Android glue for hy450::audio::OutputEq inside the primary output stream of the audio HAL:
 * reads the sound mode from system properties (re-read only when some property changed) and
 * runs the EQ on the PCM the stream is about to write. Not thread-safe: one instance per
 * stream, used on that stream's worker thread only.
 *
 *   persist.vendor.audio.hy450.sound_mode   standard | music | movie | news | user  (standard)
 *   persist.vendor.audio.hy450.user_eq      seven gains 0..100, 50 = 0 dB (50,50,50,50,50,50,50)
 *   persist.vendor.audio.hy450.highpass_hz  speaker high-pass, 0 = off                (0)
 */

#pragma once

#include <cstddef>
#include <cstdint>

#include <tinyalsa/asoundlib.h>

#include "hy450_output_eq.h"

namespace hy450::audio {

class Hy450OutputProcessor {
  public:
    // Processes 'frames' interleaved frames in place. Formats other than S16, S32, S24_LE
    // (24-in-32) and FLOAT pass unchanged.
    void process(void* buffer, size_t frames, enum pcm_format format, int channels,
                 int sampleRate);

  private:
    void refreshSettings(int channels, int sampleRate);

    OutputEq mEq;
    uint32_t mPropertySerial = 0;
    bool mHaveSettings = false;
    int mChannels = 0;
    int mSampleRate = 0;
};

}  // namespace hy450::audio
