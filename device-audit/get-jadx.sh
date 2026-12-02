set -e
cd ~/ota-tools
if [ ! -x jadx/bin/jadx ]; then
  url=$(curl -fsSL https://api.github.com/repos/skylot/jadx/releases/latest | python3 -c "import sys,json; r=json.load(sys.stdin); print(r['tag_name'], [a['browser_download_url'] for a in r['assets'] if a['name'].startswith('jadx-') and a['name'].endswith('.zip') and 'gui' not in a['name']][0])")
  echo "release: $url"
  set -- $url
  case "$2" in https://github.com/skylot/jadx/releases/download/*) ;; *) echo "unexpected url"; exit 1;; esac
  curl -fsSL -o jadx.zip "$2"
  ls -l jadx.zip
  mkdir -p jadx && unzip -q -o jadx.zip -d jadx && rm jadx.zip
fi
jadx/bin/jadx --version
