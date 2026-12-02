mkdir -p ~/fwdl/repos && cd ~/fwdl/repos
[ -d deshittify ] || git clone -q --depth 1 https://github.com/probonopd/china-android-tv-deshittify deshittify
cd deshittify && git log -1 --format='%cd %h' && find . -path ./.git -prune -o -type f -printf '%s %p\n' | sort -k2 | head -120
