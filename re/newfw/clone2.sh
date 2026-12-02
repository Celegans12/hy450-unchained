cd ~/fwdl/repos
for r in YuujiLab/HY300-H713-Research well0nez/allwinner-h713-linux; do
  n=$(basename $r); [ -d $n ] || git clone -q --depth 1 https://github.com/$r $n
  echo "== $r $(cd $n && git log -1 --format='%cd %h') files=$(find $n -path $n/.git -prune -o -type f -print | wc -l) size=$(du -sh --exclude=.git $n | cut -f1)"
done
