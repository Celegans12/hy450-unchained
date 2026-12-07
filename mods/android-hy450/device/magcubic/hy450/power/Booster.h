/*
 * HY450 Power HAL: the part that actually changes the hardware.
 *
 * One timer thread owns every write, so boosts from binder threads never block on sysfs and always end on time:
 *  - CPU floor (cpufreq policy0 scaling_min_freq): raised for a key press (INTERACTION) or an app launch (LAUNCH),
 *    back to the hardware minimum when the boost expires. The cap (scaling_max_freq, init.hy450.rc) still applies.
 *  - Per-thread uclamp.min (sched_setattr) for the render threads of ADPF hint sessions that run late.
 * Screen off (Mode::INTERACTIVE false) cancels everything at once.
 */
#pragma once

#include <chrono>
#include <condition_variable>
#include <map>
#include <mutex>
#include <thread>
#include <vector>

namespace aidl::android::hardware::power::impl::hy450 {

class Booster {
  public:
    using Clock = std::chrono::steady_clock;

    static Booster& get();

    // CPU floor at freqKhz until now + duration (a longer or higher boost extends/raises it).
    void boostCpu(uint32_t freqKhz, std::chrono::milliseconds duration);
    // Launch boost: held until endLaunch() or the safety timeout.
    void beginLaunch();
    void endLaunch();
    // Per-thread uclamp.min (0..1024) until now + duration.
    void boostThreads(const std::vector<int32_t>& tids, uint32_t uclampMin, std::chrono::milliseconds duration);
    void dropThreads(const std::vector<int32_t>& tids);
    void setInteractive(bool interactive);

    static constexpr uint32_t kInteractionKhz = 1200000;
    static constexpr uint32_t kLaunchKhz = 1320000;
    static constexpr std::chrono::milliseconds kDefaultInteraction{150};
    static constexpr std::chrono::milliseconds kLaunchTimeout{5000};

  private:
    Booster();
    void loop();
    void applyCpuLocked(Clock::time_point now);
    static bool writeMinFreq(uint32_t khz);
    static bool setThreadUclampMin(int32_t tid, uint32_t value);

    std::mutex mLock;
    std::condition_variable mCv;
    std::thread mThread;
    bool mInteractive = true;
    uint32_t mFloorKhz = 0;      // hardware minimum, read at start
    uint32_t mAppliedKhz = 0;    // what scaling_min_freq holds now
    uint32_t mBoostKhz = 0;
    Clock::time_point mBoostEnd{};
    bool mLaunch = false;
    Clock::time_point mLaunchEnd{};
    struct ThreadBoost {
        uint32_t value;
        Clock::time_point end;
    };
    std::map<int32_t, ThreadBoost> mThreads;
};

}  // namespace aidl::android::hardware::power::impl::hy450
