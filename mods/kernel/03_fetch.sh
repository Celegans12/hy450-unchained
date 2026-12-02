#!/bin/bash
# Fetch build tools (user-approved 2026-12-01). Output under ~/kbuild.
set -e
cd ~/kbuild; mkdir -p dl src
cd dl
curl -fL -sS -o gcc-linaro-5.3.tar.xz https://releases.linaro.org/components/toolchain/binaries/5.3-2016.05/arm-linux-gnueabi/gcc-linaro-5.3.1-2016.05-x86_64_arm-linux-gnueabi.tar.xz && echo gcc ok
curl -fL -sS -o linux-5.4.99.tar.xz https://cdn.kernel.org/pub/linux/kernel/v5.x/linux-5.4.99.tar.xz && echo linux ok
for r in r20p0 r38p2 r43p0; do
  curl -fL -sS -o mali-$r.tar.gz "https://nest-open-source.googlesource.com/manifest_repos/mali-driver/+archive/refs/heads/main/bifrost/$r.tar.gz" && echo mali $r ok
done
ls -la
cd ../src
tar -xJf ../dl/gcc-linaro-5.3.tar.xz && echo gcc extracted
tar -xJf ../dl/linux-5.4.99.tar.xz && echo linux extracted
for r in r20p0 r38p2 r43p0; do mkdir -p mali-$r && tar -xzf ../dl/mali-$r.tar.gz -C mali-$r; done
ls; ls mali-r38p2
sudo -n apt-get install -y flex bison libelf-dev libssl-dev >/dev/null 2>&1 && echo apt ok || echo "apt needs password"
