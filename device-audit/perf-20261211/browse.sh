# Realistic browsing session for the lag trace (2026-12-11). Markers in logcat (LAGTEST), screenshots at checkpoints.
O=/data/local/tmp/shots; rm -rf $O; mkdir -p $O
k() { log -t LAGTEST "key $1 $2"; input keyevent $1; sleep ${3:-1.5}; }
shot() { log -t LAGTEST "shot $1"; screencap -p $O/$1.png; }
k KEYCODE_HOME home 4
k KEYCODE_DPAD_UP to-tabs 2; k KEYCODE_DPAD_UP to-tabs 2; shot 01-tabs
# tabs to the right (Shop, Apps, ...)
k KEYCODE_DPAD_RIGHT tab-right 4; shot 02-tab1
k KEYCODE_DPAD_DOWN tab1-down 2; k KEYCODE_DPAD_RIGHT tab1-row-right 1.5; k KEYCODE_DPAD_RIGHT tab1-row-right 1.5; k KEYCODE_DPAD_DOWN tab1-down 2; k KEYCODE_DPAD_RIGHT tab1-row-right 1.5
k KEYCODE_DPAD_CENTER tab1-open 5; shot 03-tab1-open
k KEYCODE_DPAD_DOWN detail-down 2; k KEYCODE_DPAD_RIGHT detail-right 2; k KEYCODE_BACK back 3; shot 04-back
k KEYCODE_DPAD_UP up 1.5; k KEYCODE_DPAD_UP up 1.5; k KEYCODE_DPAD_UP up 2
k KEYCODE_DPAD_RIGHT tab-right 4; shot 05-tab2
k KEYCODE_DPAD_DOWN tab2-down 2; k KEYCODE_DPAD_RIGHT tab2-row-right 1.5; k KEYCODE_DPAD_RIGHT tab2-row-right 1.5; k KEYCODE_DPAD_DOWN tab2-down 2
k KEYCODE_DPAD_CENTER tab2-open 6; shot 06-tab2-open
k KEYCODE_BACK back 3; k KEYCODE_BACK back 3; shot 07-back
# tabs to the left (Home, Search)
k KEYCODE_DPAD_UP up 1.5; k KEYCODE_DPAD_UP up 1.5; k KEYCODE_DPAD_UP up 2
k KEYCODE_DPAD_LEFT tab-left 4; k KEYCODE_DPAD_LEFT tab-left 4; shot 08-tab-left
k KEYCODE_DPAD_DOWN home-down 2; k KEYCODE_DPAD_RIGHT home-row-right 1.5; k KEYCODE_DPAD_RIGHT home-row-right 1.5; k KEYCODE_DPAD_DOWN home-down 2; k KEYCODE_DPAD_DOWN home-down 2
k KEYCODE_DPAD_RIGHT home-row-right 1.5; k KEYCODE_DPAD_CENTER home-open 6; shot 09-home-open
k KEYCODE_DPAD_DOWN detail-down 2; k KEYCODE_BACK back 3; k KEYCODE_HOME home 4
# YouTube: browse, open a video, play, back
log -t LAGTEST "launch youtube"; monkey -p com.google.android.youtube.tv -c android.intent.category.LEANBACK_LAUNCHER 1 >/dev/null 2>&1; sleep 8; shot 10-yt
k KEYCODE_DPAD_RIGHT yt-right 2; k KEYCODE_DPAD_RIGHT yt-right 2; k KEYCODE_DPAD_DOWN yt-down 2; k KEYCODE_DPAD_RIGHT yt-right 2
k KEYCODE_DPAD_CENTER yt-open 12; shot 11-yt-play
k KEYCODE_BACK back 3; k KEYCODE_DPAD_DOWN yt-down 2; k KEYCODE_DPAD_RIGHT yt-right 2; k KEYCODE_HOME home 4
# Play Store: browse a bit
log -t LAGTEST "launch playstore"; monkey -p com.android.vending -c android.intent.category.LEANBACK_LAUNCHER 1 >/dev/null 2>&1; sleep 7; shot 12-play
k KEYCODE_DPAD_DOWN play-down 2; k KEYCODE_DPAD_RIGHT play-right 2; k KEYCODE_DPAD_RIGHT play-right 2; k KEYCODE_DPAD_CENTER play-open 5; shot 13-play-open
k KEYCODE_BACK back 3; k KEYCODE_HOME home 4; shot 14-end
log -t LAGTEST "browse-finished-$1"
