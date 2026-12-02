#!/bin/bash
# Read-only status of the ~/aosp17 sync.
date
du -sh ~/aosp17 ~/aosp17/.repo 2>/dev/null
echo "top-level dirs: $(ls ~/aosp17 | wc -l)"
tail -c 1500 ~/aosp17/sync.log; echo
echo "repo sync running: $(pgrep -fc 'repo sync')"
echo "git fetch: $(pgrep -fc 'git.*fetch')  git checkout/read-tree: $(pgrep -fc 'git.*(checkout|read-tree)')  lfs: $(pgrep -fc 'git-lfs')"
