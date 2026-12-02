cd ~/ota-work/vendorlibs
O=<project>/re/vendor
for b in bin/hw/tvserver lib/libtvpq.so lib/libsst.so lib/libpq.so lib/libvideo.so lib/libhaldisplay.so lib/libhalcpucomm.so; do
 [ -f $b ] || { echo "missing $b"; continue; }
 echo "== $b imports:"; nm -D --undefined-only $b | grep -w -E "system|popen|execl|execv|execve|execvp|fork|socket|bind|listen|accept|__system_property_set|property_set|fopen|open|dlopen" | awk '{print $2}' | tr '\n' ' '; echo
done
strings -n 4 bin/hw/tvserver > $O/tvserver.strings
for l in libtvpq libsst libpq libhaldisplay libvideo libhalcpucomm; do strings -n 5 lib/$l.so > $O/$l.strings 2>/dev/null; done
grep -h -E "^/|\.ini|\.cfg|\.db|Reserve|/oem|persist\.|vendor\.|sys\.|ro\." $O/tvserver.strings $O/libtvpq.strings $O/libsst.strings $O/libpq.strings | sort -u | head -150
