cd ~/ota-work/tree
grep -i 'bluetoothspeaker\|gallery' old.system.sha old.product.sha july.system.sha july.product.sha | awk '{print FILENAME? $0: $0}' | cut -c1-12,65- | sort
