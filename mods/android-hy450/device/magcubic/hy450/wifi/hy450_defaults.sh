#!/system/bin/sh
# HY450: user-visible defaults, set once on the first boot (decided 2026-12-06), so later changes in Settings
# are kept. Run from init.hy450.rc after sys.boot_completed=1.
#   - standby after 5 minutes without input: screen off -> init switches lamp + fan off
#   - no screensaver in between (Android TV would otherwise show "Colors" and keep the lamp on)
# The Google TV setup (SetupWraith) writes its own defaults (15 min, screensaver on) while it runs - seen
# 2026-12-06 on the first GApps boot - so wait until setup has finished, then set and read back.
# every boot (also on data copied from an earlier install, where the once-guard below exits early): the setup
# wizard keeps a ~125 MB process after setup (seen 2026-12-11), so switch it off once setup is complete. A factory
# reset clears the package state in /data, so a new setup still has it.
if [ "$(settings get secure user_setup_complete)" = "1" ] &&
   [ "$(pm list packages -e com.google.android.tungsten.setupwraith)" != "" ]; then
    if pm disable-user --user 0 com.google.android.tungsten.setupwraith >/dev/null 2>&1; then
        log -t hy450_defaults "setup wizard switched off (setup complete)"
        setprop persist.vendor.hy450.setupwraith_off "$(date +%Y%m%d-%H%M%S)"
    else
        setprop persist.vendor.hy450.setupwraith_off "failed-$(date +%Y%m%d-%H%M%S)"
    fi
fi
# Debloat (user 2026-12-11, wiki/performance.md), once per userdata so a later `pm enable` is kept: Android's ad /
# tracking modules and the app-link checker. (Assistant, Google TTS, the BT-remote updater and the phone-remote
# service are no longer in the build; the launcher's server content is blocked by init.hy450.rc.)
if [ "$(getprop persist.vendor.hy450.debloat)" != "1" ] && [ "$(settings get secure user_setup_complete)" = "1" ]; then
    n=0
    for p in com.android.adservices.api com.android.ondevicepersonalization.services \
             com.android.federatedcompute.services com.android.statementservice; do
        pm disable-user --user 0 $p >/dev/null 2>&1 && n=$((n + 1))
    done
    log -t hy450_defaults "debloat: $n of 4 packages switched off"
    [ $n = 4 ] && setprop persist.vendor.hy450.debloat 1
fi
[ "$(getprop persist.vendor.hy450.defaults)" = "1" ] && exit 0
i=0
while [ $i -lt 360 ]; do
    [ "$(settings get secure user_setup_complete)" = "1" ] &&
        ! dumpsys activity activities 2>/dev/null | grep -q "mResumedActivity.*setupwraith" && break
    sleep 10; i=$((i + 1))
done
sleep 30
settings put system screen_off_timeout 300000
settings put secure screensaver_enabled 0
settings put secure screensaver_activate_on_sleep 0
settings put secure screensaver_activate_on_dock 0
# the remote's focus keys (HY450Focus): an accessibility service that filters only F4/F5
settings put secure enabled_accessibility_services org.hy450.focus/org.hy450.focus.FocusKeyService
settings put secure accessibility_enabled 1
if [ "$(settings get system screen_off_timeout)" = "300000" ] && [ "$(settings get secure screensaver_enabled)" = "0" ]; then
    setprop persist.vendor.hy450.defaults 1
    log -t hy450_defaults "standby defaults set"
else
    log -t hy450_defaults "standby defaults did not stick, retry on next boot"
fi
