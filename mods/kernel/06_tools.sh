#!/bin/bash
set -e
T=~/kbuild/tools; mkdir -p $T/debs; cd $T/debs
apt-get download flex bison m4 libfl2 libfl-dev libgmp-dev libgmpxx4ldbl libelf-dev libssl-dev 2>&1 | tail -3
for d in *.deb; do dpkg -x $d $T/root; done
ls $T/root/usr/bin | grep -E '^(flex|bison|m4)$'
ls $T/root/usr/include/ | head; find $T/root -name gmp.h
