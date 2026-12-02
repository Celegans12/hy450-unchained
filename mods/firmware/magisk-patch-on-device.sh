# Runs ON THE PROJECTOR as the adb shell user. Patches a boot image file with official Magisk;
# writes new-boot.img next to it. Touches no partitions.
set -e
cd /data/local/tmp/mgk
chmod 755 magiskboot magiskinit magisk init-ld boot_patch.sh util_functions.sh
export KEEPVERITY=true KEEPFORCEENCRYPT=true PATCHVBMETAFLAG=false RECOVERYMODE=false
sh ./boot_patch.sh /data/local/tmp/mgk/boot.img
ls -l new-boot.img
sha256sum boot.img new-boot.img
