#!/bin/bash
# Run as root in WSL: Android build host packages (source.android.com Ubuntu list + raspberry-vanilla extras).
set -e
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq git-core git-lfs gnupg flex bison build-essential zip unzip curl zlib1g-dev libc6-dev-i386 \
  x11proto-core-dev libx11-dev lib32z1-dev libgl1-mesa-dev libxml2-utils xsltproc fontconfig python3 python-is-python3 \
  dosfstools e2fsprogs fdisk kpartx mtools rsync bc cpio lz4 libssl-dev >/dev/null
echo "installed: $(dpkg -l git-lfs flex bison libc6-dev-i386 kpartx mtools 2>/dev/null | grep -c '^ii') of 6 checked"
