#!/bin/bash
# Find the kbase VERSION_CHECK ioctl (JM: _IOWR(0x80,0,4) = 0xc0048000; CSF: nr 52 = 0xc0048034) in each 64-bit
# blob and print the code around it: the major/minor UK numbers are stored into the 4-byte argument just before.
W=~/build/h713/.ukv; rm -rf $W; mkdir -p $W
cp ~/fwdl/h618-t95/tree/vendor/lib64/egl/libGLES_mali.so $W/h616-r20p0.so
cp ~/fwdl/g31-blobs/aml-r44p0-t-64.so $W/aml-r44p0.so
cp ~/fwdl/g31-blobs/rk3326-g15p0-a14-64.so $W/rk-g15p0.so
podman start h713-build >/dev/null
for f in h616-r20p0 aml-r44p0 rk-g15p0; do
  echo "################ $f"
  podman exec h713-build bash -c "llvm-objdump -d --no-show-raw-insn /work/.ukv/$f.so > /work/.ukv/$f.dis"
  grep -nE 'movk\s+w[0-9]+, #0xc004, lsl #16' $W/$f.dis | while IFS=: read n rest; do
    prev=$(sed -n "$((n-1))p" $W/$f.dis)
    if echo "$prev" | grep -qE 'mov\s+w[0-9]+, #0x80(00|34)$'; then
      echo "--- ioctl const at line $n: $(echo $prev | awk '{print $NF}')"; sed -n "$((n-28)),$((n+6))p" $W/$f.dis | cut -c1-110
    fi
  done | head -120
done
podman kill h713-build >/dev/null 2>&1
