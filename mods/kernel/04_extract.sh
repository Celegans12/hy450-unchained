cd ~/kbuild/src
[ -d linux-5.4.99 ] || tar -xJf ../dl/linux-5.4.99.tar.xz
for r in r20p0 r38p2 r43p0; do mkdir -p mali-$r && tar -xzf ../dl/mali-$r.tar.gz -C mali-$r; done
ls; ls mali-r38p2; ls mali-r38p2/kernel/drivers/gpu/arm/midgard | head -5
sudo -n true 2>/dev/null && echo SUDO_OK || echo SUDO_NEEDS_PW
which g++ gcc; gcc --version | head -1
dpkg -l | grep -E 'gcc-.*arm|^ii +flex|bison|libelf-dev|libssl-dev|libgmp-dev|libmpc-dev' | awk '{print $2, $3}'
