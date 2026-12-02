echo "--- socket owners: uid -> package ---"
for f in /proc/net/tcp /proc/net/tcp6 /proc/net/udp /proc/net/udp6; do awk 'NR>1{print $8}' $f; done | sort -u | while read u; do
  echo "uid $u : $(pm list packages --uid $u 2>/dev/null | tr '\n' ' ')"
done
echo "--- established tcp6 (remote_hex uid) ---"
awk 'NR>1 && $4=="01"{print $3, $8}' /proc/net/tcp6
echo "--- listening tcp/tcp6 (local_hex uid) ---"
awk 'NR>1 && $4=="0A"{print $2, $8}' /proc/net/tcp /proc/net/tcp6
echo "--- init.hotack.rc ---"; cat /vendor/etc/init/init.hotack.rc 2>/dev/null || cat /system/etc/init/init.hotack.rc
echo "--- qw.rc ---"; cat /system/etc/init/qw.rc
echo "--- systemmix.rc ---"; cat /system/etc/init/systemmix.rc
echo "--- gmsopt.rc ---"; cat /system/etc/init/gmsopt.rc
echo "--- appsdisable.rc ---"; cat /system/etc/init/appsdisable.rc
echo "--- processes ---"
ps -A -o USER,PID,NAME | grep -iE 'htc|hotack|qw|storeos|tvserver|su$|cast|airplay|dlna|mpho|toofifi|spectra|expand|event|ota|hysd'
