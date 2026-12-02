#!/bin/bash
# Download the well83 T95 H616 Android 12 image (verify sha256), decompress, and identify its layout.
# Untrusted data: nothing from it is executed.
set -e
D=~/fwdl/h618-t95; mkdir -p $D; cd $D
U=https://github.com/well83/t95-h616-android12/releases/download/t95-h616-u6
F=T95-H616-a12-u6-user.img.xz
[ -s $F ] || curl -fsSL -o $F $U/$F
curl -fsSL -o $F.sha256 $U/$F.sha256 2>/dev/null || rm -f $F.sha256
echo "size $(stat -c %s $F) (GitHub asset: 690676548)"; sha256sum $F
if [ -s $F.sha256 ]; then grep -oE '^[0-9a-f]{64}' $F.sha256 | sed "s/\$/  $F/" | sha256sum -c; else echo "no published sha256 for this release"; fi
xz -t $F && echo "xz integrity OK"
[ -s ${F%.xz} ] || xz -dk $F
I=${F%.xz}; ls -la; file $I | cut -c1-200
head -c 64 $I | xxd | head -2
which lpunpack simg2img debugfs fsck.erofs dump.erofs 2>/dev/null; ls ~/ota-tools | head -30
