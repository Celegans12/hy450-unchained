D=~/fwdl/hy450max_mf; mkdir -p "$D"; cd "$D"
curl -sL -A 'Mozilla/5.0' -o HY450MAX_Root.img "https://download1588.mediafire.com/dhhxwf0m6tbgoBS-7CQZFezqVpqTJRj9ST8m6RrMLKcjtQ7GVd0r2W8AMbZWnMEhZ5T1c5cmFc-0DG_XMPtal0MxMVOF3xO24mGqyIG9Y9jQ22SWkwP8fNlskRk6MyZxGLxbw2rVM2BqsZe2A-C20gVfeYVvPpfJocJzho31K0cvzQ/xcsdkexh28yf20z/HY450MAX_Root.img"
ls -la; head -c 8 HY450MAX_Root.img; echo
O=$D/ex; mkdir -p $O
python3 -I <project>/device-audit/awimg_list.py HY450MAX_Root.img "$O" sunxi_version.fex sunxi.fex super.fex sys_config.fex vmlinux.fex boot.fex vendor_boot.fex >/dev/null
echo "-- version:"; strings $O/sunxi_version.fex
echo "-- board:"; strings $O/sunxi.fex | grep -iE 'sun50iw|h7[0-9][0-9]|tuna' | sort -u | head -6
echo "-- props:"; strings -n 12 $O/super.fex | grep -E '^ro\.(build\.(display\.id|version\.(release|security_patch)|date)|board\.platform|product\.(cpu\.abi|device))=' | sort -u
echo "-- kernel:"; strings $O/vmlinux.fex 2>/dev/null | grep -m2 'Linux version'
