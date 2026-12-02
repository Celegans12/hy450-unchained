set -e
cd ~/ota-work
head -3 tree/old.system.sha; head -3 tree/old.system.links
mkdir -p tree/july
for p in system vendor product; do
  if [ ! -d tree/july/$p ]; then
    mkdir -p tree/july/$p
    debugfs -R "rdump / tree/july/$p" apctv/lp/${p}_a.img >/dev/null 2>&1 || true
  fi
  du -sh tree/july/$p tree/old/$p
done
