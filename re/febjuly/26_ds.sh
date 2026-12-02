cd ~/ota-work/febjuly/cd
echo "bearer/sk strings: $(strings -n6 classes*.dex | grep -cE '^.?Bearer|sk-[a-f0-9]{20,}')"
strings -n6 classes*.dex | grep -iE 'deepseek-|model|AudioRecord|startRecording' | sort -u | head -10
