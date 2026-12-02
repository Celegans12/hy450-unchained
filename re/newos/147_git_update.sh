#!/bin/bash
# Commit an update of the public repo (generic author identity). Message from $1 (file).
cd <project>/hy450-open || exit 1
git add -A
git -c user.name="hy450 builder" -c user.email="builder@localhost" commit -q -F "$1" || exit 1
git log --oneline -1
git show --stat --format='%an <%ae>' HEAD | tail -1
# push from Windows git (WSL git has no GitHub credentials): git -C <project>/hy450-open push origin main
git status -sb | head -1
