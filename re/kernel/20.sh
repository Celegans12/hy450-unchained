cd ~/ota-work/kre
V=~/ota-work/apctv/vmx/vmlinux
grep -E "prj343x|prj_343x|sensor_(angle|offset|type|report)|xyz_data|sunxi_dump.*(attr|show|store)|dev_attr_(dump|write|compare|rw_byte)|class_attr_(dump|write|compare)" nm.txt | head -40
gdb -q -batch -nx -ex "set pagination off" \
 -ex "print dev_attr_send" -ex "print dev_attr_recv" -ex "print dev_attr_allreg" -ex "print dev_attr_angle_set" -ex "print dev_attr_sc7a20_reset" -ex "print dev_attr_cali" \
 -ex "print sunxi_dump" -ex "ptype sunxi_dump" $V 2>&1 | head -60
D=~/ota-work/dt/sunxi.dts
echo "== DT opp / dump / leds"
grep -n -B2 -A40 "sun50i-operating-points" $D | head -80
grep -n -A30 "phandle = <0x5f>" $D | head -5
awk '/opp-table|gpu_opp|operating-points-v2/' $D | head
grep -n -B30 "phandle = <0x5f>;" $D | head -60
grep -n -A12 "sunxi-dump-reg" $D
grep -n -B3 -A25 "leds@0" $D | head -60
