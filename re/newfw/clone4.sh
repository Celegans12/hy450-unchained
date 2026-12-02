cd ~/fwdl/repos && { [ -d badbox-h713-projector ] || git clone -q --depth 1 https://github.com/florentineprinzessinzusachsen/badbox-h713-projector; } && cd badbox-h713-projector
git log -1 --format='%cd %h'
find . -path ./.git -prune -o -type f -printf '%s %p\n' | sort -k2
echo; echo "== words: $(find . -name '*.md' -not -path './.git/*' -exec cat {} + | wc -w)"
