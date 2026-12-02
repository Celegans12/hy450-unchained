#!/bin/bash
# Which GPU product IDs does each blob accept? G31 = 0x7093 (TDVx), G52 = 0x7212 (TGOx), G51 = 0x7000/0x1000 family,
# G76 = 0x7211? Count immediate compares/moves of those IDs. Also read g29p1's requested UK version.
D=~/fwdl/g31-blobs; cd $D
U=https://github.com/Lineage-Rockchip/proprietary_vendor_rockchip_rk3576/raw/60a01faae9/proprietary/vendor/lib64/egl/libGLES_mali.so
[ -s rk3576-g29p1-g52a53-64.so ] || curl -fsSL -o rk3576-g29p1-g52a53-64.so $U
ls -la rk3576-g29p1-g52a53-64.so; strings -a rk3576-g29p1-g52a53-64.so | grep -E 'Bifrost-"|Mali-G[0-9]+$' | sort -u | head
W=~/build/h713/.ukv; cp rk3576-g29p1-g52a53-64.so $W/rk-g29p1.so
podman start h713-build >/dev/null
podman exec h713-build bash -c "llvm-objdump -d --no-show-raw-insn /work/.ukv/rk-g29p1.so > /work/.ukv/rk-g29p1.dis"
podman kill h713-build >/dev/null 2>&1
for f in h616-r20p0 aml-r44p0 rk-g15p0 rk-g29p1; do
  printf '%-12s 0x7093(G31):%-4s 0x7212(G52):%-4s 0x7211:%-4s 0x6000(G71):%-4s 0x6221(G72):%-4s 0x9093(G57):%s\n' $f \
    $(grep -cE '#0x7093\b' $W/$f.dis) $(grep -cE '#0x7212\b' $W/$f.dis) $(grep -cE '#0x7211\b' $W/$f.dis) $(grep -cE '#0x6000\b' $W/$f.dis) $(grep -cE '#0x6221\b' $W/$f.dis) $(grep -cE '#0x9093\b' $W/$f.dis)
done
echo "== g29p1 requested UK (mov #0xb / movk #minor before the check call)"
grep -nE 'mov\s+w[0-9]+, #0xb\s' $W/rk-g29p1.dis | while IFS=: read n r; do sed -n "$((n+1)),$((n+6))p" $W/rk-g29p1.dis | grep -oE 'movk\s+w[0-9]+, #0x[0-9a-f]+, lsl #16' | head -1; done | sort | uniq -c
