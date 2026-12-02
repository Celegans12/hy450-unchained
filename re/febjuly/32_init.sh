cd ~/ota-work/tree
diff <(strings -n6 old/system/system/bin/init | sort -u) <(strings -n6 july/system/system/bin/init | sort -u) | grep '^[<>]' | grep -v '^. .\{0,8\}$' | head -30
strings july/system/system/bin/init | grep -i 'oem/\|customer' | head
