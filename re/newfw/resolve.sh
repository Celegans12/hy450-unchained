for l in 22g 22f 22b; do
  echo "== $l"
  curl -s -o /dev/null -w '%{http_code} %{redirect_url}\n' -A 'Mozilla/5.0' "https://2lnks.com/go/$l"
done
