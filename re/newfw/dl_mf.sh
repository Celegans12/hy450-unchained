# usage: dl_mf.sh <quickkey> <dirname>
QK=$1; D=~/fwdl/$2; mkdir -p "$D"; cd "$D"
U=$(curl -sL -A 'Mozilla/5.0' "https://www.mediafire.com/file/$QK" | grep -oE 'href="https://download[^"]+"' | head -1 | sed 's/^href="//;s/"$//')
[ -n "$U" ] || { echo "no direct link for $QK"; exit 1; }
echo "URL host: $(echo $U | cut -d/ -f3)"
curl -sL -A 'Mozilla/5.0' -o "$(basename "$U" | sed 's/%20/ /g')" "$U"
ls -la "$D"
