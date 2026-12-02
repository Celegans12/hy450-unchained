#!/bin/bash
# Local git repo for the public tree: init + stage only (no commit, no remote).
cd <project>/hy450-open || exit 1
ls -la .git 2>&1 | head -3
if [ ! -d .git ]; then git init -b main 2>&1 | tail -2; fi
git config core.autocrlf false
git config core.filemode false
git add -A 2>&1 | tail -3
echo "staged: $(git diff --cached --name-only | wc -l) files"
git status --short | head -3
git remote -v
