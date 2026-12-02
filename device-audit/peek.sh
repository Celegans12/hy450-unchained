cat ~/ota-tools/puffin/src/logging.h
ls ~/ota-tools/bsdiff/*.so
grep -rhoE '#include "base/[a-z_/]+\.h"' ~/ota-tools/puffin/src/ | sort | uniq -c
grep -rlE 'base::|DCHECK|LOG\(' ~/ota-tools/puffin/src/*.cc | head -30
