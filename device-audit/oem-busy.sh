#!/system/bin/sh
# Read-only: find what keeps /oem busy (open, deleted-open, or memory-mapped files; other mounts).
echo "== fds incl. deleted"
for p in /proc/[0-9]*; do ls -l $p/fd 2>/dev/null | grep -E "/oem|mmcblk0p23|media_data" | sed "s|^|$(cat $p/comm 2>/dev/null) ${p#/proc/}: |"; done | head
echo "== memory maps"
grep -l "/oem" /proc/[0-9]*/maps 2>/dev/null | while read m; do p=${m#/proc/}; p=${p%/maps}; echo "$(cat /proc/$p/comm) $p: $(grep /oem $m | awk '{print $2, $6}' | sort -u | tr '\n' ' ')"; done | head
echo "== all mounts of the device"; grep -E "mmcblk0p23|media_data" /proc/self/mountinfo
echo "== mount namespaces with /oem rw"; for p in /proc/[0-9]*; do grep -q " /oem .* rw," $p/mountinfo 2>/dev/null && echo -n "${p#/proc/} "; done | wc -w
echo "== hdcp flag"; ls -la /oem/hdcp_flag; getprop persist.sys.finish_burn_hdcpkey
