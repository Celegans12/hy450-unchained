R=~/fwdl/repos
timeout 60 grep -rlis "aic8800\|rwnx\|aicbsp" $R/allwinner-h713-linux --include=*.mk --include=Makefile --include=Kbuild --include=Kconfig --include=*.md --include=*.sh --include=*.patch --include=*.txt 2>/dev/null | head -20
find $R -maxdepth 6 -type d -iname '*aic*' 2>/dev/null | head -20
timeout 30 grep -rhoiE "aic8800[^ \"']*(release|2026|2025)[^ \"']*|github.com/[^ )\"']*aic[^ )\"']*|20[0-9]{2}_?[0-9]{4}" $R/allwinner-h713-linux/*.md $R/allwinner-h713-linux/docs 2>/dev/null | sort -u | head -20
