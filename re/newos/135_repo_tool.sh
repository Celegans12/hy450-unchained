#!/bin/bash
# Google's repo launcher into ~/bin (official download location), plus git identity for repo (generic, local only).
set -e
mkdir -p ~/bin
curl -fsSL https://storage.googleapis.com/git-repo-downloads/repo -o ~/bin/repo
chmod a+x ~/bin/repo
head -c 300 ~/bin/repo | grep -q 'python' && echo "repo launcher ok: $(grep -m1 -oE 'VERSION = \([0-9, ]+\)' ~/bin/repo)"
git config --global user.name >/dev/null || git config --global user.name "hy450 builder"
git config --global user.email >/dev/null || git config --global user.email "builder@localhost"
git config --global color.ui false
git lfs install --skip-repo >/dev/null && echo "git-lfs ok: $(git lfs version | cut -d' ' -f1)"
grep -q 'HOME/bin' ~/.profile || echo 'export PATH="$HOME/bin:$PATH"' >> ~/.profile
