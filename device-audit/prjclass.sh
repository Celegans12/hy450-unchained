ls -la /sys/class/prj/
for f in /sys/class/prj/*; do [ -f "$f" ] && echo "$(basename $f) [$(stat -c '%a %U:%G' $f)] = $(cat $f 2>&1 | head -c 300 | tr '\n' ' ')"; done
