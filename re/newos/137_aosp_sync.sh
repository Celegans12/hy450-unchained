#!/bin/bash
# Shallow sync of ~/aosp17 (current branch only, no tags), log to ~/aosp17/sync.log. Retries once on failure.
export PATH=$HOME/bin:$PATH
cd ~/aosp17
cp .repo/repo/repo ~/bin/repo 2>/dev/null
L=~/aosp17/sync.log; echo "== sync start $(date)" >> $L
for try in 1 2; do
  repo sync -c -j8 --no-tags --no-clone-bundle --optimized-fetch --force-sync >> $L 2>&1 && { echo "== sync OK $(date) (try $try)" >> $L; break; }
  echo "== sync failed $(date) (try $try)" >> $L
done
du -sh ~/aosp17 >> $L 2>&1
tail -3 $L
