cd ~/fwdl/repos && { [ -d HY300-Ultimate ] || git clone -q --depth 1 https://github.com/Hen-Dricks/HY300-Ultimate; } && cd HY300-Ultimate
git log -1 --format='%cd %h'
echo "files: $(find . -path ./.git -prune -o -type f -print | wc -l)"
find . -path ./.git -prune -o -name '*.md' -type f -printf '%s %p\n' | sort -rn | head -15
echo "== total words in md: $(find . -name '*.md' -not -path './.git/*' -exec cat {} + | wc -w)"
ls device scripts references 2>/dev/null | head -30
