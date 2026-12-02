for u in "https://old.reddit.com/r/Magcubic/comments/1tv9u1z/.json" "https://api.reddit.com/comments/1tv9u1z"; do
  code=$(curl -s -A 'Mozilla/5.0 (X11; Linux x86_64) Firefox/128.0' -o /tmp/rd.json -w '%{http_code}' "$u"); echo "$u -> $code $(head -c 80 /tmp/rd.json)"
  [ "$code" = 200 ] && head -c1 /tmp/rd.json | grep -q '\[' && break
done
