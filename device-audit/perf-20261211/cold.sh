for p in com.android.vending com.google.android.youtube.tv; do am force-stop $p; done; input keyevent KEYCODE_HOME; sleep 3
log -t LAGTEST "cold vending"; am start -W -n com.android.vending/com.google.android.finsky.tvmainactivity.TvMainActivity | grep TotalTime; sleep 6; input keyevent KEYCODE_HOME; sleep 3
log -t LAGTEST "cold youtube"; am start -W -n com.google.android.youtube.tv/com.google.android.apps.youtube.tv.activity.ShellActivity | grep TotalTime; sleep 6; input keyevent KEYCODE_HOME
