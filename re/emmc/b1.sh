cd <project>/re/emmc
python3 -I b1_dtbo.py > b1_dtbo.txt 2>&1
cd dtbo
for f in *.dtb; do dtc -q -I dtb -O dts -o ${f%.dtb}.dts $f 2>>../b1_dtc_err.txt; done
ls -la >> ../b1_dtbo.txt
for i in 0 1 2; do echo "== diff dtbo_a_$i vs dtbo_b_$i"; diff dtbo_a_$i.dts dtbo_b_$i.dts | head; echo "== diff dtbo_a_$i vs july_$i"; diff dtbo_a_$i.dts july_$i.dts | head -60; done >> ../b1_dtbo.txt 2>&1
for i in 0 1 2; do echo "== diff ota-work dtbo$i vs july_$i"; dtc -q -I dtb -O dts ~/ota-work/dt/dtbo$i.dtb | diff - july_$i.dts | head -5; done >> ../b1_dtbo.txt 2>&1
