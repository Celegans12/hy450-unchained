#!/bin/bash
# Write ~/build/h713/hy450-usb.img to the HY450 USB stick while it is attached to WSL (usbipd), then verify by
# reading it back. Run as root. Refuses any disk that is not exactly one USB disk with model PHILIPS of
# 200-260 GB (the project stick, disk 3 "PHILIPS" on Windows), so a wrong device can never be written.
set -euo pipefail
I=~user/build/h713/hy450-usb.img
[ -f "$I" ] || I=~/build/h713/hy450-usb.img
mapfile -t C < <(lsblk -dnbo NAME,TRAN,SIZE,MODEL | awk '$2=="usb" && $4 ~ /PHILIPS/ && $3 > 200e9 && $3 < 260e9 {print $1}')
[ ${#C[@]} -eq 1 ] || { echo "refusing: expected exactly one PHILIPS USB disk, found: ${C[*]:-none}"; lsblk -dno NAME,TRAN,SIZE,MODEL; exit 1; }
D=/dev/${C[0]}
grep -q "^$D" /proc/mounts && { echo "refusing: $D is mounted"; exit 1; }
SZ=$(stat -c %s $I); WANT=$(sha256sum $I | cut -d' ' -f1)
echo "writing $I ($SZ bytes, sha256 ${WANT:0:12}...) to $D ($(lsblk -dno MODEL,SIZE $D))"
dd if=$I of=$D bs=64M oflag=direct conv=fsync status=none
sync
GOT=$(head -c $SZ $D | sha256sum | cut -d' ' -f1)
echo "read-back sha256 ${GOT:0:12}..."
[ "$GOT" = "$WANT" ] && echo "VERIFY OK" || { echo "VERIFY MISMATCH"; exit 1; }
