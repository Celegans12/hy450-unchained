#!/system/bin/sh
# Wi-Fi power-save A/B: ping the router 40x with normal mode, then with low-latency mode (power
# save off), then restore normal mode.
GW=$(ip route show table all 2>/dev/null | awk '/^default via/{print $3; exit}'); GW=${GW:-<projector-ip>}
echo "gateway=$GW"
cmd wifi force-low-latency-mode disabled >/dev/null 2>&1; sleep 3
echo "== normal (power save on)"; ping -c 40 -i 0.25 $GW | tail -2
cmd wifi force-low-latency-mode enabled 2>&1; sleep 3
echo "== low-latency (power save off)"; ping -c 40 -i 0.25 $GW | tail -2
echo "== idle-gap test (1 ping/s, where power save hurts most)"
ping -c 10 -i 1 $GW | tail -1
cmd wifi force-low-latency-mode disabled >/dev/null 2>&1; sleep 3
echo "== normal again, 1 ping/s"; ping -c 10 -i 1 $GW | tail -1
