R=~/fwdl/repos/allwinner-h713-linux
ls -la $R/mainline/patches/aic8800 | head; ls $R/mainline/patches/vorschlaege/wlan-aic8800 | head
grep -n -iE "aic8800" $R/PROVENANCE.md $R/BUILDING.md | head -15
grep -n -iE "aic" $R/rootfs/build-rootfs.sh $R/rootfs/install-projekt.sh | head -10
