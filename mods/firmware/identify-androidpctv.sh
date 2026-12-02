X=<project>/vendor-fw/hy450-androidpctv/extracted
P=<project>/backup/partitions; N=~/ota-work/new
echo "== sunxi_version: $(xxd -p $X/sunxi_version.fex)"
echo "== sys_config (board ids)"; grep -aE 'machine|board|dram_clk|^\[product|version' $X/sys_config.fex | head -8
echo "== kernel in boot.fex"; strings -n 20 $X/boot.fex | grep -m1 'Linux version'
echo "== vmlinux.fex"; file $X/vmlinux.fex 2>/dev/null || head -c 4 $X/vmlinux.fex | xxd
strings -n 20 $X/vmlinux.fex | grep -m1 'Linux version'
echo "== u-boot version"; strings -n 10 $X/boot_package.fex | grep -m1 'U-Boot 20'
echo "== identical to our CURRENT stock (backup slot a)?"
for n in boot vendor_boot dtbo; do cmp -s $X/$n.fex $P/${n}_a.img && echo "  $n: identical to current" || echo "  $n: differs from current"; done
for n in vbmeta vbmeta_system vbmeta_vendor; do cmp -s $X/$n.fex <(head -c 4096 $P/${n}_a.img) && echo "  $n: identical to current" || echo "  $n: differs from current"; done
echo "== identical to the vendor OTA 20250523 (rebuilt)?"
for n in boot vendor_boot dtbo; do cmp -s $X/$n.fex $N/$n.img && echo "  $n: identical to 0523" || echo "  $n: differs from 0523"; done
for n in vbmeta vbmeta_system vbmeta_vendor; do cmp -s $X/$n.fex $N/$n.img && echo "  $n: identical to 0523" || echo "  $n: differs from 0523"; done
echo "== env.fex vs our env_a (first 128K)"; cmp -s $X/env.fex <(head -c 131072 $P/env_a.img) && echo identical || echo differs
echo "== Reserve0.fex vs our Reserve0_a"; cmp -s $X/Reserve0.fex $P/Reserve0_a.img && echo identical || echo differs
echo "== super: sparse? $(xxd -p -l4 $X/super.fex)"
command -v simg2img >/dev/null || echo "simg2img missing"
