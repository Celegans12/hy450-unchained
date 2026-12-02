set -e
cd ~/ota-tools
[ -d update_engine13/.git ] || git clone -q --depth 1 -b android13-release https://android.googlesource.com/platform/system/update_engine update_engine13
S=~/ota-tools/update_engine13/scripts
openssl x509 -in <project>/mods/keys/testkey.x509.pem -pubkey -noout > ~/ota-tools/testkey.pub.pem
mkdir -p ~/ota-work/vendor-ota && cd ~/ota-work/vendor-ota
[ -f payload.bin ] || unzip -q -o <project>/ota/h716m-HY450-en-public-202502271129-202505231209.zip payload.bin
cd $S
python3 paycheck.py --help >/dev/null 2>&1 && echo "paycheck runs under python3" || python3 paycheck.py --help 2>&1 | tail -5
echo "== checking the VENDOR payload (signature + structure) with testkey"
python3 paycheck.py -c --key ~/ota-tools/testkey.pub.pem ~/ota-work/vendor-ota/payload.bin 2>&1 | tail -15
echo "exit: $?"
