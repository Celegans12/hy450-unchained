echo "== listening sockets with process"
netstat -tulnp 2>/dev/null | grep -E 'LISTEN|^udp' | awk '{print $1, $4, $NF}' | sort -u
echo "== widevine / TEE"
getprop ro.boot.secure_os_exist; ls -l /dev/tee* /dev/opteearmtz00 2>&1 | head -3
ls /vendor/lib/liboemcrypto.so /vendor/lib/mediadrm/ 2>&1
ls /vendor/bin/hw | grep -iE 'drm|widevine|tee|keymaster|gatekeeper'
getprop | grep -iE 'widevine|drm|keymaster|gatekeeper' | head
dumpsys media.drm 2>&1 | head -20
logcat -d 2>/dev/null | grep -iE 'widevine|WVCdm|oemcrypto|securityLevel' | tail -5
