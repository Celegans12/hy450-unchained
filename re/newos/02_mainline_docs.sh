#!/bin/bash
# Dump key docs of the local H713 mainline clone (read-only).
R=~/fwdl/repos/allwinner-h713-linux
cd $R || exit 1
git log -1 --format='%h %cd %s'; git log --oneline | wc -l
ls; ls docs 2>/dev/null; ls boards 2>/dev/null
echo "===== README"; sed -n '1,200p' README.md
echo "===== STATUS"; sed -n '1,250p' STATUS.md
