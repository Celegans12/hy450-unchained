# Presses after idle pauses (2026-12-11). Markers in logcat (LAGTEST).
k() { log -t LAGTEST "key $1 $2"; input keyevent $1; sleep ${3:-2}; }
k KEYCODE_HOME home 5
for pause in 30 60 90 120 120 90 60 120; do
  sleep $pause
  k KEYCODE_DPAD_RIGHT after-${pause}s 2; k KEYCODE_DPAD_RIGHT next 2; k KEYCODE_DPAD_DOWN down 2; k KEYCODE_DPAD_UP up 2
  if [ $pause = 120 ]; then log -t LAGTEST "launch settings after-${pause}s"; am start -a android.settings.SETTINGS >/dev/null; sleep 4; k KEYCODE_DPAD_DOWN settings-down 2; k KEYCODE_HOME home 4; fi
done
log -t LAGTEST done
