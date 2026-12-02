. <project>/mods/kernel/env.sh
W=$KB/clkwork; ls $W; head -5 $W/ccu-sun50iw12-r.osyms; wc -l $W/*.osyms
E=$(ls $W/*.elf | head -1); echo $E; ${CROSS_COMPILE}nm $E | head
gdb -q -batch -nx -ex "print 'ccu-sun50iw12-r_pub.c'::cpus_clk.common.reg" $E
