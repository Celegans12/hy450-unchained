# Simulated remote session for the lag trace (2026-12-11). Each press is marked in logcat (tag LAGTEST).
k() { log -t LAGTEST "key $1 $2"; input keyevent $1; sleep ${3:-1.5}; }
k KEYCODE_HOME home 4
for i in 1 2 3 4 5 6; do k KEYCODE_DPAD_RIGHT home-right; done
k KEYCODE_DPAD_DOWN home-down; for i in 1 2 3 4; do k KEYCODE_DPAD_RIGHT row-right 1; done
k KEYCODE_DPAD_DOWN home-down; k KEYCODE_DPAD_DOWN home-down; k KEYCODE_DPAD_UP home-up
log -t LAGTEST "launch settings"; am start -a android.settings.SETTINGS >/dev/null; sleep 4
for i in 1 2 3; do k KEYCODE_DPAD_DOWN settings-down 1; done; k KEYCODE_DPAD_CENTER settings-open 3; k KEYCODE_BACK back 2; k KEYCODE_BACK back 2
k KEYCODE_HOME home 3
log -t LAGTEST "launch playstore"; monkey -p com.android.vending -c android.intent.category.LEANBACK_LAUNCHER 1 >/dev/null 2>&1; sleep 6
for i in 1 2 3; do k KEYCODE_DPAD_DOWN play-down; done; k KEYCODE_BACK back 2; k KEYCODE_HOME home 3
log -t LAGTEST "launch youtube"; monkey -p com.google.android.youtube.tv -c android.intent.category.LEANBACK_LAUNCHER 1 >/dev/null 2>&1; sleep 8
for i in 1 2 3; do k KEYCODE_DPAD_RIGHT yt-right; done; k KEYCODE_DPAD_DOWN yt-down; k KEYCODE_HOME home 3
for i in 1 2 3 4; do k KEYCODE_DPAD_RIGHT home-right 1; done
log -t LAGTEST "done"
