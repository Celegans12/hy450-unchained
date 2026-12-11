#!/system/bin/sh
# Stock (root via su): find the TV/PQ services and their debug interface for the low-latency mode (2026-12-10).
echo "== services"; lshal 2>/dev/null | grep -i -E "tv|pq|display|hwc|composer" | head -15
echo "== processes"; ps -A | grep -i -E "tvserver|tv|pq|composer" | head
echo "== dumpsys list"; dumpsys -l | grep -i -E "tv|pq|display|hdmi" | head -20
echo "== props"; getprop | grep -i -E "latency|game|allm|pq|picture" | head -20
echo "== settings"; settings list global | grep -i -E "latency|game|allm" ; settings list secure | grep -i -E "latency|game|allm"
