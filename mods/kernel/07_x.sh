cd ~/kbuild/tools/debs; for d in libmpc-dev*.deb libmpfr-dev*.deb; do dpkg -x "$d" ~/kbuild/tools/root; done
find ~/kbuild/tools/root -name mpc.h -o -name mpfr.h
bash <project>/mods/kernel/05_kit.sh 2>&1 | tail -6; tail -12 ~/kbuild/prepare.log
