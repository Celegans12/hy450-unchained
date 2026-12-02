#!/bin/bash
# sunxi-fel with the H713 trap door, exactly as release/build-all.sh step 2c builds it.
cd ~/build/h713
podman exec -w /work h713-build bash -c 'make -s -C /work/mainline/external/sunxi-tools clean >/dev/null 2>&1; make -s -C /work/mainline/external/sunxi-tools sunxi-fel' > mainline/build/log-sunxi-fel.txt 2>&1; echo "rc=$?"
cp mainline/external/sunxi-tools/sunxi-fel mainline/build/out/sunxi-fel
echo "trap-door marker: $(strings -n 6 mainline/build/out/sunxi-fel | grep -c 'FEL trap door')"
ls -la mainline/build/out/sunxi-fel
