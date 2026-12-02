f=~/ota-work/vendorlibs/lib/hw/sound_trigger.primary.ares.so
ls -l $f
strings -n 3 $f | grep -vE '^_Z|^\.|GLIBC|^lib' | grep -iE 'help|usage|cmd|command|>>>|port|listen|socket|dump|record|wakeup|kws|asr|set |get |quit|exit|debug|server|start|stop|param|%d|%s' | sort -u | head -90
