#!/system/bin/sh
# Tests hy450fix's prj fixes. Only run with hy450fix loaded (refuses otherwise).
grep -q '^hy450fix ' /proc/modules || { echo "hy450fix not loaded - NOT reading bl_duty"; exit 1; }
P=/sys/class/prj
echo "bl_duty read:  $(cat $P/bl_duty 2>&1)"
echo "bl_duty write: $(echo 50 > $P/bl_duty 2>&1 && echo accepted)"
echo "blid write 5:  $(echo 5 > $P/blid 2>&1 && echo accepted)"
echo "fanid write 7: $(echo 7 > $P/fanid 2>&1 && echo accepted)"
echo "fanid write x: $(echo x > $P/fanid 2>&1 && echo accepted)"
echo "blid read (count): $(cat $P/blid)  fanid read (count): $(cat $P/fanid)"
dmesg | grep hy450fix | tail -5
head -1 /proc/hy450fix
uptime
