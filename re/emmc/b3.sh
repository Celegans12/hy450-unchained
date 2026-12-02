cd ~/ota-work/dt
for f in pkg_dtb0.dts pkg_dtb1.dts sunxi.dts; do echo "== $f lines $(wc -l < $f)"; grep -c "__symbols__" $f; grep -n -E "^\s*soc(@[0-9a-f]+)? \{|soc: |\bsoc = " $f | head -3; grep -n -E "dvfs_status|stk83|lsm6|fan|motor|wlan|wifi|ir_|sunxi-ir|thermal-zones|trips|cooling-maps|board_id|compatible = \"allwinner" $f | head -60; done
echo "== stk/lsm nodes"; for f in pkg_dtb1.dts; do grep -n -A14 -E "stk83|lsm6" $f | head -60; done
echo "== gpu"; grep -n -B2 -A20 "dvfs_status" pkg_dtb1.dts | head -50
echo "== diffs pkg_dtb0 vs pkg_dtb1"; diff pkg_dtb0.dts pkg_dtb1.dts | head -40
echo "== sunxi vs pkg_dtb1"; diff sunxi.dts pkg_dtb1.dts | head -20
