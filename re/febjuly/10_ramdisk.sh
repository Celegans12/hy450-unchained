O=<project>/re/febjuly/out
W=~/ota-work/febjuly; mkdir -p $W/rdf $W/rdj
for x in "kernel-old/ramdisk.img rdf" "apctv/kernel/ramdisk.img rdj"; do set -- $x
  f=~/ota-work/$1; file -b $f | cut -c1-60
  if [ -z "$(ls $W/$2)" ]; then (cd $W/$2; (gzip -dc $f 2>/dev/null || lz4 -dc $f 2>/dev/null || cat $f) | cpio -idm 2>/dev/null); fi
done
(cd $W/rdf && find . -type f | sort | xargs sha256sum) > $W/rdf.sha
(cd $W/rdj && find . -type f | sort | xargs sha256sum) > $W/rdj.sha
diff <(awk '{print $2, $1}' $W/rdf.sha) <(awk '{print $2,$1}' $W/rdj.sha) | grep '^[<>]' | awk '{print $1,$2}' > $O/ramdisk.diff
cat $O/ramdisk.diff | head -40
ls $W/rdj | head -30
