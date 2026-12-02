#!/bin/bash
R=~/fwdl/repos/allwinner-h713-linux
echo "== host tools"; for t in podman docker python3 curl ar tar sha256sum git; do printf "%-10s %s\n" $t "$(command -v $t)"; done
podman --version 2>/dev/null; df -h ~ | tail -1; nproc; free -g | sed -n 2p
echo "== build container recipe"; sed -n 1,80p $R/docs/build-container.md
echo "== U-Boot roles"; grep -n -iE "^\| *\`?(release|installer|probe|fel|ram|usb)|role" $R/docs/uboot/README.md | head -40
ls ~/tools/bsp/uboot-h713/configs/fragments 2>/dev/null || echo "(fragments not in sparse clone)"
