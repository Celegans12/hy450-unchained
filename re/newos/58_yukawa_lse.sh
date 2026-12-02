#!/bin/bash
# Which functions hold the LSE instructions? If they are the compiler's __aarch64_* outline-atomic helpers,
# they run only after a runtime CPU check, so ARMv8.0 cores (A53) take the plain LL/SC path.
W=~/build/h713/.yukawa-tmp
podman start h713-build >/dev/null
podman exec h713-build bash -c "llvm-objdump -d --no-show-raw-insn /work/.yukawa-tmp/a55-gallium.so | awk '/^[0-9a-f]+ <.*>:/{fn=\$2} /\t(casal|ldaddal|swpal|casalb)\t/{print fn}' | sort | uniq -c"
podman exec h713-build bash -c "llvm-readelf -sW /work/.yukawa-tmp/a55-gallium.so | grep -E '__aarch64_have_lse|__aarch64_(cas|ldadd|swp)' | head -5"
podman kill h713-build >/dev/null 2>&1; rm -rf $W
