/*
 * Copyright (C) 2026 hy450-unchained
 *
 * SPDX-License-Identifier: Apache-2.0
 *
 * Output EQ for the HY450 speaker: stock's "sound modes" (a 7-band graphic EQ with the
 * Standard/Music/Movie/News/User presets of the stock audio_config.ini), done in the audio HAL's
 * output path instead of in the MSP DSP (whose EQ registers mainline does not expose).
 *
 * Plain C++17, no Android dependencies, so it is unit-tested on the host (audio/test). The
 * Android glue (properties, PCM formats) is Hy450OutputProcessor.
 *
 * Design:
 *  - Standard mode (stock's default, all bands 50 = 0 dB) is an exact bypass: no samples are
 *    touched, so the default build sounds bit-identical to a build without this code.
 *  - Gains follow stock's scale: 0..100 = -12..+12 dB, 50 = 0 dB (audio_config.ini comment
 *    "-12db ~ 12db(0 ~ 100)").
 *  - Headroom: the peak of the combined response is taken off the input first (stock calls its
 *    input gain "prescale"), so a boost cannot clip; the EQ only shapes, it adds no loudness.
 *  - Seven RBJ peaking biquads (transposed direct form II, double state, block-wise per filter).
 */

#pragma once

#include <array>
#include <cstddef>
#include <cstdint>
#include <string>

namespace hy450::audio {

constexpr int kEqBands = 7;

enum class SoundMode { kStandard = 0, kMusic, kMovie, kNews, kUser };

struct EqSettings {
    SoundMode mode = SoundMode::kStandard;
    // Stock scale 0..100 (50 = 0 dB), used in kUser mode only.
    std::array<int, kEqBands> userGains{{50, 50, 50, 50, 50, 50, 50}};
    // Optional speaker-protection high-pass, 0 = off (stock has none that we know of).
    int highPassHz = 0;

    bool operator==(const EqSettings& o) const {
        return mode == o.mode && userGains == o.userGains && highPassHz == o.highPassHz;
    }
    bool operator!=(const EqSettings& o) const { return !(*this == o); }
};

// "standard", "music", "movie", "news", "user" (or 0..4); anything else -> standard.
SoundMode parseSoundMode(const std::string& s);
const char* soundModeName(SoundMode m);
// "50,50,..." -> gains clamped to 0..100; missing entries stay 50. Returns false on junk.
bool parseGains(const std::string& s, std::array<int, kEqBands>* out);
// The band gains of a mode on stock's 0..100 scale (stock audio_config.ini [AudioMode]).
std::array<int, kEqBands> modeGains(const EqSettings& s);
// Stock scale to dB: (g - 50) * 12 / 50.
float stockGainToDb(int g);
// Centre frequencies of the seven bands (ours, see the .cpp).
const std::array<float, kEqBands>& bandFrequencies();

class OutputEq {
  public:
    static constexpr int kMaxChannels = 8;

    // Returns true if the settings change anything (false = exact bypass).
    bool configure(const EqSettings& settings, int sampleRate, int channels);
    bool active() const { return mActive; }
    float preampDb() const { return mPreampDb; }

    // In place, interleaved.
    void process(int16_t* samples, size_t frames);
    void process(float* samples, size_t frames);
    // 32-bit containers: Q31 (PCM_FORMAT_S32_LE) or 8.24 / 24-in-32 (shift = 8).
    void processInt32(int32_t* samples, size_t frames, int fractionalBits);

    // Magnitude response in dB at frequency f (for tests and the wiki table).
    double responseDb(double f) const;

  private:
    struct Biquad {
        double b0 = 1, b1 = 0, b2 = 0, a1 = 0, a2 = 0;
    };
    struct State {
        double z1 = 0, z2 = 0;
    };
    static constexpr size_t kBlockFrames = 256;

    // Runs the preamp and every filter over mBlock (planar, frames <= kBlockFrames).
    void processBlock(size_t frames);
    void resetState();
    double filterResponseDb(double f) const;  // filters only, no preamp

    bool mActive = false;
    int mSampleRate = 48000;
    int mChannels = 2;
    double mPreamp = 1.0;
    float mPreampDb = 0.0f;
    int mNumFilters = 0;
    std::array<Biquad, kEqBands + 1> mFilters{};  // bands + optional high-pass
    std::array<std::array<State, kEqBands + 1>, kMaxChannels> mState{};
    EqSettings mSettings{};
    std::array<std::array<double, kBlockFrames>, kMaxChannels> mBlock{};
};

}  // namespace hy450::audio
