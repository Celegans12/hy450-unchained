# Repeatable UI benchmark (2026-12-11): app opens (am start -W) and home-screen tab switching (gfxinfo framestats).
# Usage: sh bench.sh <label>   -> /data/local/tmp/bench/<label>.txt
O=/data/local/tmp/bench; mkdir -p $O; R=$O/$1.txt; : > $R
act() { cmd package resolve-activity --brief -c android.intent.category.LEANBACK_LAUNCHER $1 | tail -1; }
input keyevent KEYCODE_HOME; sleep 4
for pkg in com.android.vending com.google.android.youtube.tv com.android.tv.settings; do
  a=$(act $pkg)
  for run in 1 2 3; do
    am force-stop $pkg; sleep 3
    t=$(am start -W -n $a 2>/dev/null | grep TotalTime | cut -d' ' -f2); echo "cold $pkg $t" >> $R; sleep 5
    input keyevent KEYCODE_HOME; sleep 3
    t=$(am start -W -n $a 2>/dev/null | grep TotalTime | cut -d' ' -f2); echo "warm $pkg $t" >> $R; sleep 4
    input keyevent KEYCODE_HOME; sleep 3
  done
done
# tab switching: Home -> Shop -> Apps -> Shop -> Home, 3 rounds
input keyevent KEYCODE_HOME; sleep 4; input keyevent KEYCODE_DPAD_UP; sleep 1.5; input keyevent KEYCODE_DPAD_UP; sleep 2
dumpsys gfxinfo com.google.android.tvlauncher reset > /dev/null
for round in 1 2 3; do for k in RIGHT RIGHT LEFT LEFT; do input keyevent KEYCODE_DPAD_$k; sleep 2.5; done; done
dumpsys gfxinfo com.google.android.tvlauncher framestats > $O/$1-framestats.txt
grep -E "Total frames|Janky frames:|percentile" $O/$1-framestats.txt >> $R
cat $R
