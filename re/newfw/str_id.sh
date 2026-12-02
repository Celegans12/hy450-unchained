# usage: str_id.sh <img>  - build identity via strings (works for any IMAGEWTY version)
IMG="$1"
strings -n 12 "$IMG" | grep -E '^ro\.(build\.(display\.id|version\.(release|security_patch)|date)|board\.platform)=|allwinner,sun50iw1[0-9]-pinctrl' | sort | uniq -c | sort -rn | head -12
