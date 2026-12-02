cd ~/ota-work/febjuly/cd
echo "sk-key-like: $(strings -n6 classes*.dex | grep -cE 'sk-[A-Za-z0-9]{20,}')  bearer: $(strings -n6 classes*.dex | grep -c 'Bearer')"
