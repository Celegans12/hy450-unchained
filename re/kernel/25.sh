D=~/ota-work/dt/sunxi.dts
grep -nE 'twi[0-9]* = |twi@|axp|ac200|aliases' $D | head -30
sed -n '1430,1560p' $D | grep -E 'twi@|reg = |status|compatible|@[0-9a-f]+ \{' | head -60
